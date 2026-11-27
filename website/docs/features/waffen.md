# Waffensystem

## Was macht es

`back2uo_weaponsetup_active` schaltet alle Waffen-Anpassungen dieser Seite ein.

### Waffentyp

Legt fest, welche Waffen im Waffenmenü wählbar sind. Das Menü passt sich automatisch an.

| `back2uo_weapons_allow` | Erlaubt |
|---|---|
| `0` | alle Waffen |
| `1` | nur MG-Waffen |
| `2` | nur Gewehre |
| `3` | nur Scharfschützengewehre |
| `4` | nur Pistolen (optional mit unendlich Munition) |

### Waffen erlauben

Pistolen, MGs auf der Map, Schrotflinten und Fernglas lassen sich einzeln verbieten.
Dazu kommen **zwei neue Waffen**, die dann auch im Waffenmenü stehen: **G43 Sniper** und **Panzerschreck**.

### Waffenlimits

Begrenzt bestimmte Waffen **pro Team**, z. B. 1 Scharfschütze und 1 Schrotflinte je Team.

### Granaten

- Höchstzahl an Splitter- und Rauchgranaten pro Spieler. Aufgehobene Granaten der Gegner zählen mit.
- Ohne [Ranking-System](ranking.md) gibt es beim Spawn `back2uo_frag_use` bzw. `back2uo_smoke_use`
  Granaten, mit Ranking-System bestimmt der Rang die Anzahl.
- **Spezialgranaten**: Splittergranaten zum **„Kochen“** (Zünder ziehen, halten, dann werfen) und/oder
  mit 85 % Wurfweite, Rauchgranaten mit 85 % Wurfweite.

## Einstellungen

<!-- cvars section="Weapon System" -->

## Beispiel

=== "Klassisch mit Limits"

    ```cfg
    set back2uo_weaponsetup_active "1"
    set back2uo_weapons_allow "0"
    set back2uo_weapons_lmd_active "1"
    set back2uo_kar98sniper_lmd "1"
    set back2uo_nagantsniper_lmd "1"
    set back2uo_springfield_lmd "1"
    set back2uo_enfieldsniper_lmd "1"
    set back2uo_shotgun_axis_lmd "1"
    set back2uo_shotgun_allies_lmd "1"
    set back2uo_spezial_grenade_active "1"
    ```

=== "Pistolen-Runde"

    ```cfg
    set back2uo_weaponsetup_active "1"
    set back2uo_weapons_allow "4"
    set back2uo_pistolonly_unammo "1"
    ```

=== "Mit Panzerschreck und G43"

    ```cfg
    set back2uo_rocketlancher_on "1"
    set back2uo_g43sniper_on "1"
    ```
