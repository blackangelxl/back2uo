# Weather

## What it does

During a map, the weather comes and goes in a **cycle of four phases**:

**Clear** → **Build-up** (weather builds up) → **Full** → **Fade-out** → **Clear** → …

- After every clear phase (and at map start) `back2uo_weatherfx_random` decides in percent
  whether weather comes up. Otherwise another clear phase follows.
- The length of each phase varies randomly between 50 and 150 % of the set average values.
- The **type of weather depends on the map**: winter maps get snow (with visible breath),
  all others rain. Rain can be a **thunderstorm** with lightning and thunder and optionally
  brings **fog**, whose density follows the weather intensity.
- **Rain and snow are equally dense for every player**, no matter how many players are on the server.
  Depending on `back2uo_weatherfx_str` and the phase there is drizzle, rain or a downpour, and from about
  strength 40 dense, slanted snow.
- **Rain and wind can be heard** and get louder and quieter with the weather. Rain is muffled under a roof.
- The state is kept across rounds (S&D): if it rains in round 3, it keeps raining in round 4.
- A HUD icon shows which weather is currently active (see [HUD displays](hud.md)).

Admins can also trigger rain, snow and thunder directly, see [Admin commands](../erste-schritte/admin-befehle.md).

!!! warning "Performance"
    High values for `back2uo_weatherfx_str` can cause stutters for the server and for players
    with weak computers.
    `back2uo_weatherfx_max` limits the amount of rain per player.

## Settings

<!-- cvars section="Weather Ambience System" -->

## Example

Occasional weather (every fourth clear phase), medium intensity, about 5 minutes of rain:

```cfg
set back2uo_weatherfx_active "1"
set back2uo_weatherfx_random "25"
set back2uo_weatherfx_str "40"
set back2uo_weather_clear "300"
set back2uo_weather_duration "300"
set back2uo_weather_change "90"

set back2uo_rainfx_active "1"
set back2uo_rainfog_active "1"
set back2uo_thunderfx_active "1"
set back2uo_snowfx_active "1"
set back2uo_coldbreath_active "1"
```
