# Ranking-System

## Was macht es

Wie in *United Offensive* steigen Spieler mit ihren Punkten in **5 Rängen** auf:

| Rang | Name | ab Punkten (Empfehlung) | Cvar für die Schwelle |
|------|------|------------------------|-----------------------|
| 1 | Private | 0 | – |
| 2 | Rifleman | 10 | `back2uo_ranking_level1` |
| 3 | Squad Leader | 20 | `back2uo_ranking_level2` |
| 4 | Section Sergeant | 30 | `back2uo_ranking_level3` |
| 5 | Platoon Sergeant | 40 | `back2uo_ranking_level4` |

- Der Rang bestimmt die **Ausrüstung im nächsten Leben**: Bei jedem Spawn bekommt der Spieler die
  Magazine und Granaten seines aktuellen Rangs (`back2uo_rank<n>_*`).
- Ein Rangwechsel während eines Lebens ändert nur Icon, Sound und Meldung. Die neue Ausrüstung
  kommt mit dem nächsten Spawn. Auch ein **Abstieg** (z. B. durch Teamkill-Minuspunkte) wird berücksichtigt.
- Rang-Icons erscheinen im HUD, auf dem Scoreboard und über Teamkameraden.
- Ab einem bestimmten Rang gibt es **Fernglas und Artillerie**, siehe [Fernglas & Artillerie](artillerie.md).

### Ränge über Stufe 5

Mit `back2uo_rang_overlv_active` geht es nach Rang 5 weiter: Alle `back2uo_rang_lv_points` Punkte
gibt es einen Extra-Rang mit der Ausrüstung von Rang 5 und **einem weiteren Artillerieschlag**.

!!! note "Granatenzahl begrenzt"
    Die Granaten je Rang können nie höher sein als `back2uo_frag_allow` bzw. `back2uo_smoke_allow`
    aus dem [Waffensystem](waffen.md#granaten).

## Einstellungen

<!-- cvars sub="Ranking Status" -->

### Anzeigen & Sounds

<!-- cvars sub="Ranking Hud & Sounds" -->

### Rangstufen

<!-- cvars sub="Ranking System Level" -->

<!-- cvars sub="Ranking Over Level" -->

### Ausrüstung je Rang

=== "Rang 1"

    <!-- cvars prefix="back2uo_rank1_" -->

=== "Rang 2"

    <!-- cvars prefix="back2uo_rank2_" -->

=== "Rang 3"

    <!-- cvars prefix="back2uo_rank3_" -->

=== "Rang 4"

    <!-- cvars prefix="back2uo_rank4_" -->

=== "Rang 5"

    <!-- cvars prefix="back2uo_rank5_" -->

## Beispiel

Schneller Aufstieg für kurze Runden (alle 5 Punkte ein Rang):

```cfg
set back2uo_playerranking_active "1"
set back2uo_ranking_level1 "5"
set back2uo_ranking_level2 "10"
set back2uo_ranking_level3 "15"
set back2uo_ranking_level4 "20"
set back2uo_rang_overlv_active "1"
set back2uo_rang_lv_points "5"
```
