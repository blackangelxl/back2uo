# HUD displays

## What it does

Back2Uo replaces the CoD2 HUD with a HUD in the style of *United Offensive*.

- **Weather & ambience icon**: shows whether rain, snow, mortars etc. are currently active.
- **Player position**: shows the stance (standing, crouching, prone) and the stamina while sprinting.
- **Score display**:
    - *Deathmatch*: own panel with your own score.
    - *Team modes*: team panel with more details, e.g. how many players per team are still alive.
- **Binocular distance**: When looking through binoculars, the distance to the target is shown
  in meters. Important for the [artillery](artillerie.md): firing only works while a value is shown.
- **Hit display**: After a kill, the distance to the victim and the body part hit are shown.
- **Killcam filter**: A semi-transparent grey or sepia filter lies over the killcam, so it clearly
  stands apart from the game. CoD2 scripts cannot really desaturate the image, the filter only
  tones the colors down. The higher `back2uo_killcam_filter_alpha`, the less color, but also the less contrast.

The rank display belongs to the [ranking system](ranking.md), the health bar to
[health & medipacks](energie.md), the standard HUD elements of CoD2 (compass, ammo …) to the
[CoD2 elements](cod2-elemente.md).

## Settings

<!-- cvars section="Hud Display System" -->

## Example

```cfg
set back2uo_hudfx_active "1"
set back2uo_playerposition "1"
set back2uo_killcam_filter "1"
set back2uo_killcam_filter_alpha "0.5"
set back2uo_playerscore "1"
set back2uo_teamscore "1"
set back2uo_hudscore_alpha "0.7"
set back2uo_binocular_distance "1"
set back2uo_hit_distance_active "1"
```
