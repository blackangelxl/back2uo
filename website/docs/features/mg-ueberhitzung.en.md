# MG overheating

## What it does

Mounted MGs (MG42, .30 cal) **overheat on long bursts**:

- An MG fires at most `back2uo_turret_firetime` seconds in a row (MG42 at 12 s ≈ 240 rounds).
- From 60 % heat the MG **smokes**, from `back2uo_turret_stutter` % it **stutters**, at 100 % it stops firing.
- It cools down as soon as nobody shoots. A fully overheated MG needs exactly
  `back2uo_turret_cooldown` seconds until it is fully ready again.
- The heat belongs to the **MG position, not to the player**: whoever takes over a hot MG has
  a hot MG. All variants at the same spot (standing, crouching, prone) share one heat value.
- There is **no HUD display**: the smoke is the warning.

!!! info "Requires zk_libcod"
    The feature uses `getTurretOwner` and the fire block from `server/extra/back2uo_turret.cpp`.
    Without zk_libcod it stays off. If MGs are forbidden entirely (`back2uo_turret_allow "0"`),
    it is off as well.

## Settings

<!-- cvars section="Turret Overheat" -->

## Example

Force shorter bursts, cool down faster:

```cfg
set back2uo_turret_overheat "1"
set back2uo_turret_firetime "8"
set back2uo_turret_cooldown "15"
```
