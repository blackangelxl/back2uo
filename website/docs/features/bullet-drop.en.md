# Bullet drop

## What it does

Bullets drop due to **gravity**. At long range you have to aim a little higher, especially with
sniper rifles.

!!! info "Requires zk_libcod"
    The physics come from zk_libcod. For the feature to work, `g_bulletDrop "1"` must also be
    set in `zk_libcod.cfg`. `g_bulletDropMaxTime` limits the flight time there.

## Settings

<!-- cvars section="Bullet Drop" -->

## Example

```cfg
// back2uomod.cfg
set back2uo_bulletdrop "1"
```

```cfg
// zk_libcod.cfg
set g_bulletDrop "1"
```
