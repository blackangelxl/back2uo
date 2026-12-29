# Ranking system

## What it does

Like in *United Offensive*, players rise through **5 ranks** with their points:

| Rank | Name | from points (recommended) | Cvar for the threshold |
|------|------|---------------------------|------------------------|
| 1 | Private | 0 | – |
| 2 | Rifleman | 10 | `back2uo_ranking_level1` |
| 3 | Squad Leader | 20 | `back2uo_ranking_level2` |
| 4 | Section Sergeant | 30 | `back2uo_ranking_level3` |
| 5 | Platoon Sergeant | 40 | `back2uo_ranking_level4` |

- The rank determines the **loadout in the next life**: on every spawn the player gets the
  magazines and grenades of their current rank (`back2uo_rank<n>_*`).
- A rank change during a life only changes icon, sound and message. The new loadout comes with
  the next spawn; only artillery and satchel charges are given at once on a promotion. A **demotion** (e.g. by teamkill minus points) is taken into account too.
- Rank icons appear in the HUD, on the scoreboard and above teammates.
- From a certain rank there are **binoculars and artillery**, see [Binoculars & artillery](artillerie.md).

### Ranks above level 5

With `back2uo_rang_overlv_active` it goes on after rank 5: every `back2uo_rang_lv_points` points
there is an extra rank with the loadout of rank 5 and **one more artillery strike**.

### Satchel charges

From rank 4 on there is a satchel charge as in *United Offensive*; `back2uo_rank<n>_satchels` sets the number
per rank. It shares the second weapon slot with the pistol.

- **Take it in hand:** key **3**. The server binds it itself on the first spawn on a map
  (`bind 3 "openscriptmenu ingame satchel"`). The same key again or the
  normal weapon keys (1, 2, mouse wheel) go back to the weapon used last.
- **Throw and melee:** with the fire key and the melee key. It can be cooked if the frag grenades can be cooked
  too (`back2uo_spezial_grenade_active`) and libcod runs.
- The HUD shows icon and count as soon as the rank gives charges (spawn or promotion), in a row of their own above binoculars and grenades.
- A player who dies with satchel charges drops one. Anybody can pick it up, up to the number of their rank,
  but at least one. It disappears after 40 seconds.
- After the last throw the pistol is back in the slot.

This works the same on every server, also without libcod. Without libcod the charge is only thrown, not cooked.

!!! note "Grenade count is limited"
    The grenades per rank can never be higher than `back2uo_frag_allow` or `back2uo_smoke_allow`
    from the [weapon system](waffen.md#grenades).

## Settings

<!-- cvars sub="Ranking Status" -->

### Displays & sounds

<!-- cvars sub="Ranking Hud & Sounds" -->

### Rank levels

<!-- cvars sub="Ranking System Level" -->

<!-- cvars sub="Ranking Over Level" -->

### Loadout per rank

=== "Rank 1"

    <!-- cvars prefix="back2uo_rank1_" -->

=== "Rank 2"

    <!-- cvars prefix="back2uo_rank2_" -->

=== "Rank 3"

    <!-- cvars prefix="back2uo_rank3_" -->

=== "Rank 4"

    <!-- cvars prefix="back2uo_rank4_" -->

=== "Rank 5"

    <!-- cvars prefix="back2uo_rank5_" -->

## Example

Fast promotion for short rounds (one rank every 5 points):

```cfg
set back2uo_playerranking_active "1"
set back2uo_ranking_level1 "5"
set back2uo_ranking_level2 "10"
set back2uo_ranking_level3 "15"
set back2uo_ranking_level4 "20"
set back2uo_rang_overlv_active "1"
set back2uo_rang_lv_points "5"
```
