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
  the next spawn. A **demotion** (e.g. by teamkill minus points) is taken into account too.
- Rank icons appear in the HUD, on the scoreboard and above teammates.
- From a certain rank there are **binoculars and artillery**, see [Binoculars & artillery](artillerie.md).

### Ranks above level 5

With `back2uo_rang_overlv_active` it goes on after rank 5: every `back2uo_rang_lv_points` points
there is an extra rank with the loadout of rank 5 and **one more artillery strike**.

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
