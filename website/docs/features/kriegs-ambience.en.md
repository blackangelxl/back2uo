# War ambience

## What it does

War effects make the map feel alive. `back2uo_warfx_random` sets in percent how often effects
occur at all.

### Mortars

Mortar shells hit random spots on the map, with an optional warning whistle, an earthquake
effect (screen shakes) and **real damage** within the set radius.

### Airplanes

Squadrons of airplanes fly over the map. Optionally **flak** shoots at them, and planes that
are hit can **crash**.

!!! info "Only on large maps"
    On small maps (under 6500 units in length and width) no airplanes fly.
    Flight paths and map boundaries come from the trace cache (`back2uo/tracecache/`), so the
    server does not have to calculate them again at every map start.

### Anti-aircraft fire in the sky

Tracer flak fire in the distance, without airplanes, as a backdrop.

!!! tip "Count 0 = random"
    For all `*_max_count` cvars, `0` means that the count is chosen randomly every time.

Admins can trigger mortars, airplanes and anti-aircraft fire via [admin command](../erste-schritte/admin-befehle.md).

## Settings

<!-- cvars section="War Ambience System" -->

## Example

Atmosphere without damage: mortars only as a backdrop, airplanes can be shot down:

```cfg
set back2uo_warfx_active "1"
set back2uo_warfx_random "40"

set back2uo_mortar_active "1"
set back2uo_mortar_max_count "0"
set back2uo_mortar_alert "1"
set back2uo_mortar_quake "1"
set back2uo_mortar_damage "0"

set back2uo_airplanes_active "1"
set back2uo_airplanes_max_count "0"
set back2uo_airplanes_crash "1"
set back2uo_flaksfx_active "1"

set back2uo_ambtracer_active "1"
set back2uo_ambtracer_max_count "0"
```
