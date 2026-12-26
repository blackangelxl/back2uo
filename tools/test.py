"""Build the mod and deploy it to the local docker server and the local CoD2 install.

Steps:
    1. python tools/build.py --no-minify
       then dist/back2uo/cod2server.cfg gets "exec back2uomod.test.cfg" after "exec back2uomod.cfg"
    2. Copy dist/back2uo into <cod2_setup_dir>/back2uo
    3. docker compose up -d --build (server/docker-compose.yml + docker-compose.override.yml, or the
       variant chosen with --server)

cod2_setup_dir is read from the .env file in the repository root:
    cod2_setup_dir=D:\\Disc\\Call of Duty 2

Usage:
    python tools/test.py                            # server/docker-compose.yml + .override.yml
    python tools/test.py --server raw               # server/docker-compose.raw.yml + .override.yml
    python tools/test.py --server zk_libcod         # server/docker-compose.zk_libcod.yml + .override.yml
    python tools/test.py --server zk_libcod_extra   # server/docker-compose.zk_libcod_extra.yml + .override.yml
"""
import argparse
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SERVER = os.path.join(ROOT, "server")
DIST = os.path.join(ROOT, "dist", "back2uo")
ENV_FILE = os.path.join(ROOT, ".env")
ENV_KEY = "cod2_setup_dir"
SERVER_CFG = "cod2server.cfg"
TEST_CFG = "back2uomod.test.cfg"
# --server value -> compose files in server/. docker-compose.yml is the public server; with -f,
# docker compose does not load docker-compose.override.yml (local settings) on its own.
COMPOSE_FILES = {
    "default": ("docker-compose.yml", "docker-compose.override.yml"),
    "raw": ("docker-compose.raw.yml", "docker-compose.raw.override.yml"),
    "zk_libcod": ("docker-compose.zk_libcod.yml", "docker-compose.zk_libcod.override.yml"),
    "zk_libcod_extra": ("docker-compose.zk_libcod_extra.yml", "docker-compose.zk_libcod_extra.override.yml"),
}


def read_env(path, key):
    """Return the value of key from a KEY=value file, or None if the key is missing."""
    with open(path, encoding="utf-8-sig") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            name, value = line.split("=", 1)
            if name.strip() == key:
                return value.strip().strip("\"'")
    return None


def read_target():
    """Return the CoD2 install directory from .env. Exits if it is not set or does not exist."""
    if not os.path.isfile(ENV_FILE):
        sys.exit(f"File not found: {ENV_FILE}")
    target = read_env(ENV_FILE, ENV_KEY)
    if not target:
        sys.exit(f"{ENV_KEY} is not set in {ENV_FILE}")
    if not os.path.isdir(target):
        sys.exit(f"{ENV_KEY} is not a directory: {target}")
    return target


def include_test_cfg():
    """Exec back2uomod.test.cfg right after back2uomod.cfg in dist/back2uo/cod2server.cfg.

    It has to run before maprotation.cfg (map_rotate), so the mod reads the test values at map start.
    """
    if not os.path.isfile(os.path.join(DIST, TEST_CFG)):
        sys.exit(f"{TEST_CFG} not found in {DIST}")
    path = os.path.join(DIST, SERVER_CFG)
    with open(path, encoding="utf-8") as f:
        lines = f.readlines()
    for i, line in enumerate(lines):
        if line.split("//")[0].split() == ["exec", "back2uomod.cfg"]:
            lines.insert(i + 1, f"exec {TEST_CFG}            // Test overrides (tools/test.py)\n")
            break
    else:
        sys.exit(f"'exec back2uomod.cfg' not found in {path}")
    with open(path, "w", encoding="utf-8") as f:
        f.writelines(lines)
    print(f"  {SERVER_CFG}: exec {TEST_CFG} added", flush=True)


def run(title, cmd, cwd):
    """Print title and run cmd in cwd. Exits if the command fails."""
    print(f"\n=== {title} ===", flush=True)
    try:
        subprocess.run(cmd, cwd=cwd, check=True)
    except subprocess.CalledProcessError as e:
        sys.exit(f"{title} failed with exit code {e.returncode}")


def parse_args():
    parser = argparse.ArgumentParser(description="Build the mod and deploy it to the local docker server and CoD2 install.")
    parser.add_argument(
        "--server", choices=COMPOSE_FILES, default="default",
        help="docker compose variant in server/ (default: docker-compose.yml + docker-compose.override.yml)",
    )
    return parser.parse_args()


def main():
    args = parse_args()
    names = COMPOSE_FILES[args.server]
    compose_files = [os.path.join(SERVER, name) for name in names]
    for compose_file in compose_files:
        if not os.path.isfile(compose_file):
            sys.exit(f"File not found: {compose_file}")

    # Check the setup first, so a bad .env fails before anything is built or synced
    target = os.path.join(read_target(), "back2uo")

    # docker-compose.yml reads cod2_setup_dir from the .env in the repository root
    compose = ["docker", "compose", "--env-file", ENV_FILE]
    for compose_file in compose_files:
        compose += ["-f", compose_file]
    print(f"Server: {args.server} ({' + '.join(names)})", flush=True)

    # All variants share the compose project "server": --remove-orphans also stops
    # containers of another variant that is still running
    run("Stop server", compose + ["down", "--remove-orphans"], SERVER)
    run("Build", [sys.executable, os.path.join(ROOT, "tools", "build.py"), "--no-minify"], ROOT)
    include_test_cfg()

    print(f"\n=== Copy to {target} ===", flush=True)
    shutil.copytree(DIST, target, dirs_exist_ok=True)

    # --build: without it an existing image is kept, also after changes in server/extra
    run("Start server", compose + ["up", "-d", "--build"], SERVER)
    print("\nDone.")


if __name__ == "__main__":
    main()
