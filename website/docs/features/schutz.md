# Erkennung & Schutz

## Was macht es

### AFK-Erkennung

Wer länger als die eingestellte Zeit nichts tut (away from keyboard), wird in den
Zuschauermodus verschoben und blockiert keinen Platz im Team.

### Camper-Schutz

Bleibt ein Spieler länger als `back2uo_antiplay_cmp_lmd` Sekunden in einem kleinen Radius,
wird er für alle **auf dem Kompass markiert**. Die Markierung bleibt `back2uo_antiplay_cmp_go`
Sekunden. Bewegt er sich weiter als `back2uo_antiplay_cmp_rad` Einheiten, ist er wieder frei.

!!! tip "Nur für DM und TDM empfohlen"
    In S&D, CTF und HQ ist Verteidigen eines Punkts Teil des Spiels.

### Spawn-Schutz

Neu gespawnte Spieler nehmen für ein paar Sekunden **keinen Schaden**, weder von Spielern noch
von Artillerie. Optional endet der Schutz, sobald sich der Spieler bewegt oder schießt.
Der Angreifer bekommt auf Wunsch eine Meldung, dass sein Ziel geschützt ist.

## Einstellungen

<!-- cvars sub="AFK Detection" -->

<!-- cvars sub="Camper Protection" -->

<!-- cvars sub="Spawn Protection" -->

## Beispiel

TDM-Server mit Camper-Markierung nach einer Minute und 5 Sekunden Spawn-Schutz:

```cfg
set back2uo_antiplay_afk_active "1"
set back2uo_antiplay_afk_lmd "120"

set back2uo_antiplay_cmp_active "1"
set back2uo_antiplay_cmp_lmd "60"
set back2uo_antiplay_cmp_go "40"
set back2uo_antiplay_cmp_rad "160"

set back2uo_antiplay_sp_active "1"
set back2uo_antiplay_sp_lmd "5"
set back2uo_antiplay_sp_move "1"
```

In S&D erst nach zwei Minuten markieren (siehe [Werte pro Spielmodus](../erste-schritte/konfiguration.md#werte-pro-spielmodus-oder-map)):

```cfg
set back2uo_antiplay_cmp_lmd "60"
set back2uo_antiplay_cmp_lmd_sd "120"
```
