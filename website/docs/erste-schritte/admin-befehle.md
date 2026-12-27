# Admin-Befehle

## Was macht es

Mit einem Admin-Passwort kann ein Spieler einige Mod-Funktionen direkt im Spiel auslösen,
ohne Rcon. Praktisch zum Testen und für Events.

Nach **3 falschen Passwörtern** ist der Spieler für die aktuelle Map von den Befehlen gesperrt.

## Einstellungen

<!-- cvars sub="Admin Commands" -->

Ein **leeres Passwort schaltet alle Befehle aus**. Auf einem öffentlichen Server unbedingt ein
eigenes Passwort setzen oder leer lassen.

## Befehle

Die Befehle werden in der Spielerkonsole (`^`) eingegeben:

| Befehl | Wirkung |
|--------|---------|
| `/openscriptmenu -1 b2u_artillery:<passwort>` | Gibt dir selbst einen Artillerieschlag |
| `/openscriptmenu -1 b2u_airplanes:<anzahl>:<passwort>` | Startet einen Flugzeug-Überflug (`0` = Anzahl aus `back2uo_airplanes_max_count`, sonst 1 bis 6) |
| `/openscriptmenu -1 b2u_mortar:<passwort>` | Startet einen Mörserbeschuss |
| `/openscriptmenu -1 b2u_ambtracer:<passwort>` | Startet eine Welle Flakfeuer am Himmel |
| `/openscriptmenu -1 b2u_thunderfx:<passwort>` | Spielt einen Blitz mit Donner ab |
| `/openscriptmenu -1 b2u_rainfx:<passwort>` | Regen an/aus für die aktuelle Runde (ersetzt Schnee) |
| `/openscriptmenu -1 b2u_snowfx:<passwort>` | Schnee an/aus für die aktuelle Runde (ersetzt Regen) |
| `/openscriptmenu -1 b2u_botattack:<0\|1>:<passwort>` | Test-Bots greifen an (`1`) oder laufen nur herum (`0`) |
| `/openscriptmenu -1 b2u_botskill:<1-3>:<passwort>` | Bot-Skill 1 = Leicht bis 3 = Schwer, auch für lebende Bots |
| `/openscriptmenu -1 b2u_botjoin:<anzahl>:<passwort>` | `<anzahl>` Test-Bots hinzufügen (1–64), jeder ins Team mit weniger Spielern |

## Beispiel

```cfg
// back2uomod.cfg
set back2uo_admin_password "geheim123"
```

Im Spiel einen Flugzeug-Überflug mit 4 Flugzeugen starten:

```text
/openscriptmenu -1 b2u_airplanes:4:geheim123
```
