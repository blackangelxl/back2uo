# Changing settings

All settings of the mod are in **`back2uo/back2uomod.cfg`**. Every line sets one cvar and has a
comment with the allowed values and the recommendation:

```cfg
set back2uo_sprint_length "2"           // Sprint Perseverance ( Value = 1 -> 15 Seconds || Recommended = 2 )
```

| Part | Meaning |
|------|---------|
| `back2uo_sprint_length` | name of the cvar |
| `"2"` | current value |
| `Value = 1 -> 15 Seconds` | allowed values |
| `Recommended = 2` | value recommended by the developers |
| `COD 2 1.3 = …` | behaviour of the unmodified CoD2 1.3 (if given) |

## How to read the tables on this site

Every feature page has a **Settings** section with a table. It is generated directly from the
`back2uomod.cfg` when the website is built:

- **Recommended**: the value from `Recommended = …`.
- **Allowed values**: what the cvar accepts.
- **Description**: the comment from the cfg, below it in grey:
    - *CoD2 1.3*: how the original game behaves.
    - *Repo cfg*: only shown when the `back2uomod.cfg` in the repository currently has **a value
      different from the recommendation** (e.g. because test values are set there).

## Changing values

=== "Config builder"

    Set all values in the [config builder](../config-builder.md), download the finished
    `back2uomod.cfg` and replace the one on the server. An existing cfg can be imported there.

=== "Permanently (config)"

    Change the value in `back2uomod.cfg`, save the file, then change the map or restart the server:

    ```cfg
    set back2uo_sprint_length "4"
    ```

=== "Immediately (rcon)"

    Set it via the rcon console. The mod reads most values at the next map or round start, so
    restart the map afterwards:

    ```text
    /rcon set back2uo_sprint_length 4
    /rcon map_restart
    ```

    Rcon changes are lost on a server restart unless they are also in the cfg.

=== "Admin commands in game"

    Some actions (artillery, weather, bots) can be triggered in game with a password,
    see [Admin commands](admin-befehle.md).

## Values per game mode or map

Many cvars (mainly numbers such as times, counts and strengths) can be overridden **per game
mode, per map or per combination**, just like in the Infinity Ward scripts. In the tables these
cvars are marked *:material-map-marker-path: per mode/map*. Plain on/off switches always apply
to the whole server.

To override, append `_<gametype>`, `_<mapname>` or both to the name:

```cfg
set back2uo_sprint_length "2"                     // everywhere
set back2uo_sprint_length_sd "1"                  // only in Search & Destroy
set back2uo_sprint_length_mp_toujane "3"          // only on Toujane
set back2uo_sprint_length_sd_mp_toujane "4"       // only S&D on Toujane
```

The lookup order is as follows, the last match wins: `<name>_<gametype>`, then
`…_<mapname>`, then `…_<gametype>_<mapname>`. Numbers outside the allowed range are clamped to
the minimum or maximum.

## Turning the mod off completely

```cfg
set back2uo_status_active "0"
```

All Back2Uo features stop running and the game modes behave like the original.

## Where the values come from

The mod reads the cvars at map and round start (`_back2uo_cvars.gsc`). If a cvar is missing
from the config, the mod uses its built-in default value. The tables on this website always
reflect the `back2uomod.cfg` of the branch the site was built from.
