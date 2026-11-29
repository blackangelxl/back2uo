# Messages

## What it does

- **Clan messages** run again and again at a fixed interval.
- **Welcome messages** are shown to a player after connecting.
- **Server message** shows a server name or slogan in the HUD (with CoD color codes `^1` … `^7`).
- **Next map message** shows the next map (and optionally the game mode),
  e.g. “Next map: ( mp_toujane - TDM )”.

Players also get a message when someone joins or leaves the server.

### Adding more messages

For more clan or welcome messages, simply add lines with the next number:

```cfg
set back2uo_clanm_0 "Have fun playing!"
set back2uo_clanm_1 "Discord: discord.gg/..."
set back2uo_clanm_2 "Please no spawn killing"
```

The mod reads `_0`, `_1`, `_2` … in order up to the first empty number.

## Settings

<!-- cvars section="Messages System" -->

## Example

```cfg
set back2uo_clanm_active "1"
set back2uo_clanm_repeatwait "45"
set back2uo_clanm_0 "^3Welcome to the ^1GCF^3 team"
set back2uo_clanm_1 "^7www.gcf-team.de"

set back2uo_wellm_active "1"
set back2uo_wellm_0 "Welcome to our Back2Uo server!"

set back2uo_servermsg_active "1"
set back2uo_hostname "^4Back^12^4Uo ^1Mod ^7Server"

set back2uo_mapmsg_active "1"
set back2uo_mapmsg_maptype "2"
```
