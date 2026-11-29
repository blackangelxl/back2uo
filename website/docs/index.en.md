---
hide:
  - navigation
  - toc
---

<div class="b2u-hero" markdown>
![Back2Uo mod for Call of Duty 2](assets/repo/banner.gif){ width="640" }
</div>

# Back2Uo Mod v2.1

**Back2Uo** brings the core elements of *Call of Duty: United Offensive* to the multiplayer of
*Call of Duty 2*: the UO HUD, sprinting with stamina, ranks with artillery via binoculars,
weather and war atmosphere, blood, medipacks and much more.

This site explains **every feature of the mod**: what it does, which cvars configure it and
what a typical setup looks like. All **<!-- cvars count --> settings** from the
[`back2uomod.cfg`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/back2uo/back2uomod.cfg)
are read automatically when the site is built, so the tables always match the repository.

<div class="grid cards" markdown>

-   :material-rocket-launch:{ .lg .middle } **Getting started**

    ---

    Install the mod on the server, load the config, with or without zk_libcod.

    [:octicons-arrow-right-24: Installation](erste-schritte/installation.md)

-   :material-tune-variant:{ .lg .middle } **Changing settings**

    ---

    How the `back2uomod.cfg` is structured and how to change values via config or rcon.

    [:octicons-arrow-right-24: Configuration](erste-schritte/konfiguration.md)

-   :material-file-cog:{ .lg .middle } **Config builder**

    ---

    Put together all settings in the browser and download a ready-to-use `back2uomod.cfg`.

    [:octicons-arrow-right-24: Config builder](config-builder.md)

-   :material-view-grid-outline:{ .lg .middle } **All features**

    ---

    Sprint, ranks, artillery, weather, mortars, airplanes, MG overheating, test bots …

    [:octicons-arrow-right-24: Feature overview](features/index.md)

-   :material-table-search:{ .lg .middle } **Cvar reference**

    ---

    Every setting on one page, with allowed values and recommendation. Tip: use the search at the top.

    [:octicons-arrow-right-24: All settings](referenz/alle-einstellungen.md)

</div>

## At a glance

| Area | What it does |
|------|--------------|
| [Sprint](features/sprint.md) | Sprinting like in UO with stamina, panting and HUD display |
| [Ranking system](features/ranking.md) | 5 ranks from points, loadout per rank, ranks above level 5 |
| [Binoculars & artillery](features/artillerie.md) | Artillery strike via binoculars from a certain rank |
| [Weapon system](features/waffen.md) | Weapon types, weapon limits per team, grenades, cookable grenades |
| [Weapon strength](features/waffenstaerke.md) | Damage of every weapon in percent |
| [MG overheating](features/mg-ueberhitzung.md) | MGs overheat on long bursts |
| [Health & medipacks](features/energie.md) | Health bar, fall damage, medipacks, helmet popping |
| [Weather](features/wetter.md) | Rain, snow, thunderstorms and fog in a weather cycle |
| [War ambience](features/kriegs-ambience.md) | Mortars, airplanes with flak, anti-aircraft fire in the sky |
| [Blood & sounds](features/blut-und-sounds.md) | Blood splatter, blood pools, pain and death sounds, taunts |
| [Detection & protection](features/schutz.md) | AFK detection, campers on the compass, spawn protection |
| [HUD displays](features/hud.md) | UO HUD, stance, binocular distance, score panels |
| [Test bots](features/test-bots.md) | Bots follow waypoints and fight like players |

Supported game modes: `dm`, `tdm`, `sd`, `ctf`, `hq`.

<div class="b2u-shots">
<img src="../assets/repo/screenshot_1.jpg" alt="Server info menu" loading="lazy">
<img src="../assets/repo/screenshot_2.jpg" alt="Artillery via binoculars" loading="lazy">
<img src="../assets/repo/screenshot_3.jpg" alt="UO HUD with next map message" loading="lazy">
<img src="../assets/repo/screenshot_4.jpg" alt="Kill message and tank" loading="lazy">
</div>
