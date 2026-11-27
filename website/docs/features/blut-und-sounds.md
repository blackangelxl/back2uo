# Blut & Spieler-Sounds

## Was macht es

### Blut

- **Blut** an sich (CoD2-Cvar `cg_blood`).
- **Blutspritzer auf dem Bildschirm**, wenn man getroffen wird.
- **Blutspritzer** an Wänden und am Boden bei Treffern.
- **Blutlachen** unter toten Spielern.

### Spieler-Sounds

Schmerzlaute bei Treffern, Todesschreie, Sprüche nach Kills (Taunts) und Granatenwarnungen
(„Granate!“). Die Sounds gibt es auf Deutsch und Englisch, passend zur Spielversion des Spielers.

Die Werte sind **keine Prozente**, sondern eine Gewichtung von 0 bis 100: höher heißt häufiger.
Treffer an Kopf und Oberkörper lösen Sounds öfter aus. Beispiele aus der cfg:
Taunt `40` ≈ 34 %, Granatenwarnung `25` ≈ 14 %.

## Einstellungen

<!-- cvars section="Blood System" -->

<!-- cvars section="Player Sounds" -->

## Beispiel

Die empfohlenen Werte, nicht zu viel Geschrei:

```cfg
set back2uo_blood_active "1"
set back2uo_bloodscreen_active "1"
set back2uo_bloodsplatter "1"
set back2uo_blood_pools "1"

set back2uo_painsound_active "30"
set back2uo_deathsound_active "60"
set back2uo_tauntsounds_active "40"
set back2uo_nadesounds_active "25"
```
