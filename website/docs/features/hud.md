# HUD-Anzeigen

## Was macht es

Back2Uo ersetzt das CoD2-HUD durch ein HUD im Stil von *United Offensive*.

- **Wetter- & Ambience-Symbol**: zeigt, ob gerade Regen, Schnee, Mörser usw. aktiv sind.
- **Spielerposition**: zeigt die Haltung (stehen, hocken, liegen) und beim Sprinten die Ausdauer.
- **Punkteanzeige**:
    - *Deathmatch*: eigenes Panel mit der eigenen Punktzahl.
    - *Teammodi*: Team-Panel mit mehr Details, z. B. wie viele Spieler pro Team noch leben.
- **Fernglas-Entfernung**: Beim Blick durchs Fernglas steht die Entfernung zum Ziel in Metern.
  Wichtig für die [Artillerie](artillerie.md): Abfeuern geht nur, wenn ein Wert angezeigt wird.
- **Treffer-Anzeige**: Nach einem Kill erscheinen Entfernung zum Opfer und das getroffene Körperteil.
- **Killcam-Filter**: Ein halbtransparenter Grau- oder Sepia-Filter liegt über der Killcam, damit
  sie sich klar vom Spiel abhebt. CoD2 kann das Bild per Skript nicht wirklich entsättigen, der
  Filter schwächt die Farben nur ab. Je höher `back2uo_killcam_filter_alpha`, desto farbloser, aber auch kontrastärmer das Bild.

Die Rang-Anzeige gehört zum [Ranking-System](ranking.md), die Lebensanzeige zu
[Energie & Medipacks](energie.md), die Standard-HUD-Elemente von CoD2 (Kompass, Munition …) zu den
[CoD2-Elementen](cod2-elemente.md).

## Einstellungen

<!-- cvars section="Hud Display System" -->

## Beispiel

```cfg
set back2uo_hudfx_active "1"
set back2uo_playerposition "1"
set back2uo_killcam_filter "1"
set back2uo_killcam_filter_alpha "0.5"
set back2uo_playerscore "1"
set back2uo_teamscore "1"
set back2uo_hudscore_alpha "0.7"
set back2uo_binocular_distance "1"
set back2uo_hit_distance_active "1"
```
