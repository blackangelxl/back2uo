r"""Generate bot waypoints for a map without MeatBot waypoints.

Runs the waypoint generator (tests/gsc/back2uo/test/_wpgen.gsc) on the Docker test server
and writes its result as a MeatBot waypoint file, which tools/wp2gsc.py then converts
like the stock maps:

    tools/waypoints_mbot/<mapname>_tdm.wp

Steps: build the test server (tools/build.py --test --no-minify), copy it into the
back2uo_test volume (as tests/sync_mod_test.sh), start the map with back2uo_wpgen 1 and the
test bots off, wait for the WPGEN;DONE line in games_mp.log, stop the server.

The generator only creates walk nodes on a grid (all type w, stance 0), linked where a
player can walk both ways. Only the largest connected piece is kept. The map's .iwd must
be in back2uo/ (or the main volume), so the server can load it.

The raw lines are saved to dist-wpgen/wpgen_<mapname>.log; --from-log converts them
again without the server.

Usage:
    python tools/wpgen.py <mapname> [--grid 128] [--timeout 900] [--from-log]
"""
import argparse
import os
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COMPOSE = os.path.join(ROOT, "tests", "docker-compose.test.yml")
PROJECT = "back2uo-test"
SERVICE = "cod2_test_server"
# games_mp.log of fs_game back2uo inside the container
LOG = "/cod2/home/back2uo/games_mp.log"  # fs_homepath of tests/docker-compose.test.yml
OUT = os.path.join(ROOT, "tools", "waypoints_mbot")
DIST_TEST = os.path.join(ROOT, "dist-test", "back2uo")
VOLUME = "back2uo_test"
RAW_DIR = os.path.join(ROOT, "dist-wpgen")
PREFIX = "WPGEN;"


def compose(env, *args, capture=False):
    cmd = ["docker", "compose", "-f", COMPOSE, "-p", PROJECT, *args]
    if capture:
        return subprocess.run(cmd, env=env, capture_output=True, text=True,
                              encoding="latin-1").stdout
    subprocess.run(cmd, env=env, check=True)
    return ""


def wpgen_lines(text):
    """The WPGEN lines without prefix, split at ";"."""
    lines = []
    for raw in text.splitlines():
        i = raw.find(PREFIX)
        if i >= 0:
            lines.append(raw[i + len(PREFIX):].strip().split(";"))
    return lines


def run_server(mapname, grid, timeout):
    env = dict(os.environ, B2U_MAP=mapname, B2U_GAMETYPE="tdm", B2U_WPGEN="1",
               B2U_WPGEN_GRID=str(grid), B2U_TESTBOTS="0")
    compose(env, "up", "-d", "--force-recreate")
    try:
        deadline = time.time() + timeout
        last = -1
        while time.time() < deadline:
            time.sleep(5)
            lines = wpgen_lines(compose(env, "exec", "-T", SERVICE, "cat", LOG, capture=True))
            if any(l[0] == "DONE" for l in lines):
                return lines
            nodes = sum(1 for l in lines if l[0] == "N")
            if nodes != last:
                print(f"  {nodes} nodes ...")
                last = nodes
            console = compose(env, "logs", "--no-color", capture=True).lower()
            if "script compile error" in console or "script runtime error" in console:
                sys.exit("Script error in the server console:\n" + console[-3000:])
        sys.exit(f"No WPGEN;DONE line after {timeout} s")
    finally:
        compose(env, "down")


def largest_piece(count, edges):
    """Node ids of the biggest connected piece."""
    adj = [[] for _ in range(count)]
    for a, b in edges:
        adj[a].append(b)
        adj[b].append(a)
    seen = [False] * count
    best = []
    for start in range(count):
        if seen[start]:
            continue
        seen[start] = True
        piece = [start]
        for u in piece:
            for v in adj[u]:
                if not seen[v]:
                    seen[v] = True
                    piece.append(v)
        if len(piece) > len(best):
            best = piece
    return best


def drop_diagonals(origins, edges):
    """Drops diagonal links that a corner node also connects (a-c-b with straight links),
    to keep the script variables of the waypoint script near those of the stock maps."""
    adj = {i: set() for i in origins}
    for a, b in edges:
        adj[a].add(b)
        adj[b].add(a)

    def straight(a, b):
        return origins[a][0] == origins[b][0] or origins[a][1] == origins[b][1]

    kept = []
    for a, b in edges:
        if not straight(a, b) and any(straight(a, c) and straight(c, b) for c in adj[a] & adj[b]):
            continue
        kept.append((a, b))
    return kept


def write_wp(path, lines):
    origins = {}
    edges = []
    for l in lines:
        if l[0] == "N":
            origins[int(l[1])] = [int(v) for v in l[2:5]]
        elif l[0] == "E":
            edges.append((int(l[1]), int(l[2])))

    keep = sorted(largest_piece(len(origins), edges))
    edges = drop_diagonals(origins, edges)
    new_id = {old: new for new, old in enumerate(keep)}
    links = {new: [] for new in range(len(keep))}
    for a, b in edges:
        if a in new_id and b in new_id:
            # MeatBot stores a walk link once; wp2gsc.py adds the way back
            lo, hi = sorted((new_id[a], new_id[b]))
            links[lo].append(hi)

    out = ["mbotwp,"]
    for new, old in enumerate(keep):
        x, y, z = origins[old]
        fields = [x, y, z, "w", 0, len(links[new])] + links[new]
        out.append(" ".join(str(v) for v in fields) + ",")
    with open(path, "w", encoding="ascii", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    return len(origins), len(keep), sum(len(v) for v in links.values())


def main():
    parser = argparse.ArgumentParser(description="Generate bot waypoints on the test server.")
    parser.add_argument("mapname")
    parser.add_argument("--grid", type=int, default=128, help="node spacing in units (default: 128)")
    parser.add_argument("--timeout", type=int, default=900, help="seconds to wait (default: 900)")
    parser.add_argument("--from-log", action="store_true",
                        help="reuse the saved log of the last run instead of starting the server")
    args = parser.parse_args()

    # The raw WPGEN lines of the last run, for --from-log and for checking the result
    # (not in dist-test/, which every build empties)
    raw = os.path.join(RAW_DIR, f"wpgen_{args.mapname}.log")
    if args.from_log:
        with open(raw, encoding="latin-1") as f:
            lines = wpgen_lines(f.read())
    else:
        lines = generate(args.mapname, args.grid, args.timeout)
        os.makedirs(RAW_DIR, exist_ok=True)
        with open(raw, "w", encoding="latin-1") as f:
            f.write("\n".join(PREFIX + ";".join(l) for l in lines) + "\n")

    path = os.path.join(OUT, f"{args.mapname}_tdm.wp")
    found, kept, links = write_wp(path, lines)
    print(f"  {found} nodes found, {kept} kept (largest connected piece), {links} links")
    print(f"Done: {path}")
    print("Next: python tools/wp2gsc.py")


def generate(mapname, grid, timeout):
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build.py"), "--test", "--no-minify"],
                   check=True)
    # Same as tests/sync_mod_test.sh; "bash" would be WSL's on Windows
    subprocess.run(["docker", "run", "--rm",
                    "--mount", f"type=bind,source={DIST_TEST},target=/src,readonly",
                    "--mount", f"type=volume,source={VOLUME},target=/dest",
                    "alpine:3.24", "sh", "-c",
                    "apk add --no-cache rsync >/dev/null && rsync -a --delete --chown=1000:1000 /src/ /dest/"],
                   check=True)

    print(f"Generating waypoints for {mapname} (grid {grid}) ...")
    return run_server(mapname, grid, timeout)


if __name__ == "__main__":
    main()
