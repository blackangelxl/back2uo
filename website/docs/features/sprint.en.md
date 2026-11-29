# Sprint

## What it does

Players can sprint like in *United Offensive*:

- Sprint by **holding the sprint key** while running.
- **Stamina** lasts `back2uo_sprint_length` seconds, the HUD display shows what is left.
- After a full sprint the player is **out of breath and pants**. Enemies can hear it too.
  Only when the display has filled up again can they sprint again.
- No sprinting with binoculars, on an MG, on ladders, while prone or crouching, or while
  planting or defusing a bomb.

### Sprint mode

=== "Mode 1: run faster (recommended)"

    The player gets faster: `back2uo_sprint_speedscale` × `g_speed`.
    They keep their weapon in hand.
    **Requires zk_libcod**, without zk_libcod mode 0 is used automatically.

=== "Mode 0: sprint weapon"

    While sprinting, the player switches to an invisible sprint weapon that allows faster
    running. Works without zk_libcod.

### Sprint key

| `back2uo_sprint_key` | Key | Note |
|---|---|---|
| `0` | **Use** (default `F`) | Always works |
| `1` | **Hold breath** | Requires zk_libcod. Players bind the key themselves, e.g. `bind ALT "+holdbreath"`. “Use” stays free for picking up weapons. When aiming, the key holds the breath as usual. |

## Settings

<!-- cvars section="Sprint System" -->

## Example

UO feel: 2 seconds of sprint, 4 seconds of recovery, 1.6× speed on “hold breath”:

```cfg
set back2uo_sprint_active "1"
set back2uo_sprint_onhud_active "1"
set back2uo_sprint_length "2"
set back2uo_sprint_rehatime "4"
set back2uo_sprint_mode "1"
set back2uo_sprint_speedscale "1.6"
set back2uo_sprint_key "1"
```

Players bind the sprint key in their console:

```text
/bind ALT "+holdbreath"
```
