# Installation

## Dateien

Erstelle im Call-of-Duty-2-Hauptverzeichnis den Ordner `back2uo` und kopiere den Inhalt von
`dist/back2uo/` hinein (gebaut mit `python tools/build.py`).

| Datei | Inhalt |
|-------|--------|
| `z_back2uo_2.1_client.iwd` | Menüs, Bilder, Effekte, Waffen, Sounds (Client) |
| `z_svr_back2uo_2.1.iwd` | Server-Skripte (GSC) |
| `z_svr_back2uo_2.1_libcod.iwd` | zk_libcod-Funktionen, nur für Server mit zk_libcod |
| `localized_english_iw15.iwd` | Englische Texte und Sprachausgabe |
| `localized_german_iw15.iwd` | Deutsche Texte und Sprachausgabe |
| `mp_dawnville_cl.iwd` | Map Dawnville Classic |
| `back2uomod.cfg` | Alle Mod-Einstellungen |
| `back2uomod.default.cfg` | Alle Einstellungen auf den empfohlenen Werten, als Vorlage zum Zurücksetzen (nicht im Release-ZIP) |
| `back2uomod.off.cfg` | Die meisten Mod-Funktionen aus, zum Vergleich mit dem normalen Spiel |
| `back2uomod.debug.cfg` | Wie `back2uomod.cfg`, aber mit ausführlichem Log (`back2uo_logprint "2"`) zur Fehlersuche |
| `cod2server.cfg` | Beispiel-Serverconfig |
| `maprotation.cfg` | Beispiel-Maprotation |
| `zk_libcod.cfg` | Einstellungen für zk_libcod |

!!! tip "Beide Sprachdateien behalten"
    Lass `localized_english_iw15.iwd` **und** `localized_german_iw15.iwd` auf dem Server.
    So bekommt jeder Spieler Texte und Sounds in der Sprache seiner Spielversion.

!!! tip "Eigene Config zusammenklicken"
    Mit dem [Config-Builder](../config-builder.md) stellst du alle Einstellungen im Browser
    zusammen und lädst eine fertige `back2uomod.cfg` herunter.

## Server starten

```text
+set fs_game back2uo +exec cod2server.cfg
```

Die mitgelieferte `cod2server.cfg` lädt bereits `zk_libcod.cfg`, `back2uomod.cfg` und `maprotation.cfg`.
Wer eine eigene Serverconfig nutzt, braucht mindestens diese Zeilen:

```cfg
set com_hunkMegs "512"
set g_logsync "2"
set logfile "1"
set g_log "games_mp.log"

exec zk_libcod.cfg   // nur mit zk_libcod
exec back2uomod.cfg
exec maprotation.cfg
```

!!! warning "Ohne `exec back2uomod.cfg` gelten die Standardwerte"
    Wird die Back2Uo-Config nicht geladen, startet die Mod mit den eingebauten Standardwerten.

Clients laden die Mod per Auto-Download (`sv_allowDownload "1"`). Wer keinen Auto-Download hat,
kann optional gekickt werden, siehe [Grundeinstellungen](../features/grundeinstellungen.md#auto-download).

## Mit oder ohne zk_libcod

Einige Funktionen brauchen [zk_libcod](https://github.com/ibuddieat/zk_libcod) auf dem Server.

=== "Mit zk_libcod"

    - `z_svr_back2uo_2.1_libcod.iwd` behalten und `exec zk_libcod.cfg` in der Serverconfig.
    - Zusätzlich müssen die Extra-Module in zk_libcod kompiliert sein, die
      [`server/Dockerfile`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/server/Dockerfile)
      einbaut: `setBinocularsBlocked`, der Turret-Feuerblock, die `graph*`-Wegfindung und
      `getPlayersByViewOriginInRange`. Mit reinem zk_libcod kompiliert die libcod-iwd nicht.

=== "Ohne zk_libcod"

    - `z_svr_back2uo_2.1_libcod.iwd` **löschen**, sonst kompilieren die Skripte nicht.
    - Die Mod nutzt dann Ersatzfunktionen (`_back2uo_libcod_fallback.gsc`).

| Funktion | Mit zk_libcod | Ohne zk_libcod |
|----------|---------------|----------------|
| [Sprint](../features/sprint.md) | Spieler wird schneller, Sprint auf „Atem anhalten“ möglich | Wechsel auf eine Sprint-Waffe, Sprint mit „Benutzen“ |
| [Test-Bots](../features/test-bots.md) | Laufen, klettern, kämpfen | Stehen still |
| [Fernglas-Sperre](../features/artillerie.md) | Fernglas erst ab Rang X | Fernglas immer frei |
| [MG-Überhitzung](../features/mg-ueberhitzung.md) | Aktiv | Aus |
| [Bullet Drop](../features/bullet-drop.md) | Aktiv | Nicht verfügbar |

## Für Entwickler

Bauen, Testen und die Repo-Struktur sind in der
[README im Repository](https://github.com/blackangelxl/back2uo/tree/feature/test-driven#readme) beschrieben.
