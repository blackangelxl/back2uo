# Bekannte Probleme

## Rote Kompasspunkte bei Feindfeuer fehlen

Die roten Punkte auf dem Kompass, die Feindfeuer anzeigen, werden **absichtlich** durch die Datei
`materials/compassping_enemyfiring` in der `z_back2uo_2.1_client.iwd` ausgeblendet.
Wer sie zurück möchte, entfernt oder benennt diese Datei um. Eine `.iwd` ist ein ZIP-Archiv und
lässt sich mit 7-Zip, WinRAR oder WinZip öffnen.

Die Schussanzeige für Teamkameraden und Gegner steuert die Mod selbst über
`back2uo_compassfiring`, siehe [CoD2-Elemente](../features/cod2-elemente.md).

## Custom Maps

Back2Uo nutzt eigene Skripte, Modelle und Sounds. Viele Custom Maps bringen eigene Skripte für
Effekte mit, die sich mit der Mod beißen können. Maps mit sehr vielen Modellen können zusammen mit
der Mod das Modell-Limit der Engine überschreiten: `G_ModelIndex: overflow`.

## Waffenstärke bei montierten MGs

Wegen einer Eigenheit der CoD2-Engine wirkt die [Waffenstärke](../features/waffenstaerke.md)
nicht immer auf fest montierte MGs.

## Fehler melden

Bitte ein [Issue auf GitHub](https://github.com/blackangelxl/back2uo/issues) eröffnen.
Hilfreich ist ein Auszug aus `games_mp.log` mit `back2uo_logprint "1"`.
