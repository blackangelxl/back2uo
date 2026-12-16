# Rage mode

## What it does

A player who dies often in a short time gets a short boost after the next spawn:

- **Longer sprint:** stamina lasts `back2uo_rage_sprint` times as long and recovers
  `back2uo_rage_recovery` times as fast.
- **Kills extend the rage:** every killed enemy adds `back2uo_rage_killtime` seconds; the rage
  lasts `back2uo_rage_maxtime` seconds at most.
- **Less damage:** the player takes only `back2uo_rage_damage` percent damage.
- **Hard melee:** a hit does `back2uo_rage_melee` percent damage and throws the enemy back with
  `back2uo_rage_meleepush` units/s. If the hit is lethal, the enemy dies when he lands, so the
  throw is visible. The throw **requires zk_libcod**; without it only the higher damage remains.
- **Red screen edge:** pulses every `back2uo_rage_pulse` seconds like a heartbeat. It is only a HUD
  image: movement and aiming stay the same. A shellshock would not work here, because it makes the
  weapon sway five times as much (`swayShellShockScale` in the weapon files).
- **Rage scream:** only while sprinting: at the start of every sprint and then every
  `back2uo_rage_screaminterval` seconds while it lasts, four screams in turn. Every player
  nearby hears it, the enemies too.

### When does the rage start?

- The player died `back2uo_rage_deaths` times within `back2uo_rage_window` seconds.
  Suicides and team switches do not count.
- The rage starts when the spawn protection ends and lasts `back2uo_rage_time` seconds or until
  the next death.
- When the rage is over, the death count starts at 0 again. Deaths during the rage do not count,
  not even the death that ends it.
- After that there is no new rage for `back2uo_rage_cooldown` seconds.

## Settings

<!-- cvars sub="Rage after many deaths in a short time" -->

## Example

Three deaths in two minutes trigger 20 seconds of rage:

```cfg
set back2uo_rage_active "1"
set back2uo_rage_deaths "3"
set back2uo_rage_window "120"
set back2uo_rage_time "20"
set back2uo_rage_killtime "5"
set back2uo_rage_maxtime "40"
set back2uo_rage_damage "70"
set back2uo_rage_sprint "2"
set back2uo_rage_recovery "2"
set back2uo_rage_melee "200"
set back2uo_rage_meleepush "450"
```
