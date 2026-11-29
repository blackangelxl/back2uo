---
hide:
  - toc
---

# Config-Builder

Hier stellst du alle **<!-- cvars count --> Einstellungen** der Mod zusammen und lädst danach eine
fertige `back2uomod.cfg` herunter. Der Builder kennt die erlaubten Werte und Empfehlungen jeder
Cvar. Er wird beim Bauen der Webseite aus der
[`back2uomod.cfg`](https://github.com/blackangelxl/back2uo/blob/feature/test-driven/back2uo/back2uomod.cfg)
erzeugt und ist deshalb immer auf dem Stand des Repos.

1. **Startwerte**: Am Anfang steht alles auf der Empfehlung der Entwickler. Mit
   *cfg importieren* übernimmst du stattdessen die Werte deiner bisherigen Config.
2. **Ändern**: Abschnitt aufklappen oder oben suchen. Geänderte Werte sind rot markiert, mit
   ↺ setzt du einen Wert wieder auf die Empfehlung zurück.
3. **Herunterladen**: Unten wählst du, ob du die komplette Datei (mit englischen oder deutschen
   Kommentaren) oder nur die Abweichungen von der Empfehlung haben möchtest.

!!! info "Alles bleibt in deinem Browser"
    Die Werte werden nur lokal im Browser gespeichert und nirgendwohin geschickt. Beim nächsten
    Besuch sind deine Änderungen noch da.

<!-- cvars builder -->

!!! tip "Werte pro Spielmodus oder Map"
    Unter *Eigene Zeilen* kannst du Werte für einzelne Spielmodi oder Maps eintragen, z. B.
    `set back2uo_antiplay_cmp_lmd_sd "120"`. Wie das funktioniert, steht unter
    [Einstellungen ändern](erste-schritte/konfiguration.md#werte-pro-spielmodus-oder-map).
    Was jede Einstellung bewirkt, erklären die [Funktionsseiten](features/index.md).
