r"""Generate the trace cache of the maps: precomputed results of their static traces.

Runs the generator (tests/gsc/back2uo/test/_tcgen.gsc) on the Docker test server, one map
after the other, and writes one GSC script per map:

    back2uo/z_svr_back2uo_2.1/back2uo/tracecache/_tc_<mapname>.gsc

It holds the map bounds (otherwise traced for 9-25 seconds after every map and round start)
and the airplane fly-over paths. The scripts ship inside z_svr_back2uo_2.1.iwd, so the
server needs no file access at run time (the docker server does not keep fs_homepath).
Like the bot waypoints, a map's script is referenced only from the map's FX script, so the
engine compiles only the current map's cache. This tool adds the line to
maps/mp/<mapname>_fx.gsc main() when it is missing:

    level.back2uo_tc_mapscript = back2uo\tracecache\_tc_<mapname>::load;

The use of the cache is described in
back2uo/z_svr_back2uo_2.1/back2uo/tools/_back2uo_tracecache.gsc. Run the tool again after
a map, its entities or the airplane formations have changed.

Steps: build the test server (tools/build.py --test --no-minify), copy it into the
back2uo_test volume (as tests/sync_mod_test.sh), then per map start the server with
back2uo_tcgen 1 and the test bots off, wait for the TCGEN;DONE line in games_mp.log, stop
the server. The map's .iwd must be in back2uo/ (or the main volume).

The raw lines are saved to dist-tcgen/tcgen_<mapname>.log; --from-log converts them
again without the server.

Usage:
    python tools/tcgen.py [<mapname> ...] [--timeout 300] [--from-log] [--no-build]
Without map names: every map with a maps/mp/<mapname>_fx.gsc.
"""
import argparse
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COMPOSE = os.path.join(ROOT, "tests", "docker-compose.test.yml")
PROJECT = "back2uo-test"
SERVICE = "cod2_test_server"
LOG = "/cod2/home/back2uo/games_mp.log"  # fs_homepath of tests/docker-compose.test.yml
DIST_TEST = os.path.join(ROOT, "dist-test", "back2uo")
VOLUME = "back2uo_test"
RAW_DIR = os.path.join(ROOT, "dist-tcgen")
OUT = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1", "back2uo", "tracecache")
GSC_DIR = "back2uo\\tracecache"
FX_DIR = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1", "maps", "mp")
PREFIX = "TCGEN;"

# Must match back2uo_tc_version() in tools/_back2uo_tracecache.gsc
TC_VERSION = 2


def compose(env, *args, capture=False):
    cmd = ["docker", "compose", "-f", COMPOSE, "-p", PROJECT, *args]
    if capture:
        return subprocess.run(cmd, env=env, capture_output=True, text=True,
                              encoding="latin-1").stdout
    subprocess.run(cmd, env=env, check=True)
    return ""


def tcgen_lines(text):
    """The TCGEN lines without prefix, split at ";"."""
    lines = []
    for raw in text.splitlines():
        i = raw.find(PREFIX)
        if i >= 0:
            lines.append(raw[i + len(PREFIX):].strip().split(";"))
    return lines


def build_and_sync():
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build.py"), "--test", "--no-minify"],
                   check=True)
    # Same as tests/sync_mod_test.sh; "bash" would be WSL's on Windows
    subprocess.run(["docker", "run", "--rm",
                    "--mount", f"type=bind,source={DIST_TEST},target=/src,readonly",
                    "--mount", f"type=volume,source={VOLUME},target=/dest",
                    "alpine:3.24", "sh", "-c",
                    "apk add --no-cache rsync >/dev/null && rsync -a --delete --chown=1000:1000 /src/ /dest/"],
                   check=True)


def run_server(mapname, timeout):
    env = dict(os.environ, B2U_MAP=mapname, B2U_GAMETYPE="tdm", B2U_TCGEN="1", B2U_TESTBOTS="0")
    compose(env, "up", "-d", "--force-recreate")
    try:
        deadline = time.time() + timeout
        while time.time() < deadline:
            time.sleep(5)
            lines = tcgen_lines(compose(env, "exec", "-T", SERVICE, "cat", LOG, capture=True))
            if any(l[0] == "DONE" for l in lines):
                return lines
            console = compose(env, "logs", "--no-color", capture=True).lower()
            if "script compile error" in console or "script runtime error" in console:
                sys.exit("Script error in the server console:\n" + console[-3000:])
        sys.exit(f"No TCGEN;DONE line after {timeout} s for {mapname}")
    finally:
        compose(env, "down")


def num(text):
    """A GSC literal for a logged float, at most 3 decimals."""
    v = round(float(text), 3)
    if v == int(v):
        return str(int(v))
    return f"{v:.3f}".rstrip("0")


def write_gsc(path, lines):
    """GSC files of the mod use tabs and CRLF (.gitattributes)."""
    with open(path, "w", encoding="ascii", newline="\r\n") as f:
        f.write("\n".join(lines) + "\n")


def convert(mapname, lines):
    """Writes _tc_<mapname>.gsc. Returns the number of airplane paths."""
    bounds = None
    air = []
    done = False
    for l in lines:
        if l[0] == "B":
            bounds = [num(v) for v in l[1:7]]
        elif l[0] == "A":
            air.append((l[1], [num(v) for v in l[2:6]]))
        elif l[0] == "DONE":
            done = True
    if bounds is None or not done:
        sys.exit(f"{mapname}: incomplete TCGEN output (no B or DONE line)")

    out = [
        "/*",
        f"\tBack2Uo v2.1 - trace cache of {mapname}, generated by tools/tcgen.py. Do not edit.",
        "\tUse: back2uo\\tools\\_back2uo_tracecache.gsc. Referenced only from",
        f"\tmaps\\mp\\{mapname}_fx.gsc.",
        "*/",
        "",
        "load()",
        "{",
        f"\tlevel.back2uo_tc_version = {TC_VERSION};",
        f"\tlevel.back2uo_tc_mapname = \"{mapname}\";",
        "",
        "\t// Map bounds: xMin, xMax, yMin, yMax, zMin, zMax",
        "\tb = [];",
    ]
    out += [f"\tb[{i}] = {v};" for i, v in enumerate(bounds)]
    out += ["\tlevel.back2uo_tc_bounds = b;", "",
            "\t// Airplane fly-overs: <angle>_<x>_<y> of the flight path center",
            "\tastart = [];", "\taend = [];"]
    for key, (sx, sy, ex, ey) in air:
        out.append(f"\tastart[\"{key}\"] = ({sx}, {sy}, 0);")
        out.append(f"\taend[\"{key}\"] = ({ex}, {ey}, 0);")
    out += ["\tlevel.back2uo_tc_air_start = astart;", "\tlevel.back2uo_tc_air_end = aend;", "}"]

    os.makedirs(OUT, exist_ok=True)
    write_gsc(os.path.join(OUT, f"_tc_{mapname}.gsc"), out)
    return len(air)


def add_hook(mapname):
    """Adds the cache line to maps/mp/<mapname>_fx.gsc main(). Returns a warning or None."""
    fx = os.path.join(FX_DIR, f"{mapname}_fx.gsc")
    hook = f"level.back2uo_tc_mapscript = {GSC_DIR}\\_tc_{mapname}::load;"
    if not os.path.exists(fx):
        return f"no {os.path.relpath(fx, ROOT)}, the trace cache is never loaded"
    with open(fx, encoding="latin-1", newline="") as f:
        text = f.read()
    if hook in text:
        return None
    nl = "\r\n" if "\r\n" in text else "\n"
    block = (f"\t// Back2Uo: trace cache of the map (tools/tcgen.py). Referenced only here, so the engine{nl}"
             f"\t// compiles only this map's cache.{nl}\t{hook}{nl}{nl}")
    # After the waypoint line, else at the start of main()
    m = re.search(r"level\.back2uo_wp_mapscript = [^\r\n]*\r?\n\r?\n", text)
    if not m:
        m = re.search(r"\nmain\(\)\r?\n\{\r?\n", text)
    if not m:
        return f"{os.path.relpath(fx, ROOT)}: main() not found, add: {hook}"
    text = text[:m.end()] + block + text[m.end():]
    with open(fx, "w", encoding="latin-1", newline="") as f:
        f.write(text)
    return None


def all_maps():
    return sorted(name[:-len("_fx.gsc")] for name in os.listdir(FX_DIR) if name.endswith("_fx.gsc"))


def main():
    parser = argparse.ArgumentParser(description="Generate the trace cache on the test server.")
    parser.add_argument("maps", nargs="*", help="map names (default: every map with an _fx.gsc)")
    parser.add_argument("--timeout", type=int, default=300, help="seconds to wait per map (default: 300)")
    parser.add_argument("--from-log", action="store_true",
                        help="reuse the saved logs of the last run instead of starting the server")
    parser.add_argument("--no-build", action="store_true", help="use the existing dist-test/ build")
    args = parser.parse_args()

    maps = args.maps or all_maps()
    if not args.from_log and not args.no_build:
        build_and_sync()

    os.makedirs(RAW_DIR, exist_ok=True)
    for mapname in maps:
        raw = os.path.join(RAW_DIR, f"tcgen_{mapname}.log")
        if args.from_log:
            with open(raw, encoding="latin-1") as f:
                lines = tcgen_lines(f.read())
        else:
            print(f"Tracing {mapname} ...")
            lines = run_server(mapname, args.timeout)
            with open(raw, "w", encoding="latin-1") as f:
                f.write("\n".join(PREFIX + ";".join(l) for l in lines) + "\n")

        air = convert(mapname, lines)
        print(f"  {mapname}: bounds and {air} fly-overs")
        warning = add_hook(mapname)
        if warning:
            print(f"    warning: {warning}")

    print(f"Done: {os.path.relpath(OUT, ROOT)}")
    print("Next: python tools/build.py")


if __name__ == "__main__":
    main()
