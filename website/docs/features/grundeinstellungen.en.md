# Basic settings

## What it does

The basic settings control the mod as a whole and a few server features that have nothing to do
with the gameplay.

### Mod on/off

`back2uo_status_active` turns the complete mod with all features on or off.

<!-- cvars sub="Back2Uo Mod Setup" -->

### Debug

- `back2uo_development` enables development and test features.
- `back2uo_logprint` writes mod events as `B2U;...` lines to the server log
  (`games_mp.log`), with `2` also a function trace.

!!! warning "Turn off on public servers"
    Both cost performance and fill the log. Set `0` for live operation.

<!-- cvars sub="Debug" -->

### Auto download

Players who have not enabled auto download in CoD2 get a warning and are kicked from the
server. That way every player has the mod files and sees the same.

<!-- cvars sub="Back2Uo Auto Download Info" -->

### Build check

Every build has an MD5 hash over all client files. If the player's hash does not match the
server, the player cannot join a team and is told to delete the old `.iwd` files and reconnect.
This goes with `sv_pure "1"` in the server config, otherwise an old `.iwd` can hide the newly
downloaded one.

<!-- cvars sub="Back2Uo Build Check" -->

### Client settings

Resets some client cvars to the CoD2 defaults on connect, so all players have the same
conditions:

```text
cg_errordecay "100"            cg_hudDamageIconWidth "128"
cg_fov "80"                    cg_hudObjectiveMaxRange "2048"
cg_hudDamageIconHeight "64"    cg_hudObjectiveMinAlpha "1"
cg_hudDamageIconInScope "0"    cg_hudObjectiveMinHeight "-70"
cg_hudDamageIconOffset "128"   cg_thirdperson "0"
cg_hudDamageIconTime "2000"    fx_sort "1"
```

<!-- cvars sub="Back2Uo Client Settings" -->

### Random map rotation

Plays the maps from `sv_mapRotation` in random order instead of one after another.

<!-- cvars sub="Random Map Rotation" -->

## Example

Public server, without debug, with mandatory auto download and a fixed map rotation:

```cfg
set back2uo_status_active "1"
set back2uo_development "0"
set back2uo_logprint "0"
set back2uo_autodownload "1"
set back2uo_client_settings "1"
set back2uo_randommaprotation "0"
```
