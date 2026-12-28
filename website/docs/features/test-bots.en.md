# Test bots

## What it does

Test bots fill the server for testing the mod, e.g. on a LAN or a test server.

!!! warning "Enabled in the shipped config"
    `back2uomod.cfg` starts with `back2uo_testbots_active "1"` and 8 bots. Set it to `"0"` on a
    server without bots.

- On all stock maps and on Dawnville Classic the bots follow **waypoints**, climb, jump, use
  ladders and fight like players, including melee.
- They look for visible enemies 4 times per second (field of view 120°, all around up to 300
  units), turn towards the enemy, react with a delay and shoot with an aiming error that gets
  smaller the longer they see the enemy. Snipers zoom in.
- Without enemies they walk to random targets or to where an enemy was last seen.
- If a bot gets stuck, it jumps, sidesteps or plans a new route.
- On maps without waypoints they walk straight ahead and turn at walls.
- Bots get names that fit their team.

!!! info "Requires zk_libcod"
    The bots move via the bot functions of zk_libcod and follow the same rules as players.
    **Without zk_libcod they stand still.** Pathfinding (`graph*`) and enemy search
    (`getPlayersByViewOriginInRange`) come from the extra modules, see
    [Installation](../erste-schritte/installation.md#with-or-without-zk_libcod).

### Skill

| Skill | Reaction | Aiming | Turning |
|-------|----------|--------|---------|
| 1 = Easy | slow | inaccurate | slow |
| 2 = Normal | medium | medium | medium |
| 3 = Hard | fast | accurate | fast |

Skill and attack can also be changed during the game with the
[admin commands](../erste-schritte/admin-befehle.md) `b2u_botskill` and `b2u_botattack`.
`b2u_botjoin` adds more bots to the running game, each to the team with fewer players.

## Settings

<!-- cvars sub="Test Bots" -->

## Example

8 bots that only walk the map (e.g. for testing weather or mortars). They do not shoot, but
melee an enemy right in front of them:

```cfg
set back2uo_testbots_active "1"
set back2uo_testbots "8"
set back2uo_testbots_skill "2"
set back2uo_testbots_attack "0"
```

Switch to “attack” and hard in game:

```text
/openscriptmenu -1 b2u_botattack:1:<password>
/openscriptmenu -1 b2u_botskill:3:<password>
/openscriptmenu -1 b2u_botjoin:4:<password>
```

??? note "For developers: waypoints"
    The waypoint scripts in `back2uo/z_svr_back2uo_2.1/back2uo/bots/waypoints/` are generated
    from MeatBot waypoints (`tools/waypoints_mbot/<map>_tdm.wp`):
    `python tools/wp2gsc.py`. Source of the waypoints:
    [Bot Warfare for CoD2](https://github.com/ineedbots/cod2m_bot_warfare).
