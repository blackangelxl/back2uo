"""
MkDocs hook: builds the cvar tables of the Back2Uo docs from back2uo/back2uomod.cfg.

The config file is the single source of truth. Every "set back2uo_..." line with its inline
comment becomes one table row, so the website never falls behind the config.

Markers in the Markdown pages (each on its own line):

    <!-- cvars section="Sprint System" -->     all cvars of a section ("// Sprint System //")
    <!-- cvars sub="Player Sprinting" -->      all cvars of a subsection ("//-Player Sprinting-//")
    <!-- cvars names="back2uo_a back2uo_b" --> exactly these cvars, in this order
    <!-- cvars prefix="back2uo_sprint_" -->    all cvars whose name starts with the prefix
    <!-- cvars all -->                         the full reference, grouped by section/subsection
    <!-- cvars count -->                       number of cvars in the config (inline)

Several filters can be combined in one marker (they are ANDed).

At the end of the build the hook warns about cvars of the config that no feature page shows,
and about markers that match nothing. `mkdocs build --strict` turns these into errors.

The hook also publishes a few images from the repository (banner/, screenshots/) without
copying them into website/docs/.
"""

from __future__ import annotations

import html
import logging
import os
import re
import shlex

from mkdocs.structure.files import File

log = logging.getLogger("mkdocs.hooks.cvars")

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CFG_PATH = os.path.join(ROOT, "back2uo", "back2uomod.cfg")
CFG_URL = "https://github.com/blackangelxl/back2uo/blob/feature/test-driven/back2uo/back2uomod.cfg"

# Repository images served under the given site path (site path -> repo path)
REPO_ASSETS = {
	"assets/repo/banner.gif": "banner/back2uo_mod.gif",
	"assets/repo/screenshot_1.jpg": "screenshots/61821.jpg",
	"assets/repo/screenshot_2.jpg": "screenshots/61822.jpg",
	"assets/repo/screenshot_3.jpg": "screenshots/61823.jpg",
	"assets/repo/screenshot_4.jpg": "screenshots/61824.jpg",
}

# German names for the config sections, shown as headings in the full reference
SECTION_DE = {
	"Back2Uo Mod Settings": "Back2Uo Mod-Einstellungen",
	"COD 2 Elements": "CoD2-Elemente",
	"COD 2 Menu Notifications": "CoD2-Menü",
	"Messages System": "Nachrichtensystem",
	"Weather Ambience System": "Wetter-Ambience",
	"War Ambience System": "Kriegs-Ambience",
	"[ Detection | Protection ] System": "Erkennung & Schutz",
	"Blood System": "Blutsystem",
	"Player Sounds": "Spieler-Sounds",
	"Points System": "Punktesystem",
	"Hud Display System": "HUD-Anzeigen",
	"Player Energy System": "Spieler-Energie",
	"Sprint System": "Sprintsystem",
	"Bullet Drop": "Bullet Drop",
	"Ranking System": "Ranking-System",
	"Weapon System": "Waffensystem",
	"Weapon Strength": "Waffenstärke",
	"Turret Overheat": "MG-Überhitzung",
}

MARKER_RE = re.compile(r"^(?P<indent>[ \t]*)<!--\s*cvars\b(?P<args>[^>]*?)-->[ \t]*$", re.M)
INLINE_COUNT_RE = re.compile(r"<!--\s*cvars\s+count\s*-->")
SET_RE = re.compile(r'^\s*set\s+(?P<name>back2uo_\w+)\s+"(?P<value>[^"]*)"\s*(?://\s*(?P<comment>.*))?$')
SUB_RE = re.compile(r"^//-(?P<name>.+?)-//\s*(?P<note>.*)$")
SECTION_RE = re.compile(r"^//\s+(?P<name>[^*/ ].*?)\s+//\s*$")

GSC_DIR = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1")
GETCVARDEF_RE = re.compile(r'getcvardef\(\s*"(back2uo_\w+)"')

_cvars: list[dict] | None = None
_overridable: set[str] | None = None
_shown: set[str] = set()


# ---------------------------------------------------------------------------------------------
# Config parser
# ---------------------------------------------------------------------------------------------

def _split_top_groups(text: str, open_ch: str, close_ch: str):
	"""Yields (start, end) of every top-level bracket group in text."""
	depth = 0
	start = None
	for i, ch in enumerate(text):
		if ch == open_ch:
			if depth == 0:
				start = i
			depth += 1
		elif ch == close_ch and depth > 0:
			depth -= 1
			if depth == 0:
				yield start, i + 1


def parse_comment(comment: str) -> dict:
	"""Splits an inline comment into description, allowed values, recommended, CoD2 1.3 value, notes."""
	out = {"desc": "", "values": "", "recommended": "", "stock": "", "notes": []}
	comment = (comment or "").strip()
	if not comment:
		return out

	# Form "[ Name ][ Recommended = 100% || COD 2 1.3 = 100% ]" (weapon strength)
	if comment.startswith("["):
		groups = [comment[a + 1:b - 1].strip() for a, b in _split_top_groups(comment, "[", "]")]
		if groups:
			out["desc"] = groups[0]
			for g in groups[1:]:
				_parse_inner(g, out)
			return out

	# Form "Description ( values || Recommended = x || COD 2 1.3 = y ) tail"
	groups = [(a, b) for a, b in _split_top_groups(comment, "(", ")") if "=" in comment[a:b]]
	if not groups:
		out["desc"] = comment
		return out
	a, b = groups[-1]
	inner = comment[a + 1:b - 1]
	before = comment[:a].strip().rstrip(",")
	after = comment[b:].strip().lstrip(",").strip()
	out["desc"] = before
	_parse_inner(inner, out)
	if after:
		out["notes"].append(after)
	return out


def _parse_inner(inner: str, out: dict):
	for part in [p.strip() for p in inner.split("||")]:
		if not part:
			continue
		m = re.match(r"(?i)^recommended\s*=\s*(.+)$", part)
		if m:
			out["recommended"] = m.group(1).strip()
			continue
		m = re.match(r"(?i)^cod\s*2\s*1\.3\s*=\s*(.+)$", part)
		if m:
			out["stock"] = m.group(1).strip()
			continue
		if not out["values"]:
			out["values"] = part
		else:
			out["notes"].append(part)


def load_cvars(path: str = CFG_PATH) -> list[dict]:
	cvars = []
	section = ""
	sub = ""
	sub_note = ""
	with open(path, encoding="utf-8", errors="replace") as fh:
		for raw in fh:
			line = raw.rstrip("\r\n")
			stripped = line.strip()
			m = SET_RE.match(stripped)
			if m:
				info = parse_comment(m.group("comment"))
				if sub_note:
					info["notes"].append(sub_note)
				cvars.append({
					"name": m.group("name"),
					"value": m.group("value"),
					"section": section,
					"sub": sub,
					**info,
				})
				continue
			m = SUB_RE.match(stripped)
			if m:
				sub = m.group("name").strip()
				note = m.group("note").strip()
				sub_note = note.strip("() ") if note.startswith("(") else ""
				continue
			m = SECTION_RE.match(stripped)
			if m and 'value = "' not in stripped:
				name = m.group("name").strip()
				name = re.sub(r"\s*\(.*\)\s*$", "", name)  # "Weapon Strength ( Value = ... )"
				section = name
				sub = ""
				sub_note = ""
	return cvars


def get_overridable() -> set[str]:
	"""Cvars read with back2uo_getcvardef(): these take _<gametype> / _<mapname> overrides."""
	global _overridable
	if _overridable is None:
		_overridable = set()
		for base, _dirs, names in os.walk(GSC_DIR):
			for n in names:
				if n.endswith(".gsc"):
					with open(os.path.join(base, n), encoding="utf-8", errors="replace") as fh:
						_overridable.update(GETCVARDEF_RE.findall(fh.read()))
	return _overridable


def get_cvars() -> list[dict]:
	global _cvars
	if _cvars is None:
		_cvars = load_cvars()
	return _cvars


# ---------------------------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------------------------

def _cell(text: str) -> str:
	text = html.escape(text, quote=False)
	return text.replace("|", "&#124;").strip()


def _values_cell(values: str) -> str:
	"""'0 = Off | 1 = On' -> '0 = Off<br>1 = On'"""
	if not values:
		return ""
	parts = [p.strip() for p in values.split("|") if p.strip()]
	return "<br>".join(_cell(p) for p in parts)


def _norm(v: str) -> str:
	v = v.strip().lower()
	v = re.sub(r"\s*(points?|seconds?|%)\s*$", "", v)
	return v


def render_table(rows: list[dict]) -> str:
	lines = [
		"| Cvar | Empfohlen | Erlaubte Werte | Beschreibung (aus der cfg) |",
		"|------|-----------|----------------|----------------------------|",
	]
	for c in rows:
		_shown.add(c["name"])
		rec = _cell(c["recommended"]) if c["recommended"] else "–"
		desc = _cell(c["desc"]) or "–"
		extra = []
		if c["name"] in get_overridable():
			extra.append('<span title="Mit _&lt;spielmodus&gt; und/oder _&lt;mapname&gt; am Namen überschreibbar">:material-map-marker-path: pro Modus/Map</span>')
		if c["stock"]:
			extra.append(f"CoD2 1.3: <code>{_cell(c['stock'])}</code>")
		if c["recommended"] and _norm(c["value"]) != _norm(c["recommended"]):
			extra.append(f'Repo-cfg: <code>{_cell(c["value"]) or "&quot;&quot;"}</code>')
		for n in c["notes"]:
			extra.append(f"<em>{_cell(n)}</em>")
		if extra:
			desc += '<br><small class="b2u-meta">' + " · ".join(extra) + "</small>"
		values = _values_cell(c["values"])
		if not values and c["recommended"].endswith("%"):
			values = "Prozent<br>100 = normal"
		if not values and not c["recommended"]:
			values = f'Text, z. B. <code>"{_cell(c["value"])}"</code>' if c["value"] else "Text"
		lines.append(f'| <code class="b2u-cvar">{c["name"]}</code> | {rec} | {values} | {desc} |')
	return "\n".join(lines) + "\n"


def _parse_args(args: str) -> dict:
	out = {}
	for tok in shlex.split(args):
		if "=" in tok:
			k, v = tok.split("=", 1)
			out[k.strip()] = v.strip()
		else:
			out[tok.strip()] = True
	return out


def _select(opts: dict) -> list[dict]:
	rows = get_cvars()
	if "names" in opts:
		by_name = {c["name"]: c for c in rows}
		wanted = opts["names"].split()
		missing = [n for n in wanted if n not in by_name]
		for n in missing:
			log.warning("cvars: '%s' steht nicht in back2uomod.cfg", n)
		rows = [by_name[n] for n in wanted if n in by_name]
	if "section" in opts:
		rows = [c for c in rows if c["section"] == opts["section"]]
	if "sub" in opts:
		subs = [s.strip() for s in opts["sub"].split(";")]
		rows = [c for c in rows if c["sub"] in subs]
	if "prefix" in opts:
		rows = [c for c in rows if c["name"].startswith(opts["prefix"])]
	return rows


def render_all() -> str:
	out = []
	section = None
	sub = None
	rows: list[dict] = []

	def flush():
		if rows:
			out.append(render_table(rows))
			rows.clear()

	for c in get_cvars():
		if c["section"] != section:
			flush()
			section = c["section"]
			sub = None
			out.append(f"\n## {SECTION_DE.get(section, section)}\n")
			if SECTION_DE.get(section, section) != section:
				out.append(f"<small>`// {section} //`</small>\n")
		if c["sub"] != sub:
			flush()
			sub = c["sub"]
			out.append(f"\n### {sub}\n")
		rows.append(c)
	flush()
	return "\n".join(out)


def _replace(match: re.Match) -> str:
	"""Renders a marker; keeps its indentation so tables work inside tabs and admonitions."""
	indent = match.group("indent")
	text = _render_marker(match)
	return "\n".join(indent + line if line.strip() else line for line in text.split("\n"))


def _render_marker(match: re.Match) -> str:
	opts = _parse_args(match.group("args"))
	if "all" in opts:
		return render_all()
	if "count" in opts:
		return str(len(get_cvars()))
	rows = _select(opts)
	if not rows:
		log.warning("cvars: Marker '%s' findet keine Cvars in back2uomod.cfg", match.group(0).strip())
		return "!!! warning \"Keine Cvars gefunden\"\n    Der Marker passt zu keinem Eintrag in `back2uomod.cfg`.\n"
	return render_table(rows)


# ---------------------------------------------------------------------------------------------
# MkDocs events
# ---------------------------------------------------------------------------------------------

def on_pre_build(config, **kwargs):
	global _cvars, _overridable
	_cvars = None
	_overridable = None
	_shown.clear()
	if not os.path.isfile(CFG_PATH):
		log.error("cvars: %s nicht gefunden", CFG_PATH)
		return
	log.info("cvars: %d Cvars aus back2uomod.cfg gelesen", len(get_cvars()))


def on_files(files, config, **kwargs):
	for dest, src in REPO_ASSETS.items():
		abs_src = os.path.join(ROOT, src)
		if not os.path.isfile(abs_src):
			log.warning("cvars: Bild %s fehlt", src)
			continue
		files.append(File.generated(config, dest, abs_src_path=abs_src))
	return files


def on_page_markdown(markdown, page, config, files, **kwargs):
	if "<!--" not in markdown:
		return markdown
	if page.file.src_uri == "referenz/alle-einstellungen.md":
		# The full reference does not count as "documented on a feature page"
		before = set(_shown)
		md = MARKER_RE.sub(_replace, markdown)
		_shown.clear()
		_shown.update(before)
	else:
		md = MARKER_RE.sub(_replace, markdown)
	md = INLINE_COUNT_RE.sub(lambda m: str(len(get_cvars())), md)
	return md


def on_post_build(config, **kwargs):
	missing = [c["name"] for c in get_cvars() if c["name"] not in _shown]
	if missing:
		log.warning(
			"cvars: %d Cvars aus back2uomod.cfg stehen auf keiner Feature-Seite: %s",
			len(missing), ", ".join(missing),
		)
	else:
		log.info("cvars: alle %d Cvars sind auf Feature-Seiten dokumentiert", len(get_cvars()))
