# Fernglas & Artillerie

## Was macht es

### Fernglas-Sperre

Das Fernglas ist erst ab dem Rang `back2uo_binocular_onrang` benutzbar, darunter ist die
Fernglas-Taste gesperrt. Einmal freigeschaltet bleibt es frei bis zum Mapende, auch nach einem
Rangabstieg. Bekommt ein Spieler vorher einen Artillerieschlag (z. B. per Admin-Befehl), wird das
Fernglas sofort freigeschaltet.

!!! info "Benötigt zk_libcod und das Ranking-System"
    Die Sperre nutzt die zk_libcod-Erweiterung `setBinocularsBlocked`. Ohne zk_libcod oder ohne
    [Ranking-System](ranking.md) ist das Fernglas immer frei.

### Artillerieschlag

Ab Rang `back2uo_artillery_onrang` bekommt der Spieler einen Artillerieschlag:

1. **Fernglas** nehmen und auf das Ziel schauen.
2. Wenn eine **Entfernung** angezeigt wird (siehe [HUD](hud.md)), die **Benutzen**-Taste drücken.
3. Der Funker bestätigt, kurz darauf schlagen die Granaten ein.

- Die Artillerie kommt immer **aus der Gegenrichtung**: Zielt der Spieler nach Norden, kommen
  die Granaten aus dem Süden.
- Liegt das Ziel näher als `back2uo_artillery_danger` Einheiten, warnt die Mod vor Beschuss der
  eigenen Position.
- Teamkameraden bekommen Schaden nach `scr_friendlyfire`, wie bei normalen Waffen
  (`0` = kein Schaden).
- Spieler mit [Spawn-Schutz](schutz.md#spawn-schutz) bekommen keinen Schaden.
- Wer zu den Zuschauern wechselt, verliert einen nicht genutzten Schlag.

## Einstellungen

<!-- cvars sub="Ranking Level Order" -->

<!-- cvars sub="Artillery Order" -->

## Beispiel

Fernglas ab Rang 3, Artillerie ab Rang 5 mit 6 Einschlägen:

```cfg
set back2uo_binocular_allow "1"
set back2uo_binocular_onrang "3"
set back2uo_artillery_onrang "5"

set back2uo_artillery_active "1"
set back2uo_artillery_max_count "6"
set back2uo_artillery_order "1"
set back2uo_artillery_alert "1"
set back2uo_artillery_danger "400"
```

Zum Testen einen Schlag per [Admin-Befehl](../erste-schritte/admin-befehle.md) holen:

```text
/openscriptmenu -1 b2u_artillery:<passwort>
```
