# Points system

## What it does

In addition to the normal kill points, Back2Uo awards **plus and minus points for actions**.
The points count for the [ranking system](ranking.md), so teamplay also pays off for your rank.

| Action | Game mode | Cvar |
|--------|-----------|------|
| Suicide | all | `back2uo_mpoints_suicide` (minus points) |
| Teamkill | team modes | `back2uo_mpoints_teamkill` (minus points) |
| Plant bomb | S&D | `back2uo_points_plant` |
| Defuse bomb | S&D | `back2uo_points_defuse` |
| Survive round | S&D | `back2uo_points_alive` |
| Capture flag | CTF | `back2uo_points_captureflag` |
| Defend flag | CTF | `back2uo_points_defendsflag` |

## Settings

<!-- cvars section="Points System" -->

## Example

Reward teamplay in S&D more, punish teamkills hard:

```cfg
set back2uo_points_system_active "1"
set back2uo_mpoints_suicide "1"
set back2uo_mpoints_teamkill "5"
set back2uo_points_plant "8"
set back2uo_points_defuse "8"
set back2uo_points_alive "3"
```
