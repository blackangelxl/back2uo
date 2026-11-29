# Detection & protection

## What it does

### AFK detection

Anyone who does nothing for longer than the set time (away from keyboard) is moved to
spectator mode and no longer blocks a slot in the team.

### Camper protection

If a player stays within a small radius for longer than `back2uo_antiplay_cmp_lmd` seconds,
they are **marked on the compass** for everyone. The marking lasts `back2uo_antiplay_cmp_go`
seconds. Once they move further than `back2uo_antiplay_cmp_rad` units, they are free again.

!!! tip "Recommended for DM and TDM only"
    In S&D, CTF and HQ defending a point is part of the game.

### Spawn protection

Freshly spawned players take **no damage** for a few seconds, neither from players nor from
artillery. Optionally the protection ends as soon as the player moves or shoots.
On request the attacker gets a message that the target is protected.

## Settings

<!-- cvars sub="AFK Detection" -->

<!-- cvars sub="Camper Protection" -->

<!-- cvars sub="Spawn Protection" -->

## Example

TDM server with camper marking after one minute and 5 seconds of spawn protection:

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

In S&D only mark after two minutes (see [values per game mode](../erste-schritte/konfiguration.md#values-per-game-mode-or-map)):

```cfg
set back2uo_antiplay_cmp_lmd "60"
set back2uo_antiplay_cmp_lmd_sd "120"
```
