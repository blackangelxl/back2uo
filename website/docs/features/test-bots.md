# Test-Bots

## Was macht es

Test-Bots füllen den Server zum Testen der Mod, z. B. im LAN oder auf einem Testserver.

!!! warning "In der mitgelieferten Config eingeschaltet"
    Die `back2uomod.cfg` startet mit `back2uo_testbots_active "1"` und 8 Bots. Auf einem Server
    ohne Bots auf `"0"` setzen.

- Die Bots laufen auf allen Standard-Maps und auf Dawnville Classic entlang von **Waypoints**,
  klettern, springen, nutzen Leitern und kämpfen wie Spieler, inklusive Nahkampf.
- Sie suchen 4-mal pro Sekunde nach sichtbaren Gegnern (Sichtfeld 120°, rundum bis 300 Einheiten),
  drehen sich zum Gegner, reagieren mit Verzögerung und schießen mit einem Zielfehler, der kleiner
  wird, je länger sie den Gegner sehen. Scharfschützen zoomen.
- Ohne Gegner laufen sie zu zufälligen Zielen oder dorthin, wo zuletzt ein Gegner war.
- Bleibt ein Bot hängen, springt er, weicht seitlich aus oder plant eine neue Route.
- Auf Maps ohne Waypoints laufen sie geradeaus und drehen an Wänden ab.
- Bots bekommen Namen, die zu ihrem Team passen.

!!! info "Benötigt zk_libcod"
    Die Bots bewegen sich über die Bot-Funktionen von zk_libcod und dieselben Regeln wie
    Spieler. **Ohne zk_libcod stehen sie still.** Die Wegfindung (`graph*`) und die Gegnersuche
    (`getPlayersByViewOriginInRange`) kommen aus den Extra-Modulen, siehe
    [Installation](../erste-schritte/installation.md#mit-oder-ohne-zk_libcod).

### Skill

| Skill | Reaktion | Zielen | Drehen |
|-------|----------|--------|--------|
| 1 = Leicht | langsam | ungenau | langsam |
| 2 = Normal | mittel | mittel | mittel |
| 3 = Schwer | schnell | genau | schnell |

Skill und Angriff lassen sich auch im laufenden Spiel ändern, mit den
[Admin-Befehlen](../erste-schritte/admin-befehle.md) `b2u_botskill` und `b2u_botattack`.
Mit `b2u_botjoin` kommen weitere Bots ins laufende Spiel, jeder ins Team mit weniger Spielern.

## Einstellungen

<!-- cvars sub="Test Bots" -->

## Beispiel

8 Bots, die nur die Karte ablaufen (z. B. zum Testen von Wetter oder Mörsern). Sie schießen nicht,
schlagen aber einen Gegner, der direkt vor ihnen steht:

```cfg
set back2uo_testbots_active "1"
set back2uo_testbots "8"
set back2uo_testbots_skill "2"
set back2uo_testbots_attack "0"
```

Im Spiel auf „Angriff“ und schwer umschalten:

```text
/openscriptmenu -1 b2u_botattack:1:<passwort>
/openscriptmenu -1 b2u_botskill:3:<passwort>
/openscriptmenu -1 b2u_botjoin:4:<passwort>
```

??? note "Für Entwickler: Waypoints"
    Die Waypoint-Skripte unter `back2uo/z_svr_back2uo_2.1/back2uo/bots/waypoints/` werden aus
    MeatBot-Waypoints (`tools/waypoints_mbot/<map>_tdm.wp`) erzeugt:
    `python tools/wp2gsc.py`. Quelle der Waypoints:
    [Bot Warfare for CoD2](https://github.com/ineedbots/cod2m_bot_warfare).
