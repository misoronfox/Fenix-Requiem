# Variedad de roles por acto (F3-06)

**Fecha:** 2026-12-05  
**Alcance:** 24 enemigos comunes de los actos I–VI.  
**Regla:** cada acto debe cubrir presión cuerpo a cuerpo rápida, un pesado, un atacante a distancia y un volador o embestidor.

## 1. Matriz final

| Acto | Cuerpo a cuerpo rápido | Pesado | A distancia | Volador / embestidor |
|---|---|---|---|---|
| I | Espectro de la Opulencia (`MeleeEnemy`) | Verdugo de la Torre (`HeavyEnemy`) | Flagelante de Escarcha (`RangedEnemy`) | Diablillo de Cenizas (`ChargerEnemy`) |
| II | Acechador de las Fosas (`ChargerEnemy`) | Leviatán de Fango (`HeavyEnemy`) | Mini Cthulhu · Oráculo del Abismo (`RangedEnemy`) | Acechador de las Fosas (`ChargerEnemy`) |
| III | Cría de Escoria (`MeleeEnemy`, combo) | Coloso de Basalto (`HeavyEnemy`) | Acólito de la Brecha (`RangedEnemy`) | Centinela de Cenizas (`FlyingEnemy`) |
| IV | Asesino de la Niebla (`MeleeEnemy`) | Portador de Inmundicia (`HeavyEnemy`) | Escupe-Esporas (`RangedEnemy`) | Zángano de la Plaga (`FlyingEnemy`) |
| V | Torturador Abrazador (`MeleeEnemy`, combo) | Golem de Basalto (`HeavyEnemy`) | Espectro de Ceniza (`RangedEnemy`) | Sabueso de Magma (`ChargerEnemy`) |
| VI | Espectro de la Tropa (`MeleeEnemy`) | Mole de Ceniza y Ruina (`HeavyEnemy`) | Tejedor de Ilusiones (`RangedEnemy`) | Sombra de Pesadilla (`ChargerEnemy`) |

**Cobertura:** los seis actos tienen al menos un representante de cada rol. En el Acto II el Acechador cubre a la vez la presión rápida y la embestida; es el único acto sin volador, pero la regla admite “volador **o** embestidor”.

## 2. Ajustes aplicados en F3-06

| Enemigo | Antes | Después | Motivo |
|---|---|---|---|
| Diablillo de Cenizas | `MeleeEnemy` + arco | `ChargerEnemy` + embestida corta (42 px) | Dar al Acto I su embestidor sin añadir enemigos nuevos. El documento describe un golpe seco hacia adelante. |
| Espectro de Ceniza | `MeleeEnemy` + arco | `RangedEnemy` + `LineAttack` de brasas | Dar al Acto V su atacante a distancia. El documento ya describe una ráfaga proyectada hacia adelante. |
| Sombra de Pesadilla | `MeleeEnemy` + arco | `ChargerEnemy` + embestida corta (70 px) | Dar al Acto VI su embestidor. El documento describe “abalanzarse rápidamente hacia adelante”. |

Los tres cambios son de datos: no se añadió ni modificó ninguna clase de enemigo ni runner.

## 3. Verificación

- `validate_enemies.tscn` → `ENEMY_VALIDATION_OK: 26 definiciones`.
- `act1_commons_test` … `act6_commons_test` → OK.
- Las pruebas revisan explícitamente el arquetipo y el tipo de ataque de los tres enemigos ajustados.

## 4. Nota sobre el catálogo

Durante este pase se detectó que `catalog.tres` había quedado con copias embebidas de las definiciones. Ahora se reconstruye desde los `.tres` externos con:

```bash
godot --headless --path . res://tools/rebuild_catalog.tscn
```

Regla permanente: el catálogo debe contener referencias `ExtResource` a `data/enemies/act_*/*.tres`, nunca copias embebidas. Cualquier edición de una definición debe ir seguida de la reconstrucción del catálogo.
