# Menu & voting

## What it does

- **Automatic team selection**: Only “auto team” can be selected in the menu, players cannot
  pick their team. Helps against unbalanced teams.
- **Server info**: After connecting, the Back2Uo info menu with the server settings appears.
- **Favorites menu**: An extra menu entry that lets players add the server to their favorites
  with one click (name from `sv_hostname`, address from `net_ip`).
- **Voting system**: defines what players may vote on: map restart, next map, a specific map,
  game mode with map, kicking a player.

## Settings

<!-- cvars section="COD 2 Menu Notifications" -->

## Example

Votes only on the next map and a specific map, no kick:

```cfg
set back2uo_vote_maprestart "0"
set back2uo_vote_nextmap "1"
set back2uo_vote_map "1"
set back2uo_vote_gametype "0"
set back2uo_vote_playerkick "0"
```
