# Punktesystem

## Was macht es

Zusätzlich zu den normalen Kill-Punkten vergibt Back2Uo **Plus- und Minuspunkte für Aktionen**.
Die Punkte zählen für das [Ranking-System](ranking.md), Teamplay lohnt sich also auch für den Rang.

| Aktion | Spielmodus | Cvar |
|--------|-----------|------|
| Selbstmord | alle | `back2uo_mpoints_suicide` (Minuspunkte) |
| Teamkill | Teammodi | `back2uo_mpoints_teamkill` (Minuspunkte) |
| Bombe legen | S&D | `back2uo_points_plant` |
| Bombe entschärfen | S&D | `back2uo_points_defuse` |
| Runde überleben | S&D | `back2uo_points_alive` |
| Flagge erobern | CTF | `back2uo_points_captureflag` |
| Flagge verteidigen | CTF | `back2uo_points_defendsflag` |

## Einstellungen

<!-- cvars section="Points System" -->

## Beispiel

Teamplay in S&D stärker belohnen, Teamkills hart bestrafen:

```cfg
set back2uo_points_system_active "1"
set back2uo_mpoints_suicide "1"
set back2uo_mpoints_teamkill "5"
set back2uo_points_plant "8"
set back2uo_points_defuse "8"
set back2uo_points_alive "3"
```
