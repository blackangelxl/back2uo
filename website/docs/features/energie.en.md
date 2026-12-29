# Health & medipacks

## What it does

### Health bar

A health bar in the HUD shows your own health.

### Health behaviour

- **Realistic** (`back2uo_health_is "1"`): Lost health stays lost. Healing is only possible with medipacks.
- **Regeneration** (`"0"`): Like in the original CoD2, health regenerates over time.

### Fall damage

From a fall height of `back2uo_falldamage_min` units there is damage, from
`back2uo_falldamage_max` the fall is deadly. Back2Uo is stricter here than CoD2 (156/380 instead
of 256/480).

### Medipacks

Killed players drop a **medipack**. There are three sizes (small, medium, large), depending on
what killed the player: other players, artillery or a fall.
Medipacks disappear after `back2uo_medipacks_hide` seconds and are picked up automatically or
with the “use” key.

### Helmet popping

On a head hit (except melee) the **helmet flies off** (`back2uo_helmpopping`). With `back2uo_helmluck` the helmet
can save your life: if the first head hit of a life is lethal, the player survives with 1 health at
the chance set in `back2uo_helmluck_chance`. After that the helmet is used up.

## Settings

<!-- cvars section="Player Energy System" -->

## Example

Realistic, with medipacks you have to pick up deliberately:

```cfg
set back2uo_healthbar "1"
set back2uo_health_is "1"

set back2uo_falldamage_active "1"
set back2uo_falldamage_min "156"
set back2uo_falldamage_max "380"

set back2uo_drophealth "1"
set back2uo_medipacks_health1 "25"
set back2uo_medipacks_health2 "50"
set back2uo_medipacks_health3 "75"
set back2uo_medipacks_hide "35"
set back2uo_medipacks_pickup "1"

set back2uo_helmpopping "1"
set back2uo_helmluck "1"
set back2uo_helmluck_chance "85"
```
