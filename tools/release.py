"""Pack the Back2Uo release zip from the build output.

The zip contains the contents of dist/back2uo/ (without the *.default.cfg, *.dev.cfg and
*.test.cfg files), the docs from docs/ and the LICENSE:

    back2uo/    .iwd archives and config files, ready for the CoD2 install directory
    docs/       ReadMe and Index, English and German
    LICENSE

Run tools/build.py first, or pass --build to do it here. The version in the file name
defaults to <VERSION>_<date> (e.g. 2.1_2026-10-30); pass --version to override it.
The result is written to dist-release/back2uo_<version>.zip.

Usage:
    python tools/release.py [--build] [--version VERSION]
"""
import datetime
import os
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIST = os.path.join(ROOT, "dist", "back2uo")
DOCS = os.path.join(ROOT, "docs")
LICENSE = os.path.join(ROOT, "LICENSE")
OUT = os.path.join(ROOT, "dist-release")
# back2uomod.test.cfg holds test values (admin password, bots) and must not ship.
EXCLUDE_SUFFIXES = (".default.cfg", ".dev.cfg", ".test.cfg")
VERSION = "2.1"


def add_tree(zf, src_dir, prefix):
    """Add all files below src_dir to zf under prefix/, skipping excluded configs."""
    count = 0
    for base, dirs, files in os.walk(src_dir):
        dirs.sort()
        for name in sorted(files):
            if name.lower().endswith(EXCLUDE_SUFFIXES):
                print(f"  skip {name}")
                continue
            full = os.path.join(base, name)
            arcname = prefix + "/" + os.path.relpath(full, src_dir).replace(os.sep, "/")
            zf.write(full, arcname)
            count += 1
    return count


def check_no_excluded_exec():
    """Exit if a config in dist/back2uo/ execs an excluded config.

    tools/test.py adds "exec back2uomod.test.cfg" to dist/back2uo/cod2server.cfg; a release
    packed after a test run would exec a file that is not in the zip.
    """
    for name in sorted(os.listdir(DIST)):
        if not name.lower().endswith(".cfg") or name.lower().endswith(EXCLUDE_SUFFIXES):
            continue
        with open(os.path.join(DIST, name), encoding="utf-8", errors="replace") as f:
            for number, line in enumerate(f, 1):
                words = line.split("//")[0].split()
                if len(words) == 2 and words[0] == "exec" and words[1].lower().endswith(EXCLUDE_SUFFIXES):
                    sys.exit(f"{name}:{number} execs {words[1]}, which the release leaves out. "
                             "Rebuild with tools/build.py or pass --build.")


def main():
    args = sys.argv[1:]
    version = None
    if "--version" in args:
        i = args.index("--version")
        if i + 1 >= len(args):
            sys.exit("--version needs a value")
        version = args[i + 1]
    version = version or f"{VERSION}_{datetime.date.today():%Y-%m-%d}"

    if "--build" in args:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build.py")], check=True)

    if not os.path.isdir(DIST) or not os.listdir(DIST):
        sys.exit(f"Build output not found: {DIST} (run tools/build.py or pass --build)")
    check_no_excluded_exec()

    os.makedirs(OUT, exist_ok=True)
    zip_path = os.path.join(OUT, f"back2uo_{version}.zip")
    if os.path.exists(zip_path):
        os.remove(zip_path)

    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        n = add_tree(zf, DIST, "back2uo")
        print(f"  back2uo/ ({n} files)")
        n = add_tree(zf, DOCS, "docs")
        print(f"  docs/ ({n} files)")
        zf.write(LICENSE, "LICENSE")
        print("  LICENSE")

    print(f"Done: {zip_path} ({os.path.getsize(zip_path) // 1024} KB)")


if __name__ == "__main__":
    main()
