# Back2Uo - Call of Duty 2 Mod

Back2Uo brings core elements of *Call of Duty: United Offensive* to *Call of Duty 2* multiplayer:
the UO-style HUD, sprinting, ranks with artillery support, weather and war ambience, and more.

This repository holds the full source of **Back2Uo v2.1**: GSC server scripts, menus, localized
strings, effects, and graphics. The `.iwd` archives the game needs are built from these folders.

## Features

| Area | What it does |
|------|--------------|
| Sprint system | UO-style sprinting with stamina, breathing sound, and HUD stance indicator |
| Ranking system | 5 ranks from points, rank rewards, artillery strikes via binoculars at max rank |
| Weapon system | Weapon class restrictions, per-team weapon limits, grenade/smoke counts, cookable grenades, weapon damage scaling, weapon pickup |
| Player energy | Health bar, fall damage, medipacks, helmet popping, optional health regeneration |
| Weather ambience | Rain, snow, thunder and lightning per map |
| War ambience | Mortars, airplanes, anti-aircraft fire |
| Blood system | Blood splatter and blood pools |
| Anti-play | AFK detection, camper marking on the compass, spawn protection |
| Test bots | Bots walk the stock maps along waypoints, climb, jump and fight like players; skill 1-3 (`back2uo_testbots_skill`) |
| HUD | UO-style HUD, binocular distance, hit distance and hit location, DM/TDM score panels |
| Messages | Clan/welcome messages, server banner, join/leave messages, next-map message |
| Menus | Server info menu, favourites entry, vote system, auto team selection |

Supported gametypes: `dm`, `tdm`, `sd`, `ctf`, `hq`.

## Repository layout

```
back2uo/                          fs_game folder contents
  back2uomod.cfg                  all mod settings (cvars), documented inline
  cod2server.cfg                  example server config
  maprotation.cfg                 example map rotation
  z_svr_back2uo_2.1/              -> z_svr_back2uo_2.1.iwd      server scripts (GSC)
    back2uo/_back2uo_*.gsc        the mod itself (entry: _back2uo_main.gsc)
    back2uo/bots/                 bot AI (_back2uo_botai.gsc), waypoint loader and path finding (A*)
    back2uo/bots/waypoints/       generated waypoint scripts per map (tools/wp2gsc.py)
    back2uo/tracecache/           generated trace cache per map (tools/tcgen.py)
    maps/mp/gametypes/*.gsc       stock gametypes with Back2Uo hooks ("Back2Uo:" comments)
    maps/mp/mp_*_fx.gsc           stock map FX scripts, adapted
  z_svr_back2uo_2.1_libcod/       -> z_svr_back2uo_2.1_libcod.iwd  zk_libcod function wrappers
                                     (replace the stock fallback stub, see Install)
  z_svr_back2uo_2.1_libcod_ext/   -> z_svr_back2uo_2.1_libcod_ext.iwd  calls of the cod2-server
                                     extra module (graph*, getPlayersByViewOriginInRange)
  z_svr_back2uo_2.1_libcod_ext_b2u/ -> z_svr_back2uo_2.1_libcod_ext_b2u.iwd  calls of the Back2Uo
                                     extra modules of server/Dockerfile (see Install)
  z_back2uo_2.1_client/           -> z_back2uo_2.1_client.iwd   menus, images, FX, weapons, sounds
  localized_english_iw15/         -> localized_english_iw15.iwd English strings and voice sounds
  localized_german_iw15/          -> localized_german_iw15.iwd  German strings and voice sounds
docs/en/, docs/de/                v2.1 ReadMe (setup and settings) and Index (changelog), English and German
tests/                            GSC tests on a docker CoD2 server (see tests/README.md)
  gsc/                            -> z_svr_back2uo_2.1_test.iwd test runner and suites
  run_tests.py                    builds, starts the server, reads the results
tools/
  build.py                        packs the folders into .iwd archives (--test: test build)
  gscfmt.py                       formats GSC files (tabs, CRLF)
  gsclex.py                       checks that an edit changed only comments/whitespace
  wp2gsc.py                       converts MeatBot waypoints (.wp) into GSC waypoint scripts
  tcgen.py                        traces the maps on the docker server and writes the trace cache
  waypoints_mbot/                 MeatBot waypoint sources for the stock maps
```

## Build

Requires Python 3.

```sh
python tools/build.py
python tools/build.py --no-minify
```

Output: `dist/back2uo/` with the five `.iwd` archives and the config files.

The bot waypoint scripts in `back2uo/z_svr_back2uo_2.1/back2uo/bots/waypoints/` are generated.
After changing the sources in `tools/waypoints_mbot/` (one `<mapname>_tdm.wp` per map), run
`python tools/wp2gsc.py`. The layout is described at the top of [tools/wp2gsc.py](tools/wp2gsc.py).

The trace cache scripts in `back2uo/z_svr_back2uo_2.1/back2uo/tracecache/` are generated too:
the map bounds and the airplane fly-over paths, traced once on the Docker test server instead
of for 9-25 seconds after every map and round start. After changing a map, its entities or the
airplane formations, run `python tools/tcgen.py [<mapname> ...]` (all maps without names).
Maps without a cache file still work; they trace at run time and keep the bounds in cvars.
Details at the top of [tools/tcgen.py](tools/tcgen.py) and
`back2uo/z_svr_back2uo_2.1/back2uo/tools/_back2uo_tracecache.gsc`.

## Tests

GSC tests run on a real CoD2 server in Docker. Requires Docker and the CoD2 `main/*.iwd` files.

```sh
export COD2_MAIN="/path/to/Call of Duty 2/main"
python tests/run_tests.py --gametype tdm --gametype sd
```

Details and how to write tests: [tests/README.md](tests/README.md).

## Install (server)

1. Copy `dist/back2uo/` into the Call of Duty 2 install directory, so you have `<CoD2>/back2uo/`.
2. Start the server with:

   ```
   +set fs_game back2uo +exec cod2server.cfg
   ```

3. Load your settings from `cod2server.cfg` with `exec back2uomod.cfg`.
   Without that line, the mod runs with its default settings.

Required settings in your server config:

```
set com_hunkMegs "512"
set g_logsync "1"
set logfile "1"
set g_log "games_mp.log"
```

Server without [zk_libcod](https://github.com/ibuddieat/zk_libcod): delete `z_svr_back2uo_2.1_libcod.iwd`
and `z_svr_back2uo_2.1_libcod_ext*.iwd`, otherwise the scripts do not compile. The mod then uses its fallbacks
(`_back2uo_libcod_fallback.gsc`): the sprint swaps to the `_sprint` weapon instead of raising
the player's speed, and test bots stand still.

The libcod .iwds depend on the server build; an .iwd whose functions the server lacks stops
the scripts from compiling, so delete it:

| Server | `_libcod.iwd` | `_libcod_ext.iwd` | `_libcod_ext_b2u.iwd` | Compose file |
|---|---|---|---|---|
| CoD2 1.3 without zk_libcod (`bgauduch/cod2server:1_3_nodelay`) | delete | delete | delete | `server/docker-compose.raw.yml` |
| plain zk_libcod (`bgauduch/cod2server:*-ibuddieat`) | keep | delete | delete | `server/docker-compose.zk_libcod.yml` |
| [cod2-server](https://github.com/rutkowski-tomasz/cod2-server) (`ghcr.io/rutkowski-tomasz/cod2-server-1.3`) | keep | keep | delete | `server/docker-compose.zk_libcod_extra.yml` |
| [`server/Dockerfile`](server/Dockerfile) (zk_libcod v16 + Back2Uo modules + cod2-server level functions) | keep | keep | keep | `server/docker-compose.yml` |

- `_libcod_ext.iwd`: the `graph*` path finding (bot paths and nearest waypoint in C++, in
  zk_libcod v16 and in the cod2-server extra module) and `getPlayersByViewOriginInRange` (bot enemy
  search) of the
  [cod2-server extra module](https://github.com/rutkowski-tomasz/cod2-server/tree/master/server/extra)
  (`server/Dockerfile` builds its `nl_level.cpp` in).
  Without it, bot paths and enemy search run in GSC.
- `_libcod_ext_b2u.iwd`: `setBinocularsBlocked` and `setTurretFireBlocked` (`server/extra/`).
  Without it, there is no binocular lock and no fire block of the overheated MG.

`server/docker-compose.yml` runs a public server: the published image, `dedicated 2` (listed by
the master server), no cheats. The local settings (image built from `server/Dockerfile`, LAN server,
`sv_cheats 1`) are in `server/docker-compose.override.yml`. `docker compose up` loads it
automatically and `tools/test.py` names it, so leave it out on the public host or start there with
`docker compose --env-file ../.env -f docker-compose.yml up -d`. The mod folder comes from
`back2uo_dir` in the `.env` (default `../dist/back2uo`; on the public host the `back2uo/` folder
of the release zip).

Keep both `localized_*_iw15.iwd` files on the server, so English and German clients get text and sounds in their language.
Clients download the mod through auto-download (`sv_allowDownload`). Optionally, players without auto-download are kicked (`back2uo_autodownload`).

### Build hash

`tools/build.py` writes an MD5 hash over all client files into the team menus and the server scripts.
Clients with another hash cannot join a team (`back2uo_buildcheck`: 0 = off, 1 = stay spectator, 2 = kick as well).
Keep `sv_pure "1"`: with `0`, an old `.iwd` in the player's mod folder can hide the downloaded one.
`back2uo.md5` next to the archives lists the build hash and the MD5 of every `.iwd` (`md5sum -c back2uo.md5`).

## Configuration

All options are in [`back2uo/back2uomod.cfg`](back2uo/back2uomod.cfg). Each cvar has an inline comment with values and default.
`set back2uo_status_active "0"` disables the whole mod.

## Development notes

- GSC files use tabs and CRLF line endings. Comments are English, ASCII only.
- Stock Infinity Ward scripts were changed only at the hook points. Search for `Back2Uo:` to find every hook.
- After editing scripts, run `python tools/gscfmt.py <file>` to normalise formatting.
- `tools/gsclex.py file <old> <new>` verifies that a change touched only comments and whitespace.

## Known issues

- **Red compass dots for enemy fire are hidden** on purpose by `materials/compassping_enemyfiring` in the client archive. Remove that file to bring them back.
- **Custom maps** with their own scripts or many models can conflict with the mod or hit `G_ModelIndex: overflow`.
- **Weapon damage scaling** does not always apply to mounted turrets (engine limitation).

## Links

- https://github.com/callofduty2x/CoD2x CoD2x is a modification of Call of Duty 2. It is build on top of 1.3 version. It focuses on fixing bugs and adding new features to the game.
- https://znation.nl/cod2script/ Documentation about all Call of Duty 2 functions and also about libcod functions.
- https://github.com/voron00/libcod The Call of Duty extension libcod is adding new server-side functions
- https://github.com/ibuddieat/zk_libcod An advanced version of libcod, extending Call of Duty® 2 servers
- https://www.ibuddie.at/libcod/index.html Improved script documentation
- https://github.com/bgauduch/call-of-duty-2-docker-server Call of Duty 2 server meets docker
- https://nawaftahir.github.io/cod2-xmodel-gallery/ Call of Duty 2  Stock Asset Library
- https://nawaftahir.github.io/cod2-iwi-gallery/ Call of Duty 2 · Stock Texture Library
- https://github.com/nawaftahir/vscode-cod-gsc Extension for VS Code for GSC scripts used in Call of Duty games (CoD GSC)
- https://github.com/7894752/cod2map New 64-bit Map compiler version
- https://github.com/rutkowski-tomasz/cod2-server Call of Duty 2 server: libcod additions on top of zk_libcod, Docker image and Terraform infrastructure.
- https://github.com/rutkowski-tomasz/cod2-server/tree/master/server/extra zk_libcod extension
- https://github.com/rutkowski-tomasz/cod2-server/tree/master/tools cod 2 model, fx, map & menu viewer and more

## Credits

- **Creator:** [GCF]Wulf
- **Assistants:** [LE|Style]Lejack, -]GCF[-Tool
- **Translation:** Tabbycat (Paul Gallagher)
- Thanks to the -]GCF[- team, the GFM Mod team, the CODW clan for the test server, and all Back2Uo players.
- In memory of RaZor.
- Bot waypoints: MeatBot, via [Bot Warfare for CoD2](https://github.com/ineedbots/cod2m_bot_warfare) by INeedGames/INeedBot(s).

## License

The original Back2Uo code and assets are released under the [MIT License](LICENSE).
Files derived from Infinity Ward / Activision content stay the property of their owners and are **not** covered by MIT. See [LICENSE](LICENSE) for the list.
You need a legal copy of Call of Duty 2 to use this mod.
