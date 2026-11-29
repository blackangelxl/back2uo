# CoD2 elements

## What it does

Here, elements of the original game can be turned on and off or adjusted. The *CoD2 1.3* value
in the tables shows how the unmodified game behaves.

- **Crosshair**: normal crosshair, MG crosshair, names above the crosshair,
  mini crosshair, red crosshair over enemies.
- **Head icons**: skull at the place of death, friend/rank icons above teammates,
  speech bubble during voice chat.
- **Elements**: grenade warning icon, bomb and CTF markers, climbing hint, hit sound.
- **HUD elements**: fade time and size of the compass, fade time for stance, grenades and
  ammo, compass needle, shots on the compass.
- **Map ambience**: fire, smoke, fog and dust effects of the maps.
- **Kill trigger**: Since CoD2 1.2, some areas (roofs, trees, fire) kill instantly. Back2Uo
  can take off health instead.
- **Game modes**: respawn time in Headquarters and Capture the Flag.

## Settings

<!-- cvars section="COD 2 Elements" -->

## Example

Hardcore feel: no crosshair, no names, no shots on the compass:

```cfg
set back2uo_crosshair "0"
set back2uo_turretcrosshair "0"
set back2uo_crosshairnames "0"
set back2uo_compassfiring "0"
set back2uo_deathicon "0"
```
