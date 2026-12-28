# MeatBot waypoint sources

Waypoint files for the stock CoD2 maps, taken unchanged from
[Bot Warfare for CoD2](https://github.com/ineedbots/cod2m_bot_warfare) (`scriptdata/`),
which ships the waypoints of the MeatBot mod.

The Bot Warfare author allows using, hosting and changing the files as long as
INeedGames/INeedBot(s) is credited. Keep this note when adding or replacing files.

`python tools/wp2gsc.py` converts every `<mapname>_tdm.wp` here into
`back2uo/z_svr_back2uo_2.1/back2uo/bots/waypoints/_wp_<mapname>.gsc`.

`mp_dawnville_cl_tdm.wp` is not from MeatBot: `python tools/wpgen.py mp_dawnville_cl --grid 96`
generated it on the test server (walk nodes only, no jump/mantle/ladder/camp spots).
Its `_wp_` script has no MeatBot credit line (`OWN_WAYPOINTS` in `wp2gsc.py`).

Known problems:

- `mp_brecourt_tdm.wp` is split into 32 unconnected pieces (largest piece: 5% of the
  nodes). Bots cannot plan routes across the map with it.
- `mp_downtown_tdm.wp` has 3 pieces; the largest holds 92% of the nodes.
