# Grundeinstellungen

## Was macht es

Die Grundeinstellungen steuern die Mod als Ganzes und ein paar Server-Funktionen, die mit dem
Spielgeschehen nichts zu tun haben.

### Mod an/aus

`back2uo_status_active` schaltet die komplette Mod mit allen Funktionen ein oder aus.

<!-- cvars sub="Back2Uo Mod Setup" -->

### Debug

- `back2uo_development` aktiviert Entwicklungs- und Testfunktionen.
- `back2uo_logprint` schreibt Mod-Ereignisse als Zeilen `B2U;...` ins Serverlog
  (`games_mp.log`), bei `2` zusätzlich einen Funktions-Trace.

!!! warning "Auf öffentlichen Servern ausschalten"
    Beides kostet Leistung und füllt das Log. Für den Live-Betrieb `0` setzen.

<!-- cvars sub="Debug" -->

### Auto-Download

Spieler, die in CoD2 den Auto-Download nicht aktiviert haben, bekommen eine Warnung und werden
vom Server gekickt. So hat jeder Spieler die Mod-Dateien und sieht dasselbe.

<!-- cvars sub="Back2Uo Auto Download Info" -->

### Build-Prüfung

Jeder Build hat einen MD5-Hash über alle Client-Dateien. Passt der Hash des Spielers nicht zum
Server, kann er keinem Team beitreten und bekommt den Hinweis, die alten `.iwd`-Dateien zu
löschen und neu zu verbinden. Dazu gehört `sv_pure "1"` in der Serverconfig, sonst kann eine
alte `.iwd` die neu heruntergeladene verdecken.

<!-- cvars sub="Back2Uo Build Check" -->

### Client-Einstellungen

Setzt beim Verbinden einige Client-Cvars auf die CoD2-Standardwerte zurück, damit alle Spieler
die gleichen Bedingungen haben:

```text
cg_errordecay "100"            cg_hudDamageIconWidth "128"
cg_fov "80"                    cg_hudObjectiveMaxRange "2048"
cg_hudDamageIconHeight "64"    cg_hudObjectiveMinAlpha "1"
cg_hudDamageIconInScope "0"    cg_hudObjectiveMinHeight "-70"
cg_hudDamageIconOffset "128"   cg_thirdperson "0"
cg_hudDamageIconTime "2000"    fx_sort "1"
```

<!-- cvars sub="Back2Uo Client Settings" -->

### Zufällige Maprotation

Spielt die Maps aus `sv_mapRotation` in zufälliger Reihenfolge statt der Reihe nach.

<!-- cvars sub="Random Map Rotation" -->

## Beispiel

Öffentlicher Server, ohne Debug, mit Auto-Download-Pflicht und fester Maprotation:

```cfg
set back2uo_status_active "1"
set back2uo_development "0"
set back2uo_logprint "0"
set back2uo_autodownload "1"
set back2uo_client_settings "1"
set back2uo_randommaprotation "0"
```
