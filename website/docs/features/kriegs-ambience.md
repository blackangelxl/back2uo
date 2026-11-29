# Kriegs-Ambience

## Was macht es

Kriegseffekte lassen die Map lebendig wirken. `back2uo_warfx_random` bestimmt in Prozent, wie
oft überhaupt Effekte kommen.

### Mörser

Mörsergranaten schlagen zufällig auf der Map ein, mit optionalem Warnpfeifen, Erdbeben-Effekt
(Bildschirm wackelt) und **echtem Schaden** im eingestellten Radius.

### Flugzeuge

Flugzeugstaffeln überfliegen die Map. Auf Wunsch schießt **Flak** auf sie, und getroffene
Flugzeuge können **abstürzen**.

!!! info "Nur auf großen Maps"
    Auf kleinen Maps (unter 6500 Einheiten Länge und Breite) fliegen keine Flugzeuge.
    Die Flugbahnen und Map-Grenzen kommen aus dem Trace-Cache (`back2uo/tracecache/`), damit
    der Server sie nicht bei jedem Mapstart neu berechnen muss.

### Flakfeuer am Himmel

Leuchtspur-Flakfeuer in der Ferne, ohne Flugzeuge, als Hintergrundkulisse.

!!! tip "Anzahl 0 = zufällig"
    Bei allen `*_max_count`-Cvars bedeutet `0`, dass die Anzahl bei jedem Mal zufällig gewählt wird.

Admins können Mörser, Flugzeuge und Flakfeuer per [Admin-Befehl](../erste-schritte/admin-befehle.md) auslösen.

## Einstellungen

<!-- cvars section="War Ambience System" -->

## Beispiel

Atmosphäre ohne Schaden: Mörser nur zur Kulisse, Flugzeuge können abgeschossen werden:

```cfg
set back2uo_warfx_active "1"
set back2uo_warfx_random "40"

set back2uo_mortar_active "1"
set back2uo_mortar_max_count "0"
set back2uo_mortar_alert "1"
set back2uo_mortar_quake "1"
set back2uo_mortar_damage "0"

set back2uo_airplanes_active "1"
set back2uo_airplanes_max_count "0"
set back2uo_airplanes_crash "1"
set back2uo_flaksfx_active "1"

set back2uo_ambtracer_active "1"
set back2uo_ambtracer_max_count "0"
```
