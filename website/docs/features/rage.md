# Rage-Modus

## Was macht es

Wer in kurzer Zeit oft stirbt, bekommt nach dem nächsten Spawn kurz mehr Kraft:

- **Längerer Sprint:** Die Ausdauer reicht `back2uo_rage_sprint`-mal so lange und erholt sich
  `back2uo_rage_recovery`-mal so schnell.
- **Kills verlängern die Wut:** Jeder getötete Gegner bringt `back2uo_rage_killtime` Sekunden dazu,
  insgesamt dauert die Wut höchstens `back2uo_rage_maxtime` Sekunden.
- **Weniger Schaden:** Der Spieler nimmt nur `back2uo_rage_damage` Prozent Schaden.
- **Harter Nahkampf:** Ein Schlag macht `back2uo_rage_melee` Prozent Schaden und schleudert den Gegner
  mit `back2uo_rage_meleepush` Einheiten/s zurück. Wäre der Schlag tödlich, stirbt der Gegner erst bei
  der Landung, damit man den Flug sieht. Das Zurückschleudern **braucht zk_libcod**, ohne bleibt nur der
  höhere Schaden.
- **Roter Bildschirmrand:** pulsiert alle `back2uo_rage_pulse` Sekunden wie ein Herzschlag. Er ist nur
  ein HUD-Bild: Bewegung und Zielen bleiben unverändert. Ein Shellshock wäre keine Lösung, weil die
  Waffe dabei fünfmal so stark schwankt (`swayShellShockScale` in den Waffendateien).
- **Wutschrei:** nur beim Sprinten: zu Beginn jedes Sprints und danach alle `back2uo_rage_screaminterval`
  Sekunden, solange er dauert, vier Schreie im Wechsel. Alle Spieler in der
  Nähe hören ihn, auch die Gegner.

### Wann startet die Wut?

- Der Spieler ist `back2uo_rage_deaths`-mal innerhalb von `back2uo_rage_window` Sekunden gestorben.
  Selbstmord und Teamwechsel zählen nicht.
- Die Wut beginnt, wenn der Spawnschutz endet, und dauert `back2uo_rage_time` Sekunden oder bis
  zum nächsten Tod.
- Ist die Wut vorbei, beginnt der Todeszähler wieder bei 0. Tode während der Wut zählen nicht,
  auch nicht der Tod, mit dem sie endet.
- Danach gibt es `back2uo_rage_cooldown` Sekunden lang keine neue Wut.

## Einstellungen

<!-- cvars sub="Rage after many deaths in a short time" -->

## Beispiel

Drei Tode in zwei Minuten lösen 20 Sekunden Wut aus:

```cfg
set back2uo_rage_active "1"
set back2uo_rage_deaths "3"
set back2uo_rage_window "120"
set back2uo_rage_time "20"
set back2uo_rage_killtime "5"
set back2uo_rage_maxtime "40"
set back2uo_rage_damage "70"
set back2uo_rage_sprint "2"
set back2uo_rage_recovery "2"
set back2uo_rage_melee "200"
set back2uo_rage_meleepush "450"
```
