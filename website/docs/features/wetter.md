# Wetter

## Was macht es

Das Wetter kommt und geht während einer Map in einem **Zyklus aus vier Phasen**:

**Klar** → **Aufzug** (Wetter baut sich auf) → **Voll** → **Abklingen** → **Klar** → …

- Nach jeder klaren Phase (und beim Mapstart) entscheidet `back2uo_weatherfx_random` in Prozent,
  ob Wetter aufzieht. Sonst folgt eine weitere klare Phase.
- Die Länge jeder Phase schwankt zufällig zwischen 50 und 150 % der eingestellten Durchschnittswerte.
- Die **Art des Wetters hängt von der Map ab**: Winter-Maps bekommen Schnee (mit sichtbarem Atem),
  alle anderen Regen. Regen kann ein **Gewitter** mit Blitz und Donner sein und bringt auf Wunsch
  **Nebel** mit, dessen Dichte der Wetterstärke folgt.
- **Regen und Schnee sind für jeden Spieler gleich dicht**, egal wie viele Spieler auf dem Server sind.
  Je nach `back2uo_weatherfx_str` und Phase fällt Niesel, Regen oder ein Wolkenbruch, bei Schnee ab
  etwa Stärke 40 dichter, schräger Schnee.
- **Regen und Wind sind zu hören** und werden mit dem Wetter lauter und leiser. Unter einem Dach klingt
  der Regen gedämpft.
- Der Zustand bleibt über Runden erhalten (S&D): Wenn es in Runde 3 regnet, regnet es in Runde 4 weiter.
- Ein HUD-Symbol zeigt an, welches Wetter gerade aktiv ist (siehe [HUD-Anzeigen](hud.md)).

Admins können Regen, Schnee und Donner auch direkt auslösen, siehe [Admin-Befehle](../erste-schritte/admin-befehle.md).

!!! warning "Leistung"
    Hohe Werte bei `back2uo_weatherfx_str` können für Server und Spieler mit schwachen Rechnern
    zu Rucklern führen.
    Mit `back2uo_weatherfx_max` lässt sich die Regenmenge pro Spieler begrenzen.

## Einstellungen

<!-- cvars section="Weather Ambience System" -->

## Beispiel

Gelegentlich Wetter (jede vierte klare Phase), mittlere Stärke, etwa 5 Minuten Regen:

```cfg
set back2uo_weatherfx_active "1"
set back2uo_weatherfx_random "25"
set back2uo_weatherfx_str "40"
set back2uo_weather_clear "300"
set back2uo_weather_duration "300"
set back2uo_weather_change "90"

set back2uo_rainfx_active "1"
set back2uo_rainfog_active "1"
set back2uo_thunderfx_active "1"
set back2uo_snowfx_active "1"
set back2uo_coldbreath_active "1"
```
