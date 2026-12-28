r"""Convert MeatBot waypoint files (.wp) into GSC waypoint scripts for the bots.

The .wp files in tools/waypoints_mbot/ come from Bot Warfare for CoD2
(https://github.com/ineedbots/cod2m_bot_warfare, by INeedGames/INeedBot(s)), which
in turn ships the waypoints of MeatBot. One line per waypoint:

    x y z <type> <stance> <link count> <link ids ...> [<pitch> <yaw>],

The output goes into the server scripts, so the waypoints ship inside
z_svr_back2uo_2.1.iwd and need no file access at run time (the stock openfile() only
reads from fs_homepath, which the docker server does not keep):

    back2uo/z_svr_back2uo_2.1/back2uo/bots/waypoints/_wp_<mapname>.gsc

Only the current map's file may be compiled: all maps at once exceed the engine's script
variable limit. So the file is referenced only from the map's own FX script, which the
engine loads for that map alone. maps/mp/<mapname>_fx.gsc main() needs this line (the
converter warns when it is missing):

    level.back2uo_wp_mapscript = back2uo\bots\waypoints\_wp_<mapname>::load;

Every map file has a load() that calls, in node id order, once per node:

    n(x, y, z, <type>, <stance>, <pitch>, <yaw>, <edge>, <edge>, ...);

x, y, z, pitch and yaw are rounded to whole units/degrees; pitch and yaw are 0 unless
the node is a grenade or camp spot. load() waits one frame after every 250 nodes.

    type    bits: 1 fall, 2 jump, 4 mantle, 8 ladder, 16 grenade, 32 camp (0 = walk)
    stance  0 stand, 1 crouch, 2 prone
    edge    <target node id> * 16 + <edge type>, one per outgoing edge (at most MAX_EDGES)

The edge type holds the movement bits (1 fall, 2 jump, 4 mantle, 8 ladder) of the move
along that edge. MeatBot stores each link only once, on one of its two nodes; the
converter adds the reverse edge, so the script lists every edge a bot may walk:

    link from a walk/grenade/camp node  both ways, type 0
    link from a jump or ladder node     both ways, jump / ladder
    link from a mantle node             mantle one way, fall back down
    link from a fall node               one way (down only), fall

Map files of maps without a .wp source are removed. The files are written with tabs and
CRLF, as tools/gscfmt.py would format them.

Usage:
    python tools/wp2gsc.py [<input dir>] [<output dir>]
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "waypoints_mbot")
OUT = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1", "back2uo", "bots", "waypoints")
# GSC path of OUT, for the calls in _wp_maps.gsc
GSC_DIR = "back2uo\\bots\\waypoints"
GSC_LOADER = "back2uo\\bots\\_back2uo_waypoints"
FX_DIR = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1", "maps", "mp")

# load() waits one frame after this many nodes
NODES_PER_FRAME = 250
# Edge parameters of n() and back2uo_wp_addnode(); a node with more edges is an error
MAX_EDGES = 20
# Waypoints generated with tools/wpgen.py, not from MeatBot: no MeatBot credit in their script
OWN_WAYPOINTS = {"mp_dawnville_cl"}

FALL, JUMP, MANTLE, LADDER, GRENADE, CAMP = 1, 2, 4, 8, 16, 32
TYPES = {"w": 0, "f": FALL, "j": JUMP, "m": MANTLE, "l": LADDER, "g": GRENADE, "c": CAMP}
STANCES = {"0": 0, "1": 1, "2": 2}
MOVE_BITS = FALL | JUMP | MANTLE | LADDER

# Edge type of the stored link and of its reverse; None = no reverse edge
EDGE_TYPES = {0: (0, 0), FALL: (FALL, None), JUMP: (JUMP, JUMP), MANTLE: (MANTLE, FALL),
              LADDER: (LADDER, LADDER)}


def parse_wp(path):
    """Read a .wp file. Returns (nodes, warnings); each node is a dict."""
    with open(path, "rb") as f:
        lines = f.read().decode("latin-1").splitlines()

    if not lines or lines[0].strip().rstrip(",") != "mbotwp":
        raise ValueError("not a MeatBot waypoint file (missing 'mbotwp' header)")

    nodes = []
    warnings = []
    for lineno, line in enumerate(lines[1:], 2):
        line = line.strip().rstrip(",").strip()
        if not line:
            continue
        tokens = line.split()
        try:
            origin = [round(float(t)) for t in tokens[0:3]]
            kind = TYPES[tokens[3]]
            stance = STANCES[tokens[4]]
            count = int(tokens[5])
            links = [int(t) for t in tokens[6:6 + count]]
            if len(links) != count:
                raise ValueError("missing link ids")
            rest = tokens[6 + count:]
            # "mantle" carries one extra flag of unknown meaning; it is dropped
            angles = [round(float(t)) for t in rest] if len(rest) == 2 else [0, 0]
        except (IndexError, KeyError, ValueError):
            # Some files are corrupt from some point on; keep what came before
            warnings.append(f"line {lineno} unreadable, file truncated there "
                            f"({len(lines) - lineno + 1} lines dropped)")
            break
        nodes.append({"origin": origin, "links": links, "type": kind,
                      "stance": stance, "angles": angles})

    for i, node in enumerate(nodes):
        valid = [c for c in node["links"] if 0 <= c < len(nodes) and c != i]
        if len(valid) != len(node["links"]):
            warnings.append(f"node {i}: dropped invalid links "
                            f"{sorted(set(node['links']) - set(valid))}")
        node["links"] = list(dict.fromkeys(valid))

    return nodes, warnings


def build_edges(nodes):
    """Outgoing edges per node as {target: edge type}, reverse edges included."""
    edges = [{} for _ in nodes]
    for i, node in enumerate(nodes):
        forward, reverse = EDGE_TYPES[node["type"] & MOVE_BITS]
        for c in node["links"]:
            # A link stored on both nodes keeps the type of the special move
            edges[i][c] = edges[i].get(c, 0) | forward
            if reverse is not None:
                edges[c][i] = edges[c].get(i, 0) | reverse
    return edges


def largest_component(edges):
    """Share of nodes in the biggest connected piece, edges taken as two-way."""
    adj = [set(e) for e in edges]
    for i, e in enumerate(edges):
        for c in e:
            adj[c].add(i)
    seen = [False] * len(edges)
    best = 0
    for start in range(len(edges)):
        if seen[start]:
            continue
        seen[start] = True
        stack = [start]
        size = 0
        while stack:
            u = stack.pop()
            size += 1
            for v in adj[u]:
                if not seen[v]:
                    seen[v] = True
                    stack.append(v)
        best = max(best, size)
    return best / len(edges)


def mapname_of(filename):
    """mp_toujane_tdm.wp -> mp_toujane. MeatBot files are per gametype; only tdm is used."""
    base = os.path.splitext(filename)[0]
    if not base.lower().endswith("_tdm"):
        return None
    return base[:-4].lower()


def write_gsc(path, lines):
    """GSC files of the mod use tabs and CRLF (.gitattributes)."""
    with open(path, "w", encoding="ascii", newline="\r\n") as f:
        f.write("\n".join(lines) + "\n")


def convert(src_path, out_dir, mapname):
    nodes, warnings = parse_wp(src_path)
    if not nodes:
        raise ValueError("no waypoints")

    edges = build_edges(nodes)

    most = max(len(e) for e in edges)
    if most > MAX_EDGES:
        raise ValueError(f"a node has {most} edges, MAX_EDGES is {MAX_EDGES}")

    # Bots cannot path between pieces that are not linked
    share = largest_component(edges)
    if share < 0.9:
        warnings.append(f"waypoints are fragmented, the largest connected piece "
                        f"holds only {share:.0%} of the nodes")

    params = "x, y, z, type, stance, pitch, yaw, " + ", ".join(f"e{i}" for i in range(MAX_EDGES))
    lines = [
        "/*",
        f"\tBack2Uo v2.1 - bot waypoints of {mapname} ({len(nodes)} nodes).",
        "",
        "\tGenerated by tools/wp2gsc.py from tools/waypoints_mbot/; do not edit by hand.",
        *([] if mapname in OWN_WAYPOINTS else ["\tMeatBot waypoints via Bot Warfare for CoD2 by INeedGames/INeedBot(s)."]),
        f"\tReferenced only from maps\\mp\\{mapname}_fx.gsc, see tools/wp2gsc.py.",
        "*/",
        "",
        "load()",
        "{",
    ]
    for i, (node, out) in enumerate(zip(nodes, edges)):
        if i and i % NODES_PER_FRAME == 0:
            lines.append("\twait .05;")
        fields = node["origin"] + [node["type"], node["stance"]] + node["angles"]
        fields += [c * 16 + t for c, t in sorted(out.items())]
        lines.append(f"\tn({', '.join(str(v) for v in fields)});")
    lines += [
        "}",
        "",
        f"n({params})",
        "{",
        f"\t{GSC_LOADER}::back2uo_wp_addnode({params});",
        "}",
    ]
    write_gsc(os.path.join(out_dir, f"_wp_{mapname}.gsc"), lines)

    hook = f"{GSC_DIR}\\_wp_{mapname}::load;"
    fx = os.path.join(FX_DIR, f"{mapname}_fx.gsc")
    if not os.path.isfile(fx):
        warnings.append(f"no {os.path.relpath(fx, ROOT)}, the waypoints are never loaded")
    elif hook not in open(fx, encoding="latin-1").read():
        warnings.append(f"{os.path.relpath(fx, ROOT)} lacks: level.back2uo_wp_mapscript = {hook}")

    special = sum(1 for n in nodes if n["type"])
    return len(nodes), sum(len(e) for e in edges), special, warnings


def main():
    args = sys.argv[1:]
    src = args[0] if len(args) > 0 else SRC
    out = args[1] if len(args) > 1 else OUT

    if not os.path.isdir(src):
        sys.exit(f"Input folder not found: {src}")
    os.makedirs(out, exist_ok=True)

    failed = 0
    done = []
    for filename in sorted(os.listdir(src)):
        if not filename.lower().endswith(".wp"):
            continue
        mapname = mapname_of(filename)
        if mapname is None:
            print(f"  skip {filename} (not a _tdm file)")
            continue
        try:
            n, e, s, warnings = convert(os.path.join(src, filename), out, mapname)
        except ValueError as err:
            print(f"  FAIL {filename}: {err}")
            failed += 1
            continue
        done.append(mapname)
        print(f"  _wp_{mapname}.gsc ({n} nodes, {e} edges, {s} special)")
        for w in warnings:
            print(f"    warning: {w}")

    # Drop scripts of maps whose source is gone
    for name in os.listdir(out):
        if name.startswith("_wp_") and name.endswith(".gsc") and name[4:-4] not in done:
            os.remove(os.path.join(out, name))
            print(f"  removed {name}")
    print(f"Done: {out}")
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
