# In Arbeit

Diese Funktionen werden gerade entwickelt oder getestet und sind **noch nicht im Branch
`feature/test-driven`**. Ihre Cvars stehen deshalb noch nicht in der `back2uomod.cfg` und nicht in
den automatischen Tabellen. Sobald sie gemergt sind, bekommen sie eine eigene Funktionsseite.

| Funktion | Was sie macht | Neue Cvars (geplant) |
|----------|---------------|----------------------|
| **Satchel Charge** | Sprengladung als neue Wurfwaffe mit eigenem Modell, Icon und Sounds (Radius 400, Zündzeit 5 s, max. 2, Frag-Taste) | – |
| **Bot-Kamera** | Zuschauer folgen automatisch einem gerade kämpfenden Bot, für automatische Screenshots mit `botcam.cfg` | `back2uo_botcam`, `back2uo_botcam_hold`, `back2uo_botcam_max`, `back2uo_botcam_humans` |
| **Profiler** | Findet Server-Ruckler: misst echte Frame-Zeiten (zk_libcod) und schreibt langsame Mod-Abschnitte ins Log | `back2uo_profiler`, `back2uo_profiler_hitch`, `back2uo_profiler_slow` |

!!! note "Schon im Branch"
    MG-Überhitzung, Fernglas-Sperre bis Rang X und der Trace-Cache für Map-Grenzen und Flugbahnen
    sind bereits enthalten und auf den Funktionsseiten beschrieben.
