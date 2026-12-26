"""Build the Back2Uo release folder from the unpacked sources.

Every directory in back2uo/ is zipped into an .iwd archive of the same name
(CoD2 .iwd files are plain ZIP archives). The server config files are copied
next to them. The result is written to dist/back2uo/, ready to be copied into
the Call of Duty 2 install directory.

All .gsc files are minified on the way into the archive: comments and blank lines
are removed. Developer blocks (/# ... #/) are kept with their markers. Pass
--no-minify to pack the scripts unchanged, which
keeps the line numbers in script errors matching the sources.

Pass --test to build the test server instead: the output goes to dist-test/back2uo/
and adds z_svr_back2uo_2.1_test.iwd (the GSC test runner from tests/gsc/, which overrides the
release stub back2uo/_back2uo_test.gsc) and tests/server_test.cfg. See tests/README.md.

The release number is written into the BACK2UO_CREDITS string of every menu.str
("v.2.1 Rebuild" -> "v.2.1 Rebuild 15"). It is taken from the newest git tag
2.1-Rebuild-NNN; pass --rebuild N to set it by hand.

Usage:
    python tools/build.py [--no-minify] [--test] [--rebuild N]
"""
import os
import re
import shutil
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "back2uo")
DIST = os.path.join(ROOT, "dist", "back2uo")
TEST_SRC = os.path.join(ROOT, "tests", "gsc")
TEST_CFG = os.path.join(ROOT, "tests", "server_test.cfg")
TEST_DIST = os.path.join(ROOT, "dist-test", "back2uo")
# CoD2 searches .iwd files in reverse order of their upper-cased names ("_" > "Z" > "."), so this
# name comes before z_svr_back2uo_2.1.iwd and its files override the release files
TEST_IWD = "z_svr_back2uo_2.1_test.iwd"

# "." counts as a word char so "wait .05" does not become "wait.05"
WORD_CHARS = set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.")
OPERATOR_CHARS = set("+-*/%&|^<>=!")


def needs_space(prev, nxt):
    """True if dropping the whitespace between prev and nxt would merge two tokens."""
    if prev in WORD_CHARS and nxt in WORD_CHARS:
        return True
    # Keeps e.g. "a - -b" or "x < -1" from turning into "a--b" or "x<-1"
    return prev in OPERATOR_CHARS and nxt in OPERATOR_CHARS


def minify_gsc(text):
    """Remove comments and empty lines from GSC source.

    The developer block markers /# and #/ stay: without them the code between would run on
    every server instead of only with developer 1 (e.g. assertmsg in maps/mp/_utility.gsc).
    """
    import re
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.DOTALL)
    text = re.sub(r'//.*', '', text)
    return '\n'.join(line for line in text.splitlines() if line.strip()) + '\n'


TAG_PREFIX = "2.1-Rebuild-"


def release_number():
    """Number of the newest 2.1-Rebuild-NNN git tag (e.g. 15), or None if there is none."""
    try:
        out = subprocess.run(["git", "tag", "--list", TAG_PREFIX + "*"], cwd=ROOT,
                             capture_output=True, text=True, check=True).stdout
    except (OSError, subprocess.CalledProcessError):
        return None
    numbers = [int(t[len(TAG_PREFIX):]) for t in out.split() if t[len(TAG_PREFIX):].isdigit()]
    return max(numbers) if numbers else None


def stamp_credits(text, rebuild):
    """Append the release number to "v.2.1 Rebuild" in the BACK2UO_CREDITS block of a menu.str."""
    def stamp(block):
        return re.sub(r"(v\.2\.1 Rebuild)(?: \d+)?", rf"\g<1> {rebuild}", block.group(0))
    return re.sub(r"REFERENCE\s+BACK2UO_CREDITS\r?\n(?:LANG_.*(?:\r?\n)?)+", stamp, text)


SOUND_CSV = os.path.join(SRC, "z_back2uo_2.1_client", "soundaliases", "_back2uo.csv")


def check_sound_aliases():
    """The mod's own sounds (files under back2uo/) must be type "loaded" in the csv: streamed
    sounds are read from the .iwd on every play and caused hitches on the clients.
    Returns a list of error messages."""
    errors = []
    header = False
    with open(SOUND_CSV, encoding="latin-1") as f:
        for line in f.read().splitlines():
            if not line or line.startswith("#"):
                continue
            cols = line.split(",")
            if cols[0] == "name":
                header = True
                continue
            if not header or len(cols) < 12 or not cols[2].lower().startswith("back2uo/"):
                continue
            if cols[11] != "loaded":
                errors.append(f"alias {cols[0]} ({cols[2]}) is '{cols[11]}', own sounds must be 'loaded'")
    return errors


def build_iwd(src_dir, iwd_path, minify, rebuild=None):
    """Zip src_dir into iwd_path. Entry names use forward slashes, as the engine expects."""
    count = 0
    saved = 0
    with zipfile.ZipFile(iwd_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for base, dirs, files in os.walk(src_dir):
            dirs.sort()
            for name in sorted(files):
                full = os.path.join(base, name)
                arcname = os.path.relpath(full, src_dir).replace(os.sep, "/")
                if rebuild is not None and name.lower() == "menu.str":
                    with open(full, "r", encoding="latin-1", newline="") as f:
                        source = f.read()
                    zf.writestr(arcname, stamp_credits(source, rebuild).encode("latin-1"))
                elif minify and name.lower().endswith(".gsc"):
                    with open(full, "r", encoding="latin-1", newline="") as f:
                        source = f.read().replace("\r\n", "\n").replace("\r", "\n")
                    try:
                        result = minify_gsc(source)
                    except ValueError as e:
                        sys.exit(f"Cannot minify {full}: {e}")
                    zf.writestr(arcname, result.encode("latin-1"))
                    saved += len(source) - len(result)
                else:
                    zf.write(full, arcname)
                count += 1
    return count, saved


def main():
    minify = "--no-minify" not in sys.argv[1:]
    test = "--test" in sys.argv[1:]
    dist = TEST_DIST if test else DIST

    args = sys.argv[1:]
    if "--rebuild" in args:
        i = args.index("--rebuild")
        if i + 1 >= len(args) or not args[i + 1].isdigit():
            sys.exit("--rebuild needs a number")
        rebuild = int(args[i + 1])
    else:
        rebuild = release_number()
    if rebuild is None:
        print(f"  warning: no {TAG_PREFIX}* git tag found, credits keep plain 'v.2.1 Rebuild'")
    else:
        print(f"  credits: v.2.1 Rebuild {rebuild}")

    if not os.path.isdir(SRC):
        sys.exit(f"Source folder not found: {SRC}")

    errors = check_sound_aliases()
    if errors:
        sys.exit("Sound alias check failed:\n  " + "\n  ".join(errors))

    if os.path.isdir(dist):
        shutil.rmtree(dist)
    os.makedirs(dist)

    for entry in sorted(os.listdir(SRC)):
        path = os.path.join(SRC, entry)
        if os.path.isdir(path):
            target = os.path.join(dist, entry + ".iwd")
            n, saved = build_iwd(path, target, minify, rebuild)
            info = f", gsc -{saved // 1024} KB" if saved else ""
            print(f"  {entry}.iwd ({n} files{info})")
        elif entry.lower().endswith(".cfg"):
            shutil.copy2(path, dist)
            print(f"  {entry}")

    if test:
        n, _ = build_iwd(TEST_SRC, os.path.join(dist, TEST_IWD), minify)
        print(f"  {TEST_IWD} ({n} files)")
        shutil.copy2(TEST_CFG, dist)
        print(f"  {os.path.basename(TEST_CFG)}")

    print(f"Done: {dist}")


if __name__ == "__main__":
    main()
