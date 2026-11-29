---
hide:
  - toc
---

# Config builder

Put together all **<!-- cvars count --> settings** of the mod here and download a ready-to-use
`back2uomod.cfg`. The builder knows the allowed values and the recommendation of every cvar. It is
generated from the
[`back2uomod.cfg`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/back2uo/back2uomod.cfg)
when the website is built, so it always matches the repository.

1. **Start values**: Everything starts at the developers' recommendation. Use *Import cfg* to
   load the values of your current config instead.
2. **Change**: Open a section or search at the top. Changed values are marked in red, and
   ↺ resets a value to the recommendation.
3. **Download**: At the bottom, choose the complete file (with English or German comments) or
   only the differences from the recommendation.

!!! info "Everything stays in your browser"
    The values are only stored locally in your browser and are not sent anywhere. Your changes
    are still there on your next visit.

<!-- cvars builder -->

!!! tip "Values per game mode or map"
    Under *Custom lines* you can add values for single game modes or maps, e.g.
    `set back2uo_antiplay_cmp_lmd_sd "120"`. How this works is explained in
    [Changing settings](erste-schritte/konfiguration.md#values-per-game-mode-or-map).
    What each setting does is explained on the [feature pages](features/index.md).
