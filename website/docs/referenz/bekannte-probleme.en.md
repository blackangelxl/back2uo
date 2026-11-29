# Known issues

## Red compass dots for enemy fire are missing

The red dots on the compass that show enemy fire are hidden **on purpose** by the file
`materials/compassping_enemyfiring` in `z_back2uo_2.1_client.iwd`.
If you want them back, remove or rename this file. An `.iwd` is a ZIP archive and can be opened
with 7-Zip, WinRAR or WinZip.

The mod controls the shot display for teammates and enemies itself via
`back2uo_compassfiring`, see [CoD2 elements](../features/cod2-elemente.md).

## Custom maps

Back2Uo uses its own scripts, models and sounds. Many custom maps bring their own scripts for
effects that can clash with the mod. Maps with very many models can, together with the mod,
exceed the model limit of the engine: `G_ModelIndex: overflow`.

## Weapon strength on mounted MGs

Due to a quirk of the CoD2 engine, the [weapon strength](../features/waffenstaerke.md) does not
always apply to mounted MGs.

## Reporting bugs

Please open an [issue on GitHub](https://github.com/blackangelxl/back2uo/issues).
An excerpt from `games_mp.log` with `back2uo_logprint "1"` helps.
