# Waffenstärke

## Was macht es

Ändert den Schaden jeder Waffe und des Waffenschlags (Nahkampf) **in Prozent**.
`100` ist der normale Schaden, `50` halbiert ihn, `150` erhöht ihn um die Hälfte.

Back2Uo empfiehlt nur eine Änderung: **Schrotflinten auf 50 %**. Alles andere bleibt bei 100 %.

!!! warning "MGs auf der Map"
    Wegen einer Eigenheit der CoD2-Engine wirkt die Stärke nicht immer auf fest montierte MGs.

## Einstellungen

=== "Nahkampf & MGs"

    <!-- cvars sub="Weapon Melee Strength;Turret Strength" -->

=== "Granaten & Pistolen"

    <!-- cvars sub="Grenades Strength;Pistols Strength" -->

=== "Zusatzwaffen & universell"

    <!-- cvars sub="Bonus Weapon Strength;Universal Weapon Strength" -->

=== "USA"

    <!-- cvars sub="American Weapon Strength" -->

=== "Großbritannien"

    <!-- cvars sub="British Weapon Strength" -->

=== "Deutschland"

    <!-- cvars sub="German Weapon Strength" -->

=== "Sowjetunion"

    <!-- cvars sub="Russian Weapon Strength" -->

## Beispiel

Schrotflinten schwächer, Scharfschützen etwas stärker:

```cfg
set back2uo_weaponstr_shotgun_allies "50"
set back2uo_weaponstr_shotgun_axis "50"
set back2uo_weaponstr_kar98k_sniper "120"
set back2uo_weaponstr_springfield "120"
```
