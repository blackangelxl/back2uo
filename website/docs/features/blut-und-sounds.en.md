# Blood & player sounds

## What it does

### Blood

- **Blood** itself (CoD2 cvar `cg_blood`).
- **Blood splatter on the screen** when you are hit.
- **Blood splashes** on walls and the ground on hits.
- **Blood pools** under dead players.

### Player sounds

Pain sounds on hits, death screams, taunts after kills and grenade warnings
(“Grenade!”). The sounds exist in German and English, matching the player's game version.

The values are **not percentages** but a weighting from 0 to 100: higher means more often.
Hits to the head and upper body trigger sounds more often. Examples from the cfg:
taunt `40` ≈ 34 %, grenade warning `25` ≈ 14 %.

## Settings

<!-- cvars section="Blood System" -->

<!-- cvars section="Player Sounds" -->

## Example

The recommended values, not too much shouting:

```cfg
set back2uo_blood_active "1"
set back2uo_bloodscreen_active "1"
set back2uo_bloodsplatter "1"
set back2uo_blood_pools "1"

set back2uo_painsound_active "30"
set back2uo_deathsound_active "60"
set back2uo_tauntsounds_active "40"
set back2uo_nadesounds_active "25"
```
