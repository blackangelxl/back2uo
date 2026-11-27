# An der Doku mitarbeiten

Die Webseite ist mit [MkDocs](https://www.mkdocs.org/) und dem
[Material-Theme](https://squidfunk.github.io/mkdocs-material/) gebaut.

## Wo was liegt

```text
mkdocs.yml                     Einstellungen und Navigation der Webseite
website/docs/                  die Seiten als Markdown
website/docs/features/         eine Seite pro Funktion
website/hooks/cvars.py         erzeugt die Cvar-Tabellen aus back2uo/back2uomod.cfg
website/requirements.txt       Python-Pakete für den Build
.github/workflows/docs.yml     baut und veröffentlicht die Seite auf GitHub Pages
```

## Lokal ansehen

```sh
pip install -r website/requirements.txt
mkdocs serve
```

Dann <http://127.0.0.1:8000/> öffnen. Änderungen an Markdown **und** an der `back2uomod.cfg`
erscheinen beim Speichern sofort.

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

Damit eine Tabelle gut aussieht, sollte der Kommentar in der cfg das übliche Format haben:

```cfg
set back2uo_beispiel "1"   // Beschreibung ( 0 = Off | 1 = On || Recommended = 1 || COD 2 1.3 = 0 )
```

### Neue Funktion dokumentieren

1. Cvars mit Kommentar in `back2uo/back2uomod.cfg` eintragen.
2. Seite `website/docs/features/<name>.md` mit den Abschnitten *Was macht es*, *Einstellungen*
   (mit Marker) und *Beispiel* anlegen.
3. Seite in `mkdocs.yml` unter `nav:` eintragen.

Beim Bauen meldet der Hook als Warnung jede Cvar der cfg, die auf **keiner** Funktionsseite
erscheint, und jeden Marker, der nichts findet. Der GitHub-Build läuft mit `--strict`, dort werden
diese Warnungen zu Fehlern.
