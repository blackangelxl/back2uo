# MG-Überhitzung

## Was macht es

Fest montierte MGs (MG42, .30 cal) **überhitzen bei langen Feuerstößen**:

- Ein MG feuert höchstens `back2uo_turret_firetime` Sekunden am Stück (MG42 bei 12 s ≈ 240 Schuss).
- Ab 60 % Hitze **raucht** das MG, ab `back2uo_turret_stutter` % **stottert** es, bei 100 % hört
  es auf zu feuern.
- Es kühlt ab, sobald nicht geschossen wird. Ein voll überhitztes MG braucht genau
  `back2uo_turret_cooldown` Sekunden, bis es wieder voll einsatzbereit ist.
- Die Hitze gehört zur **MG-Stellung, nicht zum Spieler**: Wer ein heißes MG übernimmt, hat ein heißes MG.
  Alle Varianten an derselben Stelle (stehend, hockend, liegend) teilen sich eine Hitze.
- Es gibt **keine HUD-Anzeige**: Der Rauch ist die Warnung.

!!! info "Benötigt zk_libcod"
    Die Funktion nutzt `getTurretOwner` und den Feuerblock aus `server/extra/back2uo_turret.cpp`.
    Ohne zk_libcod bleibt sie aus. Sind MGs ganz verboten (`back2uo_turret_allow "0"`), ist sie ebenfalls aus.

## Einstellungen

<!-- cvars section="Turret Overheat" -->

## Beispiel

Kürzere Feuerstöße erzwingen, schneller abkühlen:

```cfg
set back2uo_turret_overheat "1"
set back2uo_turret_firetime "8"
set back2uo_turret_cooldown "15"
```
