# Revisión de reutilización — vertical slice del Acto I (F2-05)

**Fecha:** 2026-12-05  
**Alcance:** enemigos del Acto I implementados en F2-01..F2-04.  
**Objetivo:** confirmar que el sistema escala a los actos II–VI sin duplicar lógica por enemigo.

## 1. Inventario implementado

| Enemigo | Rol | Arquetipo | Ataques | Script propio |
|---|---|---|---|---|
| Diablillo de Cenizas | Común | `MeleeEnemy` | Varetazo de Abedul | No |
| Espectro de la Opulencia | Común | `MeleeEnemy` | Segada de Cadenas | No |
| Flagelante de Escarcha | Común | `RangedEnemy` | Latigazo Glacial | No |
| Verdugo de la Torre | Común | `HeavyEnemy` | Tajo de Ejecución | No |
| Capataz de las Cadenas | Minijefe | `MinibossEnemy` | Azote de Eslabones · Golpe de Grillete | No |
| Krampus | Jefe | `BossEnemy` | Zarpazo del Krampen · Sentencia de la Estrella del Alba | No |

**Resultado:** los seis enemigos son datos (`.tres`) sobre clases compartidas. No hay `enemigo_x.gd`.

## 2. Reutilización comprobada

- **Ciclo de vida:** todos usan `EnemyBase` (HP, knockback, superarmadura, grupos, señales, recompensa, barra).
- **Movimiento/decisión:** cinco arquetipos (`MeleeEnemy`, `HeavyEnemy` —hereda del melee—, `RangedEnemy`, `FlyingEnemy`, `ChargerEnemy`).
- **Ataques:** `MeleeArcAttack`, `LineAttack`, `SlamAttack`, `ProjectileAttack`, `DashAttack`, `ComboAttack`, `TeleportAttack`, todos vía `AttackFactory`.
- **Jefes:** `BossEnemy` gestiona fases, transiciones y multiplicadores; `MinibossEnemy` solo desactiva la transición.
- **Estados:** `StatusEffect` (el Latigazo Glacial usa `SLOW`; el Azote del Capataz usa `PULL`).
- **Recompensas:** `RewardService` entrega `detonation` y `tactical_headphones`.
- **Spawning:** `EnemyDatabase` + `EnemyFactory`; la arena carga `catalog.tres` una vez.
- **Validación:** `EnemyValidator` + `validate_enemies.tscn` revisan el catálogo completo.

No aparece ningún `match` sobre `enemy.id` en código compartido. Las diferencias entre enemigos viven en los recursos.

## 3. Hallazgos

1. **Sin duplicación de lógica de enemigo.** Los seis comparten los mismos runners y arquetipos.
2. **Generadores temporales eliminados.** Los `.tres` se generaron una vez y quedaron como fuente de verdad; no se versionó ningún generador que pueda sobrescribirlos.
3. **Duplicación menor en arenas de depuración.** `enemy_arena.gd` y `act1_arena.gd` repiten la construcción de jugador/HUD/Cámara/Coda. No es lógica de enemigo y no bloquea el escalado; si aparece una tercera arena, extraer `ArenaShell` antes de copiar de nuevo.
4. **Pruebas de contenido acopladas al tamaño del catálogo.** Se corrigieron las aserciones de F2-01/F2-02 para tolerar que el catálogo crezca con nuevos actos.

## 4. Correctivos aplicados

- `act1_commons_test` cuenta comunes del Acto I en lugar de exigir un catálogo de tamaño fijo.
- `capataz_test` acepta un catálogo mayor que cinco entradas.
- Las pruebas de Krampus cargan el catálogo en `EnemyDatabase` antes de usar `EnemyFactory`.
- `RewardService.reset()` se usa en las pruebas de recompensa para evitar estado global entre casos.

## 5. Verificación

- `godot --headless --editor --path . --quit` → sin errores.
- `validate_enemies.tscn` → `ENEMY_VALIDATION_OK: 6 definiciones`.
- `act1_commons_test`, `capataz_test`, `krampus_test`, `act1_arena_test`, `boss_enemy_test`, `reward_service_test`, `enemy_validation_test` → OK.
- `fenix_design_test` → OK.
- `enemy_arena` y `act1_arena` arrancan sin errores.

## 6. Go / No-Go para los Actos II–VI

**Veredicto: GO.** El coste de un enemigo nuevo es un `.tres` (y ataques embebidos o compartidos); no requiere una clase nueva salvo que aparezca una forma de moverse o decidir que los cinco arquetipos no cubran.

Reglas para F3:

1. Reutilizar un arquetipo y un runner existentes antes de escribir código.
2. Mantener un catálogo por acto o ampliar `catalog.tres` sin romper IDs existentes.
3. Añadir una prueba de contenido por acto con el mismo patrón que `act1_commons_test`.
4. Ejecutar `validate_enemies.tscn` y la suite headless en cada PR.
5. Si dos enemigos necesitan el mismo comportamiento nuevo, crear una subclase compartida, nunca una copia por enemigo.
