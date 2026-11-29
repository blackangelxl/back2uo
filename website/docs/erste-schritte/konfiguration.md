# Einstellungen ändern

Alle Einstellungen der Mod stehen in **`back2uo/back2uomod.cfg`**. Jede Zeile setzt eine Cvar
und hat einen Kommentar mit den erlaubten Werten und der Empfehlung:

```cfg
set back2uo_sprint_length "2"           // Sprint Perseverance ( Value = 1 -> 15 Seconds || Recommended = 2 )
```

| Teil | Bedeutung |
|------|-----------|
| `back2uo_sprint_length` | Name der Cvar |
| `"2"` | aktueller Wert |
| `Value = 1 -> 15 Seconds` | erlaubte Werte |
| `Recommended = 2` | empfohlener Wert der Entwickler |
| `COD 2 1.3 = …` | Verhalten des unveränderten CoD2 1.3 (falls angegeben) |

## So liest du die Tabellen auf dieser Seite

Jede Funktionsseite hat einen Abschnitt **Einstellungen** mit einer Tabelle. Sie wird beim Bauen
der Webseite direkt aus der `back2uomod.cfg` erzeugt:

- **Empfohlen**: der Wert aus `Recommended = …`.
- **Erlaubte Werte**: was die Cvar annimmt.
- **Beschreibung**: der Kommentar aus der cfg, ins Deutsche übersetzt, darunter grau:
    - *CoD2 1.3*: so verhält sich das Originalspiel.
    - *Repo-cfg*: erscheint nur, wenn die `back2uomod.cfg` im Repository gerade **einen anderen Wert
      als die Empfehlung** hat (z. B. weil dort Testwerte eingetragen sind).

## Werte ändern

=== "Config-Builder"

    Im [Config-Builder](../config-builder.md) alle Werte einstellen, die fertige
    `back2uomod.cfg` herunterladen und auf dem Server ersetzen. Eine vorhandene cfg lässt sich
    dort importieren.

=== "Dauerhaft (Config)"

    Wert in der `back2uomod.cfg` ändern, Datei speichern, dann Map wechseln oder Server neu starten:

    ```cfg
    set back2uo_sprint_length "4"
    ```

=== "Sofort (Rcon)"

    Über die Rcon-Konsole setzen. Die meisten Werte liest die Mod beim nächsten Map- oder
    Rundenstart ein, deshalb danach die Map neu starten:

    ```text
    /rcon set back2uo_sprint_length 4
    /rcon map_restart
    ```

    Rcon-Änderungen gehen beim Serverneustart verloren, wenn sie nicht auch in der cfg stehen.

=== "Admin-Befehle im Spiel"

    Einige Aktionen (Artillerie, Wetter, Bots) lassen sich mit einem Passwort direkt im Spiel
    auslösen, siehe [Admin-Befehle](admin-befehle.md).

## Werte pro Spielmodus oder Map

Viele Cvars (vor allem Zahlenwerte wie Zeiten, Anzahlen und Stärken) lassen sich wie bei den
Infinity-Ward-Skripten **pro Spielmodus, pro Map oder pro Kombination** überschreiben. In den
Tabellen steht bei diesen Cvars der Hinweis *:material-map-marker-path: pro Modus/Map*.
Die reinen An/Aus-Schalter gelten dagegen immer für den ganzen Server.

Zum Überschreiben hängst du `_<spielmodus>`, `_<mapname>` oder beides an den Namen:

```cfg
set back2uo_sprint_length "2"                     // überall
set back2uo_sprint_length_sd "1"                  // nur in Search & Destroy
set back2uo_sprint_length_mp_toujane "3"          // nur auf Toujane
set back2uo_sprint_length_sd_mp_toujane "4"       // nur S&D auf Toujane
```

Gesucht wird in dieser Reihenfolge, der letzte Treffer gewinnt: `<name>_<spielmodus>`, dann
`…_<mapname>`, dann `…_<spielmodus>_<mapname>`. Zahlenwerte außerhalb des erlaubten Bereichs
werden auf Minimum bzw. Maximum begrenzt.

## Mod komplett ausschalten

```cfg
set back2uo_status_active "0"
```

Damit laufen alle Back2Uo-Funktionen nicht mehr, die Spielmodi verhalten sich wie im Original.

## Wo die Werte herkommen

Die Mod liest die Cvars beim Map- und Rundenstart ein (`_back2uo_cvars.gsc`). Fehlt eine Cvar
in der Config, nimmt die Mod ihren eingebauten Standardwert. Die Tabellen dieser Webseite
spiegeln immer die `back2uomod.cfg` des Branches, aus dem die Seite gebaut wurde.
