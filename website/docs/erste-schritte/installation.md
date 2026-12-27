# Installation

## Dateien

Erstelle im Call-of-Duty-2-Hauptverzeichnis den Ordner `back2uo` und kopiere den Inhalt von
`dist/back2uo/` hinein (gebaut mit `python tools/build.py`).

| Datei | Inhalt |
|-------|--------|
| `z_back2uo_2.1_client.iwd` | Menüs, Bilder, Effekte, Waffen, Sounds (Client) |
| `z_svr_back2uo_2.1.iwd` | Server-Skripte (GSC) |
| `z_svr_back2uo_2.1_libcod.iwd` | zk_libcod-Funktionen, nur für Server mit zk_libcod |
| `z_svr_back2uo_2.1_libcod_ext.iwd` | cod2-server-Extra-Modul (Bot-Wegfindung, Gegnersuche), nur für cod2-server |
| `z_svr_back2uo_2.1_libcod_ext_b2u.iwd` | Back2Uo-Extra-Module (Fernglas-Sperre, MG-Feuersperre), nur für Server aus `server/Dockerfile` |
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
    - `z_svr_back2uo_2.1_libcod_ext.iwd` nur behalten, wenn der Server das Extra-Modul von
      [cod2-server](https://github.com/rutkowski-tomasz/cod2-server) hat (`graph*`-Wegfindung,
      `getPlayersByViewOriginInRange`), z. B. `ghcr.io/rutkowski-tomasz/cod2-server-1.3` oder der Server
      aus `server/Dockerfile` (zk_libcod v16 mit `nl_level.cpp` von cod2-server).
    - `z_svr_back2uo_2.1_libcod_ext_b2u.iwd` nur behalten, wenn zusätzlich die Back2Uo-Module eingebaut sind,
      die [`server/Dockerfile`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/server/Dockerfile)
      hinzufügt (`setBinocularsBlocked`, MG-Feuersperre).
    - Eine ext-iwd, deren Funktionen dem Server fehlen, **löschen**, sonst kompilieren die Skripte nicht.
      Ohne `_ext` laufen Bot-Wege und Gegnersuche per Skript, ohne `_ext_b2u` fehlen Fernglas-Sperre und MG-Feuersperre.

=== "Ohne zk_libcod"

    - `z_svr_back2uo_2.1_libcod.iwd` und beide `z_svr_back2uo_2.1_libcod_ext*.iwd` **löschen**, sonst kompilieren die Skripte nicht.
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
