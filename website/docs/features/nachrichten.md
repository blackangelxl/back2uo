# Nachrichten

## Was macht es

- **Clan-Nachrichten** laufen in einem festen Abstand immer wieder durch.
- **Willkommensnachrichten** sieht ein Spieler nach dem Verbinden.
- **Server-Nachricht** zeigt einen Servernamen oder Slogan im HUD (mit CoD-Farbcodes `^1` … `^7`).
- **Nächste-Map-Nachricht** blendet die nächste Map (und auf Wunsch den Spielmodus) ein,
  z. B. „Nächste Map: ( mp_toujane - TDM )“.

Spieler bekommen außerdem eine Meldung, wenn jemand den Server betritt oder verlässt.

### Mehr Nachrichten hinzufügen

Für weitere Clan- oder Willkommensnachrichten einfach Zeilen mit der nächsten Nummer anhängen:

```cfg
set back2uo_clanm_0 "Viel Spaß beim Spielen!"
set back2uo_clanm_1 "Discord: discord.gg/..."
set back2uo_clanm_2 "Bitte kein Spawnkilling"
```

Die Mod liest der Reihe nach `_0`, `_1`, `_2` … bis zur ersten leeren Nummer.

## Einstellungen

<!-- cvars section="Messages System" -->

## Beispiel

```cfg
set back2uo_clanm_active "1"
set back2uo_clanm_repeatwait "45"
set back2uo_clanm_0 "^3Willkommen beim ^1GCF^3-Team"
set back2uo_clanm_1 "^7www.gcf-team.de"

set back2uo_wellm_active "1"
set back2uo_wellm_0 "Willkommen auf unserem Back2Uo Server!"

set back2uo_servermsg_active "1"
set back2uo_hostname "^4Back^12^4Uo ^1Mod ^7Server"

set back2uo_mapmsg_active "1"
set back2uo_mapmsg_maptype "2"
```
