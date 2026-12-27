# Installation

## Files

Create the folder `back2uo` in the Call of Duty 2 main directory and copy the content of
`dist/back2uo/` into it (built with `python tools/build.py`).

| File | Content |
|------|---------|
| `z_back2uo_2.1_client.iwd` | Menus, images, effects, weapons, sounds (client) |
| `z_svr_back2uo_2.1.iwd` | Server scripts (GSC) |
| `z_svr_back2uo_2.1_libcod.iwd` | zk_libcod functions, only for servers with zk_libcod |
| `z_svr_back2uo_2.1_libcod_ext.iwd` | cod2-server extra module (bot path finding, enemy search), only for cod2-server |
| `z_svr_back2uo_2.1_libcod_ext_b2u.iwd` | Back2Uo extra modules (binocular lock, MG fire block), only for servers built from `server/Dockerfile` |
| `localized_english_iw15.iwd` | English texts and voice output |
| `localized_german_iw15.iwd` | German texts and voice output |
| `mp_dawnville_cl.iwd` | Map Dawnville Classic |
| `back2uomod.cfg` | All mod settings |
| `back2uomod.default.cfg` | All settings at the recommended values, as a template for resetting (not in the release ZIP) |
| `back2uomod.off.cfg` | Most mod features off, for comparison with the normal game |
| `back2uomod.debug.cfg` | Like `back2uomod.cfg`, but with a detailed log (`back2uo_logprint "2"`) for troubleshooting |
| `cod2server.cfg` | Example server config |
| `maprotation.cfg` | Example map rotation |
| `zk_libcod.cfg` | Settings for zk_libcod |

!!! tip "Keep both language files"
    Keep `localized_english_iw15.iwd` **and** `localized_german_iw15.iwd` on the server.
    That way every player gets texts and sounds in the language of their game version.

!!! tip "Build your own config"
    With the [config builder](../config-builder.md) you can put together all settings in the
    browser and download a finished `back2uomod.cfg`.

## Starting the server

```text
+set fs_game back2uo +exec cod2server.cfg
```

The included `cod2server.cfg` already loads `zk_libcod.cfg`, `back2uomod.cfg` and `maprotation.cfg`.
If you use your own server config, you need at least these lines:

```cfg
set com_hunkMegs "512"
set g_logsync "2"
set logfile "1"
set g_log "games_mp.log"

exec zk_libcod.cfg   // only with zk_libcod
exec back2uomod.cfg
exec maprotation.cfg
```

!!! warning "Without `exec back2uomod.cfg` the defaults apply"
    If the Back2Uo config is not loaded, the mod starts with its built-in default values.

Clients load the mod via auto download (`sv_allowDownload "1"`). Players without auto download
can optionally be kicked, see [Basic settings](../features/grundeinstellungen.md#auto-download).

## With or without zk_libcod

Some features need [zk_libcod](https://github.com/ibuddieat/zk_libcod) on the server.

=== "With zk_libcod"

    - Keep `z_svr_back2uo_2.1_libcod.iwd` and put `exec zk_libcod.cfg` in the server config.
    - Keep `z_svr_back2uo_2.1_libcod_ext.iwd` only if the server has the extra module of
      [cod2-server](https://github.com/rutkowski-tomasz/cod2-server) (`graph*` pathfinding,
      `getPlayersByViewOriginInRange`), e.g. `ghcr.io/rutkowski-tomasz/cod2-server-1.3` or the server
      built from `server/Dockerfile` (zk_libcod v16 with `nl_level.cpp` of cod2-server).
    - Keep `z_svr_back2uo_2.1_libcod_ext_b2u.iwd` only if the Back2Uo modules that
      [`server/Dockerfile`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/server/Dockerfile)
      adds are compiled in as well (`setBinocularsBlocked`, MG fire block).
    - **Delete** an ext iwd whose functions the server lacks, otherwise the scripts do not compile.
      Without `_ext`, bot paths and enemy search run in script; without `_ext_b2u`, binocular lock and MG fire block are missing.

=== "Without zk_libcod"

    - **Delete** `z_svr_back2uo_2.1_libcod.iwd` and both `z_svr_back2uo_2.1_libcod_ext*.iwd`, otherwise the scripts do not compile.
    - The mod then uses fallback functions (`_back2uo_libcod_fallback.gsc`).

| Feature | With zk_libcod | Without zk_libcod |
|---------|----------------|-------------------|
| [Sprint](../features/sprint.md) | Player gets faster, sprint on “hold breath” possible | Switch to a sprint weapon, sprint with “use” |
| [Test bots](../features/test-bots.md) | Walk, climb, fight | Stand still |
| [Binocular lock](../features/artillerie.md) | Binoculars only from rank X | Binoculars always available |
| [MG overheating](../features/mg-ueberhitzung.md) | Active | Off |
| [Bullet drop](../features/bullet-drop.md) | Active | Not available |

## For developers

Building, testing and the repository structure are described in the
[README in the repository](https://github.com/blackangelxl/back2uo/tree/feature/test-driven#readme).
