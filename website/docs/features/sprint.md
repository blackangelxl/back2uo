# Sprint

## Was macht es

Spieler können sprinten wie in *United Offensive*:

- Sprint durch **Halten der Sprinttaste** während man läuft.
- Die **Ausdauer** reicht `back2uo_sprint_length` Sekunden, die Anzeige im HUD zeigt den Rest.
- Nach einem vollen Sprint ist der Spieler **außer Atem und keucht**. Das hören auch die Gegner.
  Erst wenn sich die Anzeige wieder gefüllt hat, kann er erneut sprinten.
- Kein Sprint mit Fernglas, am MG, auf Leitern, im Liegen oder Hocken, beim Bombe legen oder entschärfen.

### Sprint-Modus

=== "Modus 1: schneller laufen (empfohlen)"

    Der Spieler wird schneller: `back2uo_sprint_speedscale` × `g_speed`.
    Er behält seine Waffe in der Hand.
    **Braucht zk_libcod**, ohne zk_libcod wird automatisch Modus 0 genutzt.

=== "Modus 0: Sprint-Waffe"

    Beim Sprinten wechselt der Spieler auf eine unsichtbare Sprint-Waffe, die schnelleres Laufen
    erlaubt. Funktioniert ohne zk_libcod.

### Sprinttaste

| `back2uo_sprint_key` | Taste | Hinweis |
|---|---|---|
| `0` | **Benutzen** (Standard `F`) | Funktioniert immer |
| `1` | **Atem anhalten** | Braucht zk_libcod. Spieler binden die Taste selbst, z. B. `bind ALT "+holdbreath"`. „Benutzen“ bleibt frei zum Aufheben von Waffen. Beim Zielen hält die Taste wie gewohnt den Atem an. |

## Einstellungen

<!-- cvars section="Sprint System" -->

## Beispiel

UO-Gefühl: 2 Sekunden Sprint, 4 Sekunden Erholung, 1,6-fache Geschwindigkeit auf „Atem anhalten“:

```cfg
set back2uo_sprint_active "1"
set back2uo_sprint_onhud_active "1"
set back2uo_sprint_length "2"
set back2uo_sprint_rehatime "4"
set back2uo_sprint_mode "1"
set back2uo_sprint_speedscale "1.6"
set back2uo_sprint_key "1"
```

Spieler binden die Sprinttaste in ihrer Konsole:

```text
/bind ALT "+holdbreath"
```
