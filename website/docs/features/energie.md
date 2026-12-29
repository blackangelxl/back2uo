# Energie & Medipacks

## Was macht es

### Lebensanzeige

Ein Lebensbalken im HUD zeigt die eigene Energie.

### Energieverhalten

- **Realistisch** (`back2uo_health_is "1"`): Verlorene Energie bleibt weg. Heilen geht nur mit Medipacks.
- **Regeneration** (`"0"`): Wie im Original-CoD2 regeneriert sich die Energie mit der Zeit.

### Fallschaden

Ab `back2uo_falldamage_min` Einheiten Fallhöhe gibt es Schaden, ab `back2uo_falldamage_max` ist
der Sturz tödlich. Back2Uo ist hier strenger als CoD2 (156/380 statt 256/480).

### Medipacks

Getötete Spieler lassen ein **Medipack** fallen. Es gibt drei Größen (klein, mittel, groß),
abhängig davon, wodurch der Spieler gestorben ist: durch andere Spieler, Artillerie oder Sturz.
Medipacks verschwinden nach `back2uo_medipacks_hide` Sekunden und werden automatisch oder mit der
„Benutzen“-Taste aufgenommen.

### Helm-Popping

Bei einem Kopftreffer (außer im Nahkampf) **fliegt der Helm weg** (`back2uo_helmpopping`). Mit `back2uo_helmluck` kann
der Helm dabei das Leben retten: Ist der erste Kopftreffer eines Lebens tödlich, überlebt der Spieler
mit der Wahrscheinlichkeit `back2uo_helmluck_chance` mit 1 Lebenspunkt. Danach ist der Helm
verbraucht.

## Einstellungen

<!-- cvars section="Player Energy System" -->

## Beispiel

Realistisch mit Medipacks, die man bewusst aufheben muss:

```cfg
set back2uo_healthbar "1"
set back2uo_health_is "1"

set back2uo_falldamage_active "1"
set back2uo_falldamage_min "156"
set back2uo_falldamage_max "380"

set back2uo_drophealth "1"
set back2uo_medipacks_health1 "25"
set back2uo_medipacks_health2 "50"
set back2uo_medipacks_health3 "75"
set back2uo_medipacks_hide "35"
set back2uo_medipacks_pickup "1"

set back2uo_helmpopping "1"
set back2uo_helmluck "1"
set back2uo_helmluck_chance "85"
```
