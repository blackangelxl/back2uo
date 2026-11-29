# Weapon strength

## What it does

Changes the damage of every weapon and of the weapon bash (melee) **in percent**.
`100` is normal damage, `50` halves it, `150` increases it by half.

Back2Uo recommends only one change: **shotguns at 50 %**. Everything else stays at 100 %.

!!! warning "MGs on the map"
    Due to a quirk of the CoD2 engine, the strength does not always apply to mounted MGs.

## Settings

=== "Melee & MGs"

    <!-- cvars sub="Weapon Melee Strength;Turret Strength" -->

=== "Grenades & pistols"

    <!-- cvars sub="Grenades Strength;Pistols Strength" -->

=== "Bonus & universal weapons"

    <!-- cvars sub="Bonus Weapon Strength;Universal Weapon Strength" -->

=== "USA"

    <!-- cvars sub="American Weapon Strength" -->

=== "Great Britain"

    <!-- cvars sub="British Weapon Strength" -->

=== "Germany"

    <!-- cvars sub="German Weapon Strength" -->

=== "Soviet Union"

    <!-- cvars sub="Russian Weapon Strength" -->

## Example

Shotguns weaker, snipers a bit stronger:

```cfg
set back2uo_weaponstr_shotgun_allies "50"
set back2uo_weaponstr_shotgun_axis "50"
set back2uo_weaponstr_kar98k_sniper "120"
set back2uo_weaponstr_springfield "120"
```
