# An der Doku mitarbeiten

Die Webseite ist mit [MkDocs](https://www.mkdocs.org/) und dem
[Material-Theme](https://squidfunk.github.io/mkdocs-material/) gebaut und erscheint auf
**Deutsch und Englisch** ([mkdocs-static-i18n](https://github.com/ultrabug/mkdocs-static-i18n)).

## Wo was liegt

```text
mkdocs.yml                       Einstellungen, Navigation und Sprachen der Webseite
website/docs/                    die Seiten als Markdown
website/docs/features/           eine Seite pro Funktion
website/docs/config-builder.md   der Config-Builder
website/docs/assets/javascripts/config-builder.js   Logik des Config-Builders
website/hooks/cvars.py           erzeugt Cvar-Tabellen und Builder-Daten aus back2uo/back2uomod.cfg
website/i18n/cfg.de.yml          deutsche Übersetzung der cfg-Kommentare
website/i18n/cfg.en.yml          Korrekturen für die englischen cfg-Texte
website/requirements.txt         Python-Pakete für den Build
.github/workflows/docs.yml       baut und veröffentlicht die Seite auf GitHub Pages
```

## Lokal ansehen

```sh
pip install -r website/requirements.txt
mkdocs serve
```

Dann <http://127.0.0.1:8000/> öffnen (englisch: <http://127.0.0.1:8000/en/>). Änderungen an
Markdown **und** an der `back2uomod.cfg` erscheinen beim Speichern sofort.

## Zwei Sprachen

Jede Seite gibt es zweimal, nebeneinander im selben Ordner:

| Datei | Sprache | Adresse |
|-------|---------|---------|
| `features/sprint.md` | Deutsch (Standard) | `/features/sprint/` |
| `features/sprint.en.md` | Englisch | `/en/features/sprint/` |

- Fehlt die `.en.md`, zeigt die englische Seite den deutschen Text.
- Links zeigen immer auf die deutsche Datei (`[Sprint](sprint.md)`), die englische Seite
  verlinkt automatisch auf die englische Version. Anker (`#...`) richten sich nach der
  Überschrift in der jeweiligen Sprache.
- Die Namen in der Navigation übersetzt `nav_translations` in der `mkdocs.yml`.

## Cvar-Tabellen

Die Tabellen werden **nicht von Hand gepflegt**. Ein Marker in der Seite sagt, welche Cvars
hineinkommen:

| Marker | Inhalt |
|--------|--------|
| `<!-- cvars section="Sprint System" -->` | alle Cvars eines Abschnitts (`// Sprint System //` in der cfg) |
| `<!-- cvars sub="Player Sprinting" -->` | alle Cvars eines Unterabschnitts (`//-Player Sprinting-//`) |
| `<!-- cvars sub="Debug;Test Bots" -->` | mehrere Unterabschnitte, mit `;` getrennt |
| `<!-- cvars prefix="back2uo_rank1_" -->` | alle Cvars mit diesem Anfang |
| `<!-- cvars names="back2uo_a back2uo_b" -->` | genau diese Cvars |
| `<!-- cvars all -->` | die komplette Referenz |
| `<!-- cvars count -->` | Anzahl der Cvars |
| `<!-- cvars builder -->` | der Config-Builder |

Die Namen in den Markern sind immer die **englischen Namen aus der cfg**, auch auf deutschen
Seiten. Damit eine Tabelle gut aussieht, sollte der Kommentar in der cfg das übliche Format haben:

```cfg
set back2uo_beispiel "1"   // Beschreibung ( 0 = Off | 1 = On || Recommended = 1 || COD 2 1.3 = 0 )
```

### Deutsche Texte

Die cfg ist auf Englisch kommentiert. Die deutschen Seiten und die deutsche cfg im Config-Builder
nehmen die Texte aus `website/i18n/cfg.de.yml`:

```yaml
subs:
  "Player Sprinting": "Sprinten"           # Unterabschnitt
values:
  "Value = 1 -> 15 Seconds": "Wert = 1 bis 15 Sekunden"   # ein Teil der erlaubten Werte
notes:
  "needs zk_libcod": "braucht zk_libcod"   # Hinweis im Kommentar
cvars:
  back2uo_sprint_length: "Ausdauer beim Sprinten"          # Beschreibung der Cvar
```

Fehlt eine Übersetzung, meldet der Build genau, welcher Text fehlt.

### Neue Funktion dokumentieren

1. Cvars mit Kommentar in `back2uo/back2uomod.cfg` eintragen.
2. Deutsche Texte der neuen Cvars, Werte und Unterabschnitte in `website/i18n/cfg.de.yml` eintragen.
3. Seite `website/docs/features/<name>.md` mit den Abschnitten *Was macht es*, *Einstellungen*
   (mit Marker) und *Beispiel* anlegen, dazu die englische Fassung `<name>.en.md`.
4. Seite in `mkdocs.yml` unter `nav:` eintragen und den Titel unter `nav_translations` übersetzen.

Der Config-Builder übernimmt neue Cvars automatisch.

Beim Bauen meldet der Hook als Warnung jede Cvar der cfg, die auf **keiner** Funktionsseite
erscheint, jeden Marker, der nichts findet, und jeden cfg-Text ohne deutsche Übersetzung. Der
GitHub-Build läuft mit `--strict`, dort werden diese Warnungen zu Fehlern.
