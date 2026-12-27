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
    <!-- cvars builder -->                     the interactive config builder (data + container)

Several filters can be combined in one marker (they are ANDed). Section and subsection names in
markers are always the English names from the cfg.

Languages: the site is built once per language (mkdocs-static-i18n). The texts of the cfg are
English; website/i18n/cfg.<lang>.yml translates them. For every language other than English the
translation must be complete: missing entries are reported as warnings, which
`mkdocs build --strict` turns into errors. website/i18n/cfg.en.yml only fixes typos.

At the end of each build the hook warns about cvars of the config that no feature page shows,
and about markers that match nothing.

The hook also publishes a few images from the repository (banner/, screenshots/) without
copying them into website/docs/.
"""

from __future__ import annotations

import html
import json
import logging
import os
import re
import shlex

import yaml
from mkdocs.structure.files import File

log = logging.getLogger("mkdocs.hooks.cvars")

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CFG_PATH = os.path.join(ROOT, "back2uo", "back2uomod.cfg")
I18N_DIR = os.path.join(ROOT, "website", "i18n")
# Branch of the cfg link: set by .github/workflows/docs.yml to the branch being built
CFG_URL = "https://github.com/blackangelxl/back2uo/blob/" + (os.environ.get("DOCS_BRANCH") or "main") + "/back2uo/back2uomod.cfg"

# Language of the comments in back2uomod.cfg
SOURCE_LANG = "en"

# Repository images served under the given site path (site path -> repo path)
REPO_ASSETS = {
	"assets/repo/banner.gif": "banner/back2uo_mod.gif",
	"assets/repo/screenshot_1.jpg": "screenshots/61821.jpg",
	"assets/repo/screenshot_2.jpg": "screenshots/61822.jpg",
	"assets/repo/screenshot_3.jpg": "screenshots/61823.jpg",
	"assets/repo/screenshot_4.jpg": "screenshots/61824.jpg",
}

# Fixed texts of the generated tables
UI = {
	"de": {
		"col_cvar": "Cvar",
		"col_rec": "Empfohlen",
		"col_values": "Erlaubte Werte",
		"col_desc": "Beschreibung",
		"override": "pro Modus/Map",
		"override_title": "Mit _&lt;spielmodus&gt; und/oder _&lt;mapname&gt; am Namen überschreibbar",
		"repo": "Repo-cfg",
		"percent": "Prozent<br>100 = normal",
		"text_eg": "Text, z. B.",
		"text": "Text",
		"recommended": "Empfohlen",
		"none_title": "Keine Cvars gefunden",
		"none_body": "Der Marker passt zu keinem Eintrag in `back2uomod.cfg`.",
	},
	"en": {
		"col_cvar": "Cvar",
		"col_rec": "Recommended",
		"col_values": "Allowed values",
		"col_desc": "Description",
		"override": "per mode/map",
		"override_title": "Can be overridden with _&lt;gametype&gt; and/or _&lt;mapname&gt; appended to the name",
		"repo": "Repo cfg",
		"percent": "Percent<br>100 = normal",
		"text_eg": "Text, e.g.",
		"text": "Text",
		"recommended": "Recommended",
		"none_title": "No cvars found",
		"none_body": "The marker matches no entry in `back2uomod.cfg`.",
	},
}

MARKER_RE = re.compile(r"^(?P<indent>[ \t]*)<!--\s*cvars\b(?P<args>[^>]*?)-->[ \t]*$", re.M)
INLINE_COUNT_RE = re.compile(r"<!--\s*cvars\s+count\s*-->")
SET_RE = re.compile(r'^\s*set\s+(?P<name>back2uo_\w+)\s+"(?P<value>[^"]*)"\s*(?://\s*(?P<comment>.*))?$')
SUB_RE = re.compile(r"^//-(?P<name>.+?)-//\s*(?P<note>.*)$")
SECTION_RE = re.compile(r"^//\s+(?P<name>[^*/ ].*?)\s+//\s*$")
NUM_RE = re.compile(r"^\s*(-?\d+(?:\.\d+)?)")
OPT_RE = re.compile(r"^(-?\d+(?:\.\d+)?)\s*=\s*(.+)$")
RANGE_RE = re.compile(r"(-?\d+(?:\.\d+)?)\s*->\s*(-?\d+(?:\.\d+)?)|^(\d+)-(\d+)\b")

GSC_DIR = os.path.join(ROOT, "back2uo", "z_svr_back2uo_2.1")
GETCVARDEF_RE = re.compile(r'getcvardef\(\s*"(back2uo_\w+)"')

_cvars: list[dict] | None = None
_cfg_lines: list[str] | None = None
_overridable: set[str] | None = None
_shown: set[str] = set()
_lang: str = "de"
_tr_cache: dict[str, dict] = {}
_missing: dict[str, set[str]] = {}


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
	"""Splits an inline comment into description, allowed values, recommended, CoD2 1.3 value,
	notes inside the brackets and notes after them (tail)."""
	out = {"desc": "", "values": "", "recommended": "", "stock": "", "notes": [], "tail": [], "form": "plain"}
	comment = (comment or "").strip()
	if not comment:
		return out

	# Form "[ Name ][ Recommended = 100% || COD 2 1.3 = 100% ]" (weapon strength)
	if comment.startswith("["):
		groups = [comment[a + 1:b - 1].strip() for a, b in _split_top_groups(comment, "[", "]")]
		if groups:
			out["form"] = "brackets"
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
		out["tail"].append(after)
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
		for lineno, raw in enumerate(fh):
			line = raw.rstrip("\r\n")
			stripped = line.strip()
			m = SET_RE.match(stripped)
			if m:
				info = parse_comment(m.group("comment"))
				cvars.append({
					"name": m.group("name"),
					"value": m.group("value"),
					"section": section,
					"sub": sub,
					"subnote": sub_note,
					"line": lineno,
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


def get_cfg_lines() -> list[str]:
	global _cfg_lines
	if _cfg_lines is None:
		with open(CFG_PATH, encoding="utf-8", errors="replace") as fh:
			_cfg_lines = [l.rstrip("\r\n") for l in fh]
	return _cfg_lines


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
# Translation
# ---------------------------------------------------------------------------------------------

def _translations(lang: str) -> dict:
	if lang not in _tr_cache:
		path = os.path.join(I18N_DIR, f"cfg.{lang}.yml")
		data = {}
		if os.path.isfile(path):
			with open(path, encoding="utf-8") as fh:
				data = yaml.safe_load(fh) or {}
		elif lang != SOURCE_LANG:
			log.warning("cvars: Übersetzung %s fehlt", path)
		_tr_cache[lang] = {k: data.get(k) or {} for k in ("sections", "subs", "values", "notes", "cvars", "lines")}
	return _tr_cache[lang]


def _t(kind: str, text: str, lang: str) -> str:
	"""Translates one text of the cfg. Missing entries are recorded for non-English languages."""
	if not text:
		return text
	tr = _translations(lang)[kind]
	if text in tr:
		return tr[text]
	if lang != SOURCE_LANG:
		_missing.setdefault(kind, set()).add(text)
	return text


def ui(key: str, lang: str | None = None) -> str:
	lang = lang or _lang
	return UI.get(lang, UI["en"])[key]


def section_name(section: str, lang: str | None = None) -> str:
	return _t("sections", section, lang or _lang)


def sub_name(sub: str, lang: str | None = None) -> str:
	return _t("subs", sub, lang or _lang)


def localize(c: dict, lang: str | None = None) -> dict:
	"""Description, values and notes of a cvar in the given language."""
	lang = lang or _lang
	tr = _translations(lang)
	entry = tr["cvars"].get(c["name"])
	if isinstance(entry, dict):
		desc = entry.get("desc", c["desc"])
		values = entry.get("values")
	else:
		desc = entry
		values = None
	if desc is None:
		desc = c["desc"]
		if lang != SOURCE_LANG:
			_missing.setdefault("cvars", set()).add(c["name"])
	parts = [p.strip() for p in c["values"].split("|") if p.strip()]
	if values is None:
		values = " | ".join(_t("values", p, lang) for p in parts)
	return {
		"desc": desc,
		"values": values,
		"notes": [_t("notes", n, lang) for n in c["notes"]],
		"tail": [_t("notes", n, lang) for n in c["tail"]],
		"subnote": _t("notes", c["subnote"], lang) if c["subnote"] else "",
	}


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
		f"| {ui('col_cvar')} | {ui('col_rec')} | {ui('col_values')} | {ui('col_desc')} |",
		"|------|-----------|----------------|----------------------------|",
	]
	for c in rows:
		_shown.add(c["name"])
		loc = localize(c)
		rec = _cell(c["recommended"]) if c["recommended"] else "–"
		desc = _cell(loc["desc"]) or "–"
		extra = []
		if c["name"] in get_overridable():
			extra.append(f'<span title="{ui("override_title")}">:material-map-marker-path: {ui("override")}</span>')
		if c["stock"]:
			extra.append(f"CoD2 1.3: <code>{_cell(c['stock'])}</code>")
		if c["recommended"] and _norm(c["value"]) != _norm(c["recommended"]):
			extra.append(f'{ui("repo")}: <code>{_cell(c["value"]) or "&quot;&quot;"}</code>')
		for n in loc["notes"] + loc["tail"] + ([loc["subnote"]] if loc["subnote"] else []):
			extra.append(f"<em>{_cell(n)}</em>")
		if extra:
			desc += '<br><small class="b2u-meta">' + " · ".join(extra) + "</small>"
		values = _values_cell(loc["values"])
		if not values and c["recommended"].endswith("%"):
			values = ui("percent")
		if not values and not c["recommended"]:
			values = f'{ui("text_eg")} <code>"{_cell(c["value"])}"</code>' if c["value"] else ui("text")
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
			name = section_name(section)
			out.append(f"\n## {name}\n")
			if name != section:
				out.append(f"<small>`// {section} //`</small>\n")
		if c["sub"] != sub:
			flush()
			sub = c["sub"]
			out.append(f"\n### {sub_name(sub)}\n")
		rows.append(c)
	flush()
	return "\n".join(out)


# ---------------------------------------------------------------------------------------------
# Config builder
# ---------------------------------------------------------------------------------------------

def _num(text: str) -> float | None:
	m = NUM_RE.match(text or "")
	return float(m.group(1)) if m else None


def _fmt(n: float) -> str:
	return str(int(n)) if float(n).is_integer() else str(n)


def builder_field(c: dict, loc: dict) -> dict:
	"""Input type for the builder: select with options, number with optional limits, or text."""
	parts_en = [p.strip() for p in c["values"].split("|") if p.strip()]
	parts_loc = [p.strip() for p in loc["values"].split("|") if p.strip()]
	if len(parts_loc) != len(parts_en):
		parts_loc = parts_en
	opts, lows, highs = [], [], []
	free = False
	for en, lp in zip(parts_en, parts_loc):
		m = OPT_RE.match(en)
		if m:
			label = lp.split("=", 1)[1].strip() if "=" in lp else m.group(2)
			opts.append([m.group(1), label])
			continue
		m = RANGE_RE.search(en)
		if m:
			lo, hi = (m.group(1), m.group(2)) if m.group(1) is not None else (m.group(3), m.group(4))
			lows.append(float(lo))
			highs.append(float(hi))
		free = True
	rec = _num(c["recommended"])
	if opts and not free:
		return {"kind": "select", "opts": opts}
	if opts or lows or rec is not None:
		field = {"kind": "number", "opts": opts}
		if lows:
			vals = [float(o[0]) for o in opts]
			field["min"] = _fmt(min(lows + vals))
			field["max"] = _fmt(max(highs + vals))
		elif c["recommended"].endswith("%"):
			field["min"] = "0"
		return field
	return {"kind": "text"}


def _comment_de(c: dict, loc: dict, lang: str) -> str:
	"""Comment of a set line rebuilt in the given language."""
	rec_word = ui("recommended", lang)
	inner = []
	if loc["values"]:
		inner.append(loc["values"])
	if c["recommended"]:
		inner.append(f"{rec_word} = {c['recommended']}")
	if c["stock"]:
		inner.append(f"COD 2 1.3 = {c['stock']}")
	inner += loc["notes"]
	if c["form"] == "brackets":
		return f"[ {loc['desc']} ][ {' || '.join(inner)} ]"
	text = loc["desc"]
	if inner:
		text += f" ( {' || '.join(inner)} )"
	if loc["tail"]:
		text += " " + " ".join(loc["tail"])
	return text.strip()


def builder_template(lang: str) -> list:
	"""The cfg as line list: plain strings, and [cvar index, comment column, comment] per set line."""
	by_line = {c["line"]: i for i, c in enumerate(get_cvars())}
	src = get_cfg_lines()
	tr_lines = _translations(lang)["lines"] if lang != SOURCE_LANG else {}
	out: list = []
	fix_slashes = False  # the "/////" line under a translated section heading
	for n, line in enumerate(src):
		if n in by_line:
			c = get_cvars()[by_line[n]]
			col = line.find("//")
			if lang == SOURCE_LANG:
				comment = line[col + 2:].strip() if col >= 0 else ""
			else:
				comment = _comment_de(c, localize(c, lang), lang) if col >= 0 else ""
			out.append([by_line[n], col if col >= 0 else 0, comment])
			continue
		if lang == SOURCE_LANG:
			out.append(line)
			continue
		stripped = line.strip()
		if fix_slashes:
			fix_slashes = False
			if re.fullmatch(r"/{4,}", stripped):
				out.append("/" * len(out[-1]))
				continue
		if stripped in tr_lines:
			out.append(tr_lines[stripped])
			continue
		m = SUB_RE.match(stripped)
		if m:
			new = f"//-{sub_name(m.group('name').strip(), lang)}-//"
			note = m.group("note").strip()
			if note.startswith("("):
				new = new.ljust(line.find("(")) + f"({_t('notes', note.strip('() '), lang)} )"
			out.append(new)
			continue
		m = SECTION_RE.match(stripped)
		if m and 'value = "' not in stripped:
			new = f"// {section_name(m.group('name').strip(), lang)} //"
			if out and isinstance(out[-1], str) and re.fullmatch(r"/{4,}", out[-1].strip()):
				out[-1] = "/" * len(new)
			out.append(new)
			fix_slashes = True
			continue
		out.append(line)
	return out


def render_builder() -> str:
	lang = _lang
	cvars_out = []
	for c in get_cvars():
		loc = localize(c, lang)
		rec = _num(c["recommended"])
		entry = {
			"n": c["name"],
			"v": c["value"],
			"r": _fmt(rec) if rec is not None else None,
			"sec": section_name(c["section"], lang),
			"sub": sub_name(c["sub"], lang),
			"d": loc["desc"],
			"vals": loc["values"],
			"notes": loc["notes"] + loc["tail"] + ([loc["subnote"]] if loc["subnote"] else []),
			"st": c["stock"],
			"ov": c["name"] in get_overridable(),
			**builder_field(c, loc),
		}
		cvars_out.append(entry)
	data = {
		"lang": lang,
		"cvars": cvars_out,
		"tpl": {SOURCE_LANG: builder_template(SOURCE_LANG)},
	}
	if lang != SOURCE_LANG:
		data["tpl"][lang] = builder_template(lang)
	payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
	return (
		f'<div id="b2u-builder" class="b2u-builder" data-lang="{lang}"></div>\n'
		f'<script type="application/json" id="b2u-builder-data">{payload}</script>\n'
	)


# ---------------------------------------------------------------------------------------------
# Markers
# ---------------------------------------------------------------------------------------------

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
	if "builder" in opts:
		return render_builder()
	rows = _select(opts)
	if not rows:
		log.warning("cvars: Marker '%s' findet keine Cvars in back2uomod.cfg", match.group(0).strip())
		return f"!!! warning \"{ui('none_title')}\"\n    {ui('none_body')}\n"
	return render_table(rows)


def _page_base(src_uri: str) -> str:
	"""'referenz/alle-einstellungen.en.md' -> 'referenz/alle-einstellungen'"""
	base = src_uri[:-3] if src_uri.endswith(".md") else src_uri
	return re.sub(r"\.[a-z]{2}$", "", base)


# Pages whose tables do not count as "documented on a feature page"
NOT_FEATURE_PAGES = {"referenz/alle-einstellungen", "config-builder"}


# ---------------------------------------------------------------------------------------------
# MkDocs events
# ---------------------------------------------------------------------------------------------

def on_pre_build(config, **kwargs):
	global _cvars, _overridable, _cfg_lines, _lang
	_cvars = None
	_overridable = None
	_cfg_lines = None
	_tr_cache.clear()
	_missing.clear()
	_shown.clear()
	_lang = (config.theme.get("language") or "de").split("-")[0]
	if not os.path.isfile(CFG_PATH):
		log.error("cvars: %s nicht gefunden", CFG_PATH)
		return
	log.info("cvars: %d Cvars aus back2uomod.cfg gelesen (%s)", len(get_cvars()), _lang)


def on_files(files, config, **kwargs):
	for dest, src in REPO_ASSETS.items():
		abs_src = os.path.join(ROOT, src)
		if not os.path.isfile(abs_src):
			log.warning("cvars: Bild %s fehlt", src)
			continue
		if files.get_file_from_path(dest) is None:
			files.append(File.generated(config, dest, abs_src_path=abs_src))
	return files


def on_page_markdown(markdown, page, config, files, **kwargs):
	if "<!--" not in markdown:
		return markdown
	if _page_base(page.file.src_uri) in NOT_FEATURE_PAGES:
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
			"cvars [%s]: %d Cvars aus back2uomod.cfg stehen auf keiner Feature-Seite: %s",
			_lang, len(missing), ", ".join(missing),
		)
	else:
		log.info("cvars [%s]: alle %d Cvars sind auf Feature-Seiten dokumentiert", _lang, len(get_cvars()))
	# Make sure every cfg text is translated, even if no page shows it
	if _lang != SOURCE_LANG:
		for c in get_cvars():
			localize(c, _lang)
			section_name(c["section"], _lang)
			sub_name(c["sub"], _lang)
	labels = {"sections": "Abschnitte", "subs": "Unterabschnitte", "values": "Werte", "notes": "Hinweise", "cvars": "Cvars"}
	for kind, items in sorted(_missing.items()):
		log.warning(
			"cvars [%s]: %d %s ohne Übersetzung in website/i18n/cfg.%s.yml (%s): %s",
			_lang, len(items), labels.get(kind, kind), _lang, kind, " · ".join(sorted(items)),
		)
