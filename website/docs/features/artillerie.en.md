# Binoculars & artillery

## What it does

### Binocular lock

The binoculars can only be used from rank `back2uo_binocular_onrang`, below it the binocular
key is locked. Once unlocked, they stay available until the end of the map, even after a
demotion. If a player gets an artillery strike earlier (e.g. via admin command), the
binoculars are unlocked immediately.

!!! info "Requires zk_libcod and the ranking system"
    The lock uses the zk_libcod extension `setBinocularsBlocked`. Without zk_libcod or without
    the [ranking system](ranking.md) the binoculars are always available.

### Artillery strike

From rank `back2uo_artillery_onrang` the player gets an artillery strike:

1. Take the **binoculars** and look at the target.
2. When a **distance** is shown (see [HUD](hud.md)), press the **use** key.
3. The radio operator confirms, shortly afterwards the shells hit.

- The artillery always comes **from the opposite direction**: if the player aims north, the
  shells come from the south.
- If the target is closer than `back2uo_artillery_danger` units, the mod warns about shelling
  your own position.
- Teammates take damage according to `scr_friendlyfire`, as with normal weapons
  (`0` = no damage).
- Players with [spawn protection](schutz.md#spawn-protection) take no damage.
- Anyone who switches to spectators loses an unused strike.

## Settings

<!-- cvars sub="Ranking Level Order" -->

<!-- cvars sub="Artillery Order" -->

## Example

Binoculars from rank 3, artillery from rank 5 with 6 impacts:

```cfg
set back2uo_binocular_allow "1"
set back2uo_binocular_onrang "3"
set back2uo_artillery_onrang "5"

set back2uo_artillery_active "1"
set back2uo_artillery_max_count "6"
set back2uo_artillery_order "1"
set back2uo_artillery_alert "1"
set back2uo_artillery_danger "400"
```

For testing, get a strike via [admin command](../erste-schritte/admin-befehle.md):

```text
/openscriptmenu -1 b2u_artillery:<password>
```
