# Contributing to the docs

The website is built with [MkDocs](https://www.mkdocs.org/) and the
[Material theme](https://squidfunk.github.io/mkdocs-material/) and is available in
**German and English** ([mkdocs-static-i18n](https://github.com/ultrabug/mkdocs-static-i18n)).

## Where things are

```text
mkdocs.yml                       settings, navigation and languages of the website
website/docs/                    the pages as Markdown
website/docs/features/           one page per feature
website/docs/config-builder.md   the config builder
website/docs/assets/javascripts/config-builder.js   logic of the config builder
website/hooks/cvars.py           generates cvar tables and builder data from back2uo/back2uomod.cfg
website/i18n/cfg.de.yml          German translation of the cfg comments
website/i18n/cfg.en.yml          corrections for the English cfg texts
website/requirements.txt         Python packages for the build
.github/workflows/docs.yml       builds and publishes the site on GitHub Pages
```

## Viewing locally

```sh
pip install -r website/requirements.txt
mkdocs serve
```

Then open <http://127.0.0.1:8000/en/> (German: <http://127.0.0.1:8000/>). Changes to Markdown
**and** to `back2uomod.cfg` show up as soon as you save.

## Two languages

Every page exists twice, side by side in the same folder:

| File | Language | Address |
|------|----------|---------|
| `features/sprint.md` | German (default) | `/features/sprint/` |
| `features/sprint.en.md` | English | `/en/features/sprint/` |

- If the `.en.md` is missing, the English page shows the German text.
- Links always point to the German file (`[Sprint](sprint.md)`); the English page automatically
  links to the English version. Anchors (`#...`) follow the heading in the respective language.
- `nav_translations` in `mkdocs.yml` translates the names in the navigation.

## Cvar tables

The tables are **not maintained by hand**. A marker in the page says which cvars go in:

| Marker | Content |
|--------|---------|
| `<!-- cvars section="Sprint System" -->` | all cvars of a section (`// Sprint System //` in the cfg) |
| `<!-- cvars sub="Player Sprinting" -->` | all cvars of a subsection (`//-Player Sprinting-//`) |
| `<!-- cvars sub="Debug;Test Bots" -->` | several subsections, separated by `;` |
| `<!-- cvars prefix="back2uo_rank1_" -->` | all cvars starting with this prefix |
| `<!-- cvars names="back2uo_a back2uo_b" -->` | exactly these cvars |
| `<!-- cvars all -->` | the complete reference |
| `<!-- cvars count -->` | number of cvars |
| `<!-- cvars builder -->` | the config builder |

The names in the markers are always the **English names from the cfg**. For a table to look
good, the comment in the cfg should have the usual format:

```cfg
set back2uo_example "1"   // Description ( 0 = Off | 1 = On || Recommended = 1 || COD 2 1.3 = 0 )
```

### German texts

The cfg is commented in English. The German pages and the German cfg of the config builder take
their texts from `website/i18n/cfg.de.yml`. If a translation is missing, the build reports
exactly which text is missing.

### Documenting a new feature

1. Add the cvars with a comment to `back2uo/back2uomod.cfg`.
2. Add German texts for the new cvars, values and subsections to `website/i18n/cfg.de.yml`.
3. Create the page `website/docs/features/<name>.md` with the sections *Was macht es*,
   *Einstellungen* (with marker) and *Beispiel*, plus the English version `<name>.en.md`.
4. Add the page to `nav:` in `mkdocs.yml` and translate its title under `nav_translations`.

The config builder picks up new cvars automatically.

During the build the hook warns about every cvar of the cfg that appears on **no** feature page,
every marker that finds nothing and every cfg text without a German translation. The GitHub build
runs with `--strict`, where these warnings become errors.
