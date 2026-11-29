---
hide:
  - navigation
  - toc
---

<div class="b2u-hero" markdown>
![Back2Uo Mod für Call of Duty 2](assets/repo/banner.gif){ width="640" }
</div>

# Back2Uo Mod v2.1

**Back2Uo** bringt die Kernelemente von *Call of Duty: United Offensive* in den Multiplayer von
*Call of Duty 2*: das UO-HUD, Sprinten mit Ausdauer, Ränge mit Artillerie per Fernglas,
Wetter und Kriegsatmosphäre, Blut, Medipacks und vieles mehr.

Diese Seite erklärt **jede Funktion der Mod**: was sie macht, mit welchen Cvars man sie einstellt
und wie eine typische Einstellung aussieht. Alle **<!-- cvars count --> Einstellungen** aus der
[`back2uomod.cfg`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/back2uo/back2uomod.cfg)
werden beim Bauen der Seite automatisch eingelesen, die Tabellen sind also immer auf dem Stand des Repos.

<div class="grid cards" markdown>

-   :material-rocket-launch:{ .lg .middle } **Erste Schritte**

    ---

    Mod auf dem Server installieren, Config laden, zk_libcod oder nicht.

    [:octicons-arrow-right-24: Installation](erste-schritte/installation.md)

-   :material-tune-variant:{ .lg .middle } **Einstellungen ändern**

    ---

    Wie die `back2uomod.cfg` aufgebaut ist und wie man Werte per Config oder Rcon ändert.

    [:octicons-arrow-right-24: Konfiguration](erste-schritte/konfiguration.md)

-   :material-file-cog:{ .lg .middle } **Config-Builder**

    ---

    Alle Einstellungen im Browser zusammenstellen und eine fertige `back2uomod.cfg` herunterladen.

    [:octicons-arrow-right-24: Config-Builder](config-builder.md)

-   :material-view-grid-outline:{ .lg .middle } **Alle Funktionen**

    ---

    Sprint, Ränge, Artillerie, Wetter, Mörser, Flugzeuge, MG-Überhitzung, Test-Bots …

    [:octicons-arrow-right-24: Funktionsübersicht](features/index.md)

-   :material-table-search:{ .lg .middle } **Cvar-Referenz**

    ---

    Jede Einstellung auf einer Seite, mit erlaubten Werten und Empfehlung. Tipp: Suche oben nutzen.

    [:octicons-arrow-right-24: Alle Einstellungen](referenz/alle-einstellungen.md)

</div>

## Auf einen Blick

| Bereich | Was es macht |
|---------|--------------|
| [Sprint](features/sprint.md) | Sprinten wie in UO mit Ausdauer, Keuchen und HUD-Anzeige |
| [Ranking-System](features/ranking.md) | 5 Ränge aus Punkten, Ausrüstung je Rang, Ränge über Stufe 5 |
| [Fernglas & Artillerie](features/artillerie.md) | Artillerieschlag per Fernglas ab einem bestimmten Rang |
| [Waffensystem](features/waffen.md) | Waffentypen, Waffenlimits pro Team, Granaten, kochbare Granaten |
| [Waffenstärke](features/waffenstaerke.md) | Schaden jeder Waffe in Prozent |
| [MG-Überhitzung](features/mg-ueberhitzung.md) | MGs überhitzen bei langen Feuerstößen |
| [Energie & Medipacks](features/energie.md) | Lebensanzeige, Fallschaden, Medipacks, Helm-Popping |
| [Wetter](features/wetter.md) | Regen, Schnee, Gewitter und Nebel im Wetterzyklus |
| [Kriegs-Ambience](features/kriegs-ambience.md) | Mörser, Flugzeuge mit Flak, Flakfeuer am Himmel |
| [Blut & Sounds](features/blut-und-sounds.md) | Blutspritzer, Blutlachen, Schmerz- und Todessounds, Sprüche |
| [Erkennung & Schutz](features/schutz.md) | AFK-Erkennung, Camper auf dem Kompass, Spawn-Schutz |
| [HUD-Anzeigen](features/hud.md) | UO-HUD, Haltung, Fernglas-Entfernung, Punktepanels |
| [Test-Bots](features/test-bots.md) | Bots laufen Waypoints ab und kämpfen wie Spieler |

Unterstützte Spielmodi: `dm`, `tdm`, `sd`, `ctf`, `hq`.

<div class="b2u-shots">
<img src="assets/repo/screenshot_1.jpg" alt="Server-Info-Menü" loading="lazy">
<img src="assets/repo/screenshot_2.jpg" alt="Artillerie per Fernglas" loading="lazy">
<img src="assets/repo/screenshot_3.jpg" alt="UO-HUD mit Nächste-Map-Nachricht" loading="lazy">
<img src="assets/repo/screenshot_4.jpg" alt="Kill-Meldung und Panzer" loading="lazy">
</div>
