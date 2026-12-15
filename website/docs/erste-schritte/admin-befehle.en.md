# Admin commands

## What it does

With an admin password a player can trigger some mod features directly in game, without rcon.
Handy for testing and for events.

After **3 wrong passwords** the player is locked out of the commands for the current map.

## Settings

<!-- cvars sub="Admin Commands" -->

An **empty password turns all commands off**. On a public server, always set your own password
or leave it empty.

## Commands

The commands are entered in the player console (`^`):

| Command | Effect |
|---------|--------|
| `/openscriptmenu -1 b2u_artillery:<password>` | Gives yourself one artillery strike |
| `/openscriptmenu -1 b2u_airplanes:<count>:<password>` | Starts an airplane fly-over (`0` = count from `back2uo_airplanes_max_count`, otherwise 1 to 6) |
| `/openscriptmenu -1 b2u_mortar:<password>` | Starts a mortar barrage |
| `/openscriptmenu -1 b2u_ambtracer:<password>` | Starts a wave of anti-aircraft fire in the sky |
| `/openscriptmenu -1 b2u_thunderfx:<password>` | Plays a lightning flash with thunder |
| `/openscriptmenu -1 b2u_rainfx:<password>` | Rain on/off for the current round (replaces snow) |
| `/openscriptmenu -1 b2u_snowfx:<password>` | Snow on/off for the current round (replaces rain) |
| `/openscriptmenu -1 b2u_botattack:<0\|1>:<password>` | Test bots attack (`1`) or only walk around (`0`) |
| `/openscriptmenu -1 b2u_botskill:<1-3>:<password>` | Bot skill 1 = easy to 3 = hard, also for living bots |
| `/openscriptmenu -1 b2u_botjoin:<count>:<password>` | Add `<count>` test bots (1–64), each to the team with fewer players |

## Example

```cfg
// back2uomod.cfg
set back2uo_admin_password "secret123"
```

Start an airplane fly-over with 4 airplanes in game:

```text
/openscriptmenu -1 b2u_airplanes:4:secret123
```
