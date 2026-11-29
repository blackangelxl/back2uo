# Bullet Drop

## Was macht es

Kugeln fallen durch die **Schwerkraft** ab. Auf große Entfernung muss man also etwas höher zielen,
vor allem mit Scharfschützengewehren.

!!! info "Benötigt zk_libcod"
    Die Physik kommt von zk_libcod. Damit die Funktion wirkt, muss in der `zk_libcod.cfg`
    zusätzlich `g_bulletDrop "1"` gesetzt sein. `g_bulletDropMaxTime` begrenzt dort die Flugzeit.

## Einstellungen

<!-- cvars section="Bullet Drop" -->

## Beispiel

```cfg
// back2uomod.cfg
set back2uo_bulletdrop "1"
```

```cfg
// zk_libcod.cfg
set g_bulletDrop "1"
```
