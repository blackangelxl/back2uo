# Weapon system

## What it does

`back2uo_weaponsetup_active` turns on all weapon adjustments on this page.

### Weapon type

Defines which weapons can be selected in the weapon menu. The menu adapts automatically.

| `back2uo_weapons_allow` | Allowed |
|---|---|
| `0` | all weapons |
| `1` | only MG weapons |
| `2` | only rifles |
| `3` | only sniper rifles |
| `4` | only pistols (optionally with unlimited ammo) |

### Allowing weapons

Pistols, MGs on the map, shotguns and binoculars can be forbidden one by one.
In addition there are **two new weapons**, which then also appear in the weapon menu:
**G43 sniper** and **Panzerschreck**.

### Weapon limits

Limits certain weapons **per team**, e.g. 1 sniper and 1 shotgun per team.

### Grenades

- Maximum number of frag and smoke grenades per player. Picked-up enemy grenades count too.
- Without the [ranking system](ranking.md) players get `back2uo_frag_use` or `back2uo_smoke_use`
  grenades on spawn, with the ranking system the rank decides the number.
- **Special grenades**: frag grenades that can be **“cooked”** (pull the pin, hold, then throw)
  and/or with 85 % throwing range, smoke grenades with 85 % throwing range.

## Settings

<!-- cvars section="Weapon System" -->

## Example

=== "Classic with limits"

    ```cfg
    set back2uo_weaponsetup_active "1"
    set back2uo_weapons_allow "0"
    set back2uo_weapons_lmd_active "1"
    set back2uo_kar98sniper_lmd "1"
    set back2uo_nagantsniper_lmd "1"
    set back2uo_springfield_lmd "1"
    set back2uo_enfieldsniper_lmd "1"
    set back2uo_shotgun_axis_lmd "1"
    set back2uo_shotgun_allies_lmd "1"
    set back2uo_spezial_grenade_active "1"
    ```

=== "Pistol round"

    ```cfg
    set back2uo_weaponsetup_active "1"
    set back2uo_weapons_allow "4"
    set back2uo_pistolonly_unammo "1"
    ```

=== "With Panzerschreck and G43"

    ```cfg
    set back2uo_rocketlancher_on "1"
    set back2uo_g43sniper_on "1"
    ```
