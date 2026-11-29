# CoD2-Elemente

## Was macht es

Hier lassen sich Elemente des Originalspiels ein- und ausschalten oder anpassen. Die Spalte
*CoD2 1.3* in den Tabellen zeigt, wie sich das unveränderte Spiel verhält.

- **Fadenkreuz**: normales Fadenkreuz, MG-Fadenkreuz, Namen über dem Fadenkreuz,
  Mini-Fadenkreuz, rotes Fadenkreuz über Gegnern.
- **Kopf-Icons**: Totenkopf an der Todesstelle, Freund-/Rang-Icons über Teamkameraden,
  Sprechblase beim Voice-Chat.
- **Elemente**: Granaten-Warnsymbol, Bomben- und CTF-Markierungen, Klettern-Hinweis, Treffer-Sound.
- **HUD-Elemente**: Ausblendzeit und Größe des Kompasses, Ausblendzeit für Haltung, Granaten und
  Munition, Kompassnadel, Schussanzeige auf dem Kompass.
- **Map-Ambience**: Feuer-, Rauch-, Nebel- und Staubeffekte der Maps.
- **Kill-Trigger**: Seit CoD2 1.2 töten manche Bereiche (Dächer, Bäume, Feuer) sofort. Back2Uo
  kann stattdessen nur Energie abziehen.
- **Spielmodi**: Respawn-Zeit in Headquarters und Capture the Flag.

## Einstellungen

<!-- cvars section="COD 2 Elements" -->

## Beispiel

Hardcore-Gefühl: kein Fadenkreuz, keine Namen, keine Schussanzeige auf dem Kompass:

```cfg
set back2uo_crosshair "0"
set back2uo_turretcrosshair "0"
set back2uo_crosshairnames "0"
set back2uo_compassfiring "0"
set back2uo_deathicon "0"
```
