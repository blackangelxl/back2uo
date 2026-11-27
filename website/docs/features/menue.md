# Menü & Abstimmungen

## Was macht es

- **Automatische Teamwahl**: Im Menü ist nur „Auto-Team“ wählbar, Spieler können sich ihr Team
  nicht aussuchen. Hilft gegen ungleiche Teams.
- **Server-Info**: Nach dem Verbinden erscheint das Back2Uo-Info-Menü mit den Server-Einstellungen.
- **Favoriten-Menü**: Ein zusätzlicher Menüpunkt, mit dem Spieler den Server mit einem Klick zu
  ihren Favoriten hinzufügen (Name aus `sv_hostname`, Adresse aus `net_ip`).
- **Abstimmungssystem**: legt fest, worüber Spieler abstimmen dürfen: Map-Neustart, nächste Map,
  bestimmte Map, Spielmodus mit Map, Spieler kicken.

## Einstellungen

<!-- cvars section="COD 2 Menu Notifications" -->

## Beispiel

Abstimmungen nur über die nächste Map und eine bestimmte Map, kein Kick:

```cfg
set back2uo_vote_maprestart "0"
set back2uo_vote_nextmap "1"
set back2uo_vote_map "1"
set back2uo_vote_gametype "0"
set back2uo_vote_playerkick "0"
```
