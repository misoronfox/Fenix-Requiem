# Plan de implementación de enemigos — Fénix: Réquiem

**Versión:** 2.0 (plan completo: 36 enemigos y cierre F6-05)  
**Fecha:** 2026-12-05  
**Fuente de diseño:** `DOCUMENTO DE DISEÑO FENIX.docx`  
**Documento técnico complementario:** [`ARQUITECTURA_ENEMIGOS.md`](./ARQUITECTURA_ENEMIGOS.md)  
**Proyecto:** `Fenix-Requiem` (Godot 4.7, 2D, combate rítmico)

---

## 0. Alcance y acuerdos previos

### Incluido

- Los **36 enemigos** descritos en el documento de diseño: 24 comunes, 6 minijefes y 6 jefes de acto, repartidos en los Actos I–VI.
- Comportamiento, ataques, telegrafía, ventanas de castigo, estados alterados, fases de jefe, recompensas y pruebas.
- La infraestructura reutilizable para implementarlos sin duplicar código: clase base, arquetipos, ataques data-driven, base de datos y spawner.

### Excluido

- La **Agente Fénix jugable** (movimiento, combo, Detonación Fénix, Ultimate, mejoras). Es responsabilidad del compañero encargado del jugador.
- **Coda** y la capa de narrativa/interfaz táctica, salvo las señales de integración que los enemigos deben emitir.
- Arte final, animaciones definitivas, música final y balance fino de dificultad global.

> **Nota sobre el “Eco del Fénix Caído”:** es un enemigo del Acto VI (el antiguo Soldado Fénix corrompido), no la Agente Fénix jugable. Se incluye en este plan. Si el equipo decide que también queda fuera, se elimina la tarea `E6-M1`.

---

## 1. Decisiones de diseño confirmadas

Las siguientes decisiones fueron confirmadas por el equipo y sustituyen las contradicciones de la tabla de progresión original:

| Tema | Decisión |
|---|---|
| Acto I · jefe | **Krampus**. |
| Acto I · minijefe | **El Capataz de las Cadenas**. |
| Acto II · jefe | **Cthulhu**. |
| Acto II · minijefe | **Profeta Sumergido**. |
| Acto III · jefe | **Tifón**. |
| Acto VI · minijefe previo a Randall | **Eco del Fénix Caído** (el antiguo Soldado Fénix corrompido). |
| Recompensa del Acto I | **Audífonos Tácticos**, otorgados por Krampus. |
| Recompensa del Acto II | **Botas con Propulsores**, otorgadas por Cthulhu. |
| Estatus del Espectro de la Opulencia | Queda como **enemigo común/élite** del Acto I, no como jefe. |

### IDs de recompensa (fuente: `scripts/game_state.gd` y `scripts/player.gd`)

El kit de la Agente ya integrado en `main` define los identificadores canónicos. Los enemigos **no duplican** estos nombres: entregan el ID y llaman `player.unlock_progression_reward(id)`.

| ID canónico | Nombre visible | Hito | Efecto (responsabilidad del jugador) |
|---|---|---|---|
| `detonation` | Detonación Fénix | Minijefe del Acto I (Capataz) | Habilita el ataque radial con `E`. |
| `tactical_headphones` | Audífonos Tácticos | Jefe del Acto I (Krampus) | Música y daño dinámicos por adrenalina. |
| `propulsor_boots` | Botas con Propulsores | Jefe del Acto II (Cthulhu) | Amplía la Emboscada Ignea. |
| `reinforced_suit` | Traje Reforzado | Secreto de los Actos II/III | Al recibir daño se pierde solo un nivel de adrenalina. |
| `resonant_dagger` | Daga Resonante | Jefe del Acto III (Tifón) | Daño adicional y onda cónica al beat. |
| `fireproof_bracers` | Brazaletes Ignífugos | Jefe del Acto IV (Pazuzu) | Amplían y recargan antes la Detonación. |
| `phoenix_overload` | Módulo Sobrecarga | Altar oculto del Acto V | Chispas residuales, carga acelerada del ultimate y pulso automático de Coda. |

### Supuestos no bloqueantes

- **Acto IV:** Pazuzu es el jefe, según la ficha del documento.
- **Acto V:** LuzBell es el jefe. El **Módulo Sobrecarga** (`phoenix_overload`) es una recompensa opcional de altar/desafío oculto, no un drop del jefe; la recompensa de LuzBell queda como progreso narrativo (TBD).
- **Traje Reforzado:** se obtiene en la sala secreta de los Actos II/III; no lo entrega un jefe.
- **Minijefes sin recompensa explícita** (Profeta, Heraldo, Alguacil, Carcelero, Eco): echoes, lore o mejora menor a definir en tuning.
- **Fuera de alcance:** la Agente Fénix jugable y Coda. El Eco del Fénix Caído sí se implementa como enemigo.

### Registro de decisiones (D-01 a D-06)

Estas eran las contradicciones detectadas entre la tabla de progresión y las fichas del documento fuente. Quedan **cerradas** y no requieren más confirmación:

| ID | Inconsistencia original | Resolución | Estado |
|---|---|---|---|
| D-01 | La tabla nombraba al Espectro de la Opulencia como jefe del Acto I; la ficha nombraba a Krampus. | Krampus es el jefe del Acto I. El Espectro de la Opulencia queda como común/élite. | Resuelta |
| D-02 | Krampus aparecía como Acto I + Audífonos y como Acto II + Botas. | Krampus: Acto I + `tactical_headphones`. Cthulhu: Acto II + `propulsor_boots`. | Resuelta |
| D-03 | La tabla decía “Cthulhu o Tifón, según el orden del acto”. | Orden fijo: Cthulhu II, Tifón III. | Resuelta |
| D-04 | La tabla mencionaba un módulo opcional antes del jefe; la ficha nombraba a LuzBell como jefe del Acto V. | LuzBell es el jefe del Acto V. `phoenix_overload` es una recompensa de altar oculto, no un drop de LuzBell. | Resuelta |
| D-05 | El lore llamaba “Soldado Fénix” al minijefe del Acto VI; la ficha lo llamaba “Eco del Fénix Caído”. | Misma entidad. ID `eco_fenix_caido`; nombre visible “Eco del Fénix Caído (Soldado Fénix)”. | Resuelta |
| D-06 | La Agente Fénix jugable y el Eco comparten origen narrativo. | La Agente jugable queda fuera de alcance; el Eco se implementa como enemigo. | Resuelta |

### Progresión por acto (fuente de verdad)

| Acto | Comunes | Minijefe | Jefe | Recompensa del jefe | Notas |
|---|---|---|---|---|---|
| I | 4 | Capataz de las Cadenas | Krampus | `tactical_headphones` | El Capataz entrega `detonation`. |
| II | 4 | Profeta Sumergido | Cthulhu | `propulsor_boots` | `reinforced_suit` en la sala secreta de los Actos II/III. |
| III | 4 | Heraldo de la Abominación | Tifón | `resonant_dagger` | — |
| IV | 4 | Alguacil Pestilente | Pazuzu | `fireproof_bracers` | — |
| V | 4 | Carcelero de los Condenados | LuzBell | Progreso al Acto VI (TBD) | `phoenix_overload` en el altar oculto. |
| VI | 4 | Eco del Fénix Caído | Randall Flagg | Final del juego | El Eco aparece inmediatamente antes de Randall. |

**Progresión de jefes resultante:** Krampus I → Cthulhu II → Tifón III → Pazuzu IV → LuzBell V → Randall Flagg VI.

**Progresión de minijefes:** Capataz de las Cadenas (I) → Profeta Sumergido (II) → Heraldo de la Abominación (III) → Alguacil Pestilente (IV) → Carcelero de los Condenados (V) → Eco del Fénix Caído (VI, inmediatamente antes de Randall).


---

## 2. Resumen ejecutivo

| Métrica | Valor |
|---|---|
| Enemigos totales | 36 |
| Comunes | 24 (4 por acto) |
| Minijefes | 6 (1 por acto) |
| Jefes de acto | 6 (1 por acto) |
| Arquetipos de comportamiento | 6: `MeleeEnemy`, `HeavyEnemy`, `RangedEnemy`, `FlyingEnemy`, `ChargerEnemy`, `BossEnemy` (+ `MinibossEnemy`) |
| Tipos de ataque reutilizables | 7: arco cuerpo a cuerpo, golpe sísmico, línea, proyectil, embestida, combo y teletransporte |
| Enemigos que comparten una misma clase de comportamiento | 24 comunes repartidos entre 5 arquetipos |
| Enemigos que comparten el sistema de ataques | Los 36 |
| Enemigos que comparten telegrafía, hitbox, estados y recompensas | Los 36 |

La idea central es **no escribir 36 scripts de enemigo**. Cada enemigo es una **definición de datos** (`.tres`) que apunta a un **arquetipo de comportamiento** y a una lista de **ataques reutilizables**. Solo se crea una clase nueva cuando aparece una mecánica de movimiento o de ataque que no existe; no cuando solo cambian estadísticas, colores, daño o tiempos.

### Estrategia de entrega

1. **Fase 0:** congelar contratos y preparar el entorno de pruebas.
2. **Fase 1:** construir el núcleo reutilizable (clase base, ataques, telegrafía, hitboxes, proyectiles, fases, spawner).
3. **Fase 2:** *vertical slice* del Acto I completo (4 comunes + Capataz + Krampus). Esto valida todos los roles y arquetipos.
4. **Fase 3:** comunes de los Actos II–VI, por acto, reutilizando lo anterior.
5. **Fase 4:** minijefes restantes.
6. **Fase 5:** jefes restantes.
7. **Fase 6:** balance, rendimiento, accesibilidad, QA y documentación final.

---

## 3. Principios de diseño e implementación

### 3.1 Legibilidad rítmica

- Todo ataque enemigo tiene **telegrafía previa** y una **ventana de castigo** posterior.
- Los tiempos de *windup*, *active* y *recover* se expresan en **beats**, no en segundos sueltos.
- El *telegraph* pulsa con `Conductor.beat_phase()` para que el jugador pueda leerlo contra la música.
- Ningún ataque hace daño fuera de su ventana activa.
- Los ataques de jefes pueden ser más rápidos, pero nunca deben ser imposibles de leer; si se encadenan, debe existir al menos una apertura limpia por ciclo.

### 3.2 Una implementación por arquetipo

- `MeleeEnemy`: se acerca, ataca en arco y se recupera.
- `HeavyEnemy`: como `MeleeEnemy`, pero lento, con superarmadura parcial y mayor empuje.
- `RangedEnemy`: mantiene distancia, dispara o barre en línea y se reposiciona.
- `FlyingEnemy`: flota, se posiciona en el aire y ejecuta picadas.
- `ChargerEnemy`: alinea, telegrafía y embiste en línea recta.
- `BossEnemy` / `MinibossEnemy`: secuencia varios ataques, gestiona fases y barra de jefe.

Un enemigo nuevo solo crea una subclase si **cambia la forma de moverse o de decidir**, no si solo cambia el número de daño.

### 3.3 Polimorfismo en los ataques

Los ataques son objetos polimórficos, no un `match` gigante dentro de cada enemigo:

- `MeleeArcAttack`: conos, arcos y tajos.
- `SlamAttack`: impactos en el suelo con onda.
- `LineAttack`: látigos, cadenas, estocadas y alientos.
- `ProjectileAttack`: orbes, burbujas, esporas, almas.
- `DashAttack`: saltos, embestidas y picadas.
- `ComboAttack`: secuencias de varios golpes con tiempos de beat.
- `TeleportAttack`: apariciones y portales de Randall Flagg.

Cada ataque vive en su propia escena/script y lee su propia definición tipada. Añadir un ataque nuevo no obliga a tocar a los 36 enemigos.

### 3.4 Datos fuera del código

- Estadísticas, daño, alcance, tiempos, colores, telegrafía, proyectiles, estados y recompensas viven en recursos `.tres`.
- Los scripts solo contienen **reglas de decisión y movimiento**.
- Ningún ID de enemigo se usa en un `match` dentro del código compartido.
- Los números mágicos se evitan en los scripts; si un valor es tunable, va en la definición.

### 3.5 Contratos estables con el resto del equipo

- El jugador ya expone `take_damage(amount: int)`. Se mantiene.
- Se propone añadir, sin romper lo existente, `apply_status(effect)` opcional. Si no existe, el ataque aplica solo el daño y registra una advertencia.
- El jugador sigue atacando con `enemy.hit(dmg, from_dir, heavy)`. Se mantiene la firma y se le añaden parámetros opcionales.
- `Conductor` y `GameState` se usan como autoloads; no se duplica su lógica.

### 3.6 Rendimiento

- Los enemigos fuera de pantalla no ejecutan IA ni animaciones costosas.
- Los proyectiles se reutilizan mediante *pooling*.
- Las definiciones y ataques son recursos compartidos; no se duplican por instancia.
- Se evita `get_nodes_in_group()` en cada frame; se cachea el jugador y se usan señales.
- Los jefes pueden tener VFX más pesados, pero con límites de partículas y sin crear nodos por frame.

---

## 4. Estado actual del proyecto y brechas

### Lo que existe

- `scripts/enemy.gd`: un único enemigo monolítico (ninja Kurogane) con HP, patrulla, persecución, ataque en beat, knockback y dibujo procedural.
- `scripts/level.gd`: mapa ASCII; la letra `E` instancia siempre `EnemyScript.new()`.
- `scripts/player.gd`: ataca por distancia y llama `e.hit(dmg, facing, heavy)`.
- `scripts/conductor.gd`: reloj musical con señal `beat`, `beat_index`, `beat_phase()`, `nearest_beat()` y `evaluate()`.
- `scripts/game_state.gd`: HP, daño, combo, echoes, mejoras y mensajes.
- `scripts/hud.gd`: HUD del jugador.

### Brechas para 36 enemigos

| Brecha | Consecuencia | Tarea que la resuelve |
|---|---|---|
| Un solo script de enemigo | Copiar/pegar 36 veces | F1-02, F1-09 |
| Sin definiciones de datos | Stats y ataques hardcodeados | F1-01 |
| Sin hitboxes ni hurtboxes | Ataques por distancia, sin área real | F1-03 |
| Sin telegrafía compartida | Cada enemigo dibuja su aviso a mano | F1-04 |
| Sin proyectiles | Enemigos a distancia imposibles | F1-06 |
| Sin estados alterados | Ralentización, veneno y desorientación inexistentes | F1-08 |
| Sin fases de jefe | Jefes planos o código especial por jefe | F1-10 |
| Sin recompensas de enemigo | Desbloqueos y echoes manuales | F1-11 |
| Spawner limitado a `E` | No se puede elegir enemigo por celda | F1-09 |
| Sin arena de pruebas | QA lenta y repetitiva | F0-02, F1-12 |

---

## 5. Arquitectura objetivo (resumen)

La explicación completa, con contratos, diagramas y convenciones, está en [`ARQUITECTURA_ENEMIGOS.md`](./ARQUITECTURA_ENEMIGOS.md).

```
CharacterBody2D
└── EnemyBase
    ├── MeleeEnemy
    │   └── HeavyEnemy
    ├── RangedEnemy
    ├── FlyingEnemy
    ├── ChargerEnemy
    └── BossEnemy
        └── MinibossEnemy

AttackBase
├── MeleeArcAttack
├── SlamAttack
├── LineAttack
├── ProjectileAttack
├── DashAttack
├── ComboAttack
└── TeleportAttack
```

**Flujo de datos:**

```
EnemyCatalog.tres
  └── EnemyDefinition.tres
        ├── behavior_scene  → MeleeEnemy / HeavyEnemy / ...
        ├── attacks[]       → AttackDefinition.tres
        │                      ├── runner_scene → MeleeArcAttack / ...
        │                      ├── telegraph
        │                      ├── hitbox / projectile
        │                      └── status_effect
        ├── phases[]        → BossPhase.tres
        ├── visual          → EnemyVisualProfile.tres
        └── reward          → RewardDefinition.tres
```

**Flujo de spawn:**

```
LevelData.enemy_legend / spawns
  └── EnemyDatabase.spawn(id, parent, position)
        └── EnemyFactory instancia behavior_scene
              └── EnemyBase recibe definition y se configura
```

---

## 6. Fases y hitos

### Registro de tareas completadas

> `✅` = implementada, verificada y fusionada en `main`. La columna PR enlaza la evidencia y el historial de revisión.

| Tarea | Fecha | PR | Notas |
|---|---|---|---|
| F0-01 ✅ | 2026-12-05 | [#2](https://github.com/misoronfox/Fenix-Requiem/pull/2) | Contratos congelados contra `main` (`847a0eb`); IDs de recompensa alineados con `scripts/player.gd`; plan y arquitectura publicados. |
| F0-02 ✅ | 2026-12-05 | [#3](https://github.com/misoronfox/Fenix-Requiem/pull/3) | Tag `backup/pre-enemigos-2026-12-05` + ZIP de `git archive`; arena en `scenes/debug/enemy_arena.tscn` con jugador, HUD, Coda y spawn de prueba. |
| F0-03 ✅ | 2026-12-05 | [#4](https://github.com/misoronfox/Fenix-Requiem/pull/4) | 7 capas en `project.godot`, constantes en `scripts/combat/collision_layers.gd` y cuerpos existentes migrados. |
| F0-04 ✅ | 2026-12-05 | [#5](https://github.com/misoronfox/Fenix-Requiem/pull/5) | Registro D-01..D-06, tabla de progresión por acto y catálogo alineado con los IDs del jugador. |
| F1-01 ✅ | 2026-12-05 | [#6](https://github.com/misoronfox/Fenix-Requiem/pull/6) | 18 recursos en `scripts/enemies/data/` con `validate()`, docs §6 sincronizadas y test headless `ENEMY_DATA_TESTS_OK`. |
| F1-02 ✅ | 2026-12-05 | [#7](https://github.com/misoronfox/Fenix-Requiem/pull/7) | `EnemyBase` (HP, knockback, superarmadura, señales, grupos, barra) + 5 arquetipos en `scripts/enemies/archetypes/`; test `ENEMY_BASE_TESTS_OK`. |
| F1-03 ✅ | 2026-12-05 | [#8](https://github.com/misoronfox/Fenix-Requiem/pull/8) | `Hitbox`/`Hurtbox` con capas por equipo, deduplicación y `Team` en `CollisionLayers`; test `COMBAT_HITBOX_TESTS_OK`. |
| F1-04 ✅ | 2026-12-05 | [#9](https://github.com/misoronfox/Fenix-Requiem/pull/9) | `Telegraph` con 5 formas, orientación, duración y pulso de beat; test `TELEGRAPH_TESTS_OK`. |
| F1-05 ✅ | 2026-12-05 | [#10](https://github.com/misoronfox/Fenix-Requiem/pull/10) | `AttackBase` (WINDUP→ACTIVE→RECOVER en beats) + `MeleeArcAttack`, `SlamAttack`, `LineAttack`; cooldown/interrupción en `EnemyBase`; test `ATTACK_TESTS_OK`. |
| F1-06 ✅ | 2026-12-05 | [#11](https://github.com/misoronfox/Fenix-Requiem/pull/11) | `Projectile` (LINEAR/SINE/HOMING/ARC), `ProjectilePool` y `ProjectileAttack` con dispersión; test `PROJECTILE_TESTS_OK`. |
| F1-07 ✅ | 2026-12-05 | [#12](https://github.com/misoronfox/Fenix-Requiem/pull/12) | `DashAttack`, `ComboAttack`, `TeleportAttack` y `AttackFactory`; test `ADVANCED_ATTACK_TESTS_OK`. |
| F1-08 ✅ | 2026-12-05 | [#13](https://github.com/misoronfox/Fenix-Requiem/pull/13) | `StatusEffect` (SLOW/PULL/DISORIENT/POISON/BURN) con stacks y adaptador en `player.gd`; test `STATUS_EFFECT_TESTS_OK`. |
| F1-09 ✅ | 2026-12-05 | [#14](https://github.com/misoronfox/Fenix-Requiem/pull/14) | `EnemyDatabase`/`EnemyFactory`, escenas base de arquetipos y `enemy_legend` en `level.gd`; test `ENEMY_DATABASE_TESTS_OK`. |
| F1-10 ✅ | 2026-12-05 | [#15](https://github.com/misoronfox/Fenix-Requiem/pull/15) | `BossEnemy` con fases, transiciones invulnerables y `max_repeats`; `MinibossEnemy`; `damage_multiplier` por fase; test `BOSS_TESTS_OK`. |
| F1-11 ✅ | 2026-12-05 | [#16](https://github.com/misoronfox/Fenix-Requiem/pull/16) | `RewardService` con echoes, desbloqueos, lore y one-shot; `EnemyBase` delega en él; test `REWARD_SERVICE_TESTS_OK`. |
| F1-12 ✅ | 2026-12-05 | [#17](https://github.com/misoronfox/Fenix-Requiem/pull/17) | `EnemyDebugOverlay` en la arena (F5/F6) y `EnemyValidator` + `validate_enemies.tscn`; tests `DEBUG_OVERLAY_TESTS_OK`, `ENEMY_VALIDATION_TESTS_OK`. |
| F1-13 ✅ | 2026-12-05 | [#18](https://github.com/misoronfox/Fenix-Requiem/pull/18) | Convenciones, mapa de archivos, guía “cómo añadir un enemigo” y definición de terminado en `ARQUITECTURA_ENEMIGOS.md`. |
| F2-01 ✅ | 2026-12-05 | [#19](https://github.com/misoronfox/Fenix-Requiem/pull/19) | 4 comunes del Acto I en `data/enemies/act_1/` + `catalog.tres`; runners de ataque en `scenes/attacks/`; test `ACT1_COMMONS_TESTS_OK`. |
| F2-02 ✅ | 2026-12-05 | [#20](https://github.com/misoronfox/Fenix-Requiem/pull/20) | `capataz_cadenas.tres` (Azote con PULL + Golpe de Grillete) y recompensa `detonation`; test `CAPATAZ_TESTS_OK`. |
| F2-03 ✅ | 2026-12-05 | [#21](https://github.com/misoronfox/Fenix-Requiem/pull/21) | `krampus.tres` con dos fases, dash + línea y recompensa `tactical_headphones`; test `KRAMPUS_TESTS_OK`. |
| F2-04 ✅ | 2026-12-05 | [#22](https://github.com/misoronfox/Fenix-Requiem/pull/22) | `scenes/debug/act1_arena.tscn` con rondas comunes → Capataz → Krampus, catálogo cargado y overlay; test `ACT1_ARENA_TESTS_OK`. |
| F2-05 ✅ | 2026-12-05 | [#23](https://github.com/misoronfox/Fenix-Requiem/pull/23) | Revisión de reutilización del Acto I: cero scripts por enemigo y veredicto GO para escalar; `REVISION_REUTILIZACION_F2.md`. |
| F3-01 ✅ | 2026-12-05 | [#24](https://github.com/misoronfox/Fenix-Requiem/pull/24) | 4 comunes del Acto II en `data/enemies/act_2/` (proyectil senoidal, dash, DISORIENT y sismo); test `ACT2_COMMONS_TESTS_OK`. |
| F3-02 ✅ | 2026-12-05 | [#25](https://github.com/misoronfox/Fenix-Requiem/pull/25) | 4 comunes del Acto III en `data/enemies/act_3/` (combo, BURN, vuelo y sismo); test `ACT3_COMMONS_TESTS_OK`. |
| F3-03 ✅ | 2026-12-05 | [#26](https://github.com/misoronfox/Fenix-Requiem/pull/26) | 4 comunes del Acto IV en `data/enemies/act_4/` (POISON, SLOW, vuelo y arco pesado); test `ACT4_COMMONS_TESTS_OK`. |
| F3-04 ✅ | 2026-12-05 | [#27](https://github.com/misoronfox/Fenix-Requiem/pull/27) | 4 comunes del Acto V en `data/enemies/act_5/` (BURN, combo con remate pesado, espectro y sismo); test `ACT5_COMMONS_TESTS_OK`. |
| F3-05 ✅ | 2026-12-05 | [#28](https://github.com/misoronfox/Fenix-Requiem/pull/28) | 4 comunes del Acto VI en `data/enemies/act_6/` (siluetas espectrales, DISORIENT y sismo); test `ACT6_COMMONS_TESTS_OK`. |
| F3-06 ✅ | 2026-12-05 | [#29](https://github.com/misoronfox/Fenix-Requiem/pull/29) | Pase de variedad por acto (`VARIEDAD_POR_ACTO.md`), ajustes de arquetipo en Actos I/V/VI y catálogo externo (`rebuild_catalog.tscn`). |
| F4-01 ✅ | 2026-12-05 | [#30](https://github.com/misoronfox/Fenix-Requiem/pull/30) | Minijefe Profeta Sumergido (`profeta_sumergido.tres`, Acto II) con Marea (`SLOW` 30 %) y Azote de Tentáculos (`SlamAttack`); test `PROFETA_TESTS_OK`. |
| F4-02 ✅ | 2026-12-05 | [#31](https://github.com/misoronfox/Fenix-Requiem/pull/31) | Minijefe Heraldo de la Abominación (`heraldo_abominacion.tres`, Acto III) con Tajo de Carnicero y Embestida de la Brecha; test `HERALDO_TESTS_OK`. |
| F4-03 ✅ | 2026-12-05 | [#32](https://github.com/misoronfox/Fenix-Requiem/pull/32) | Minijefe El Alguacil Pestilente (`alguacil_pestilente.tres`, Acto IV) con Segada de Alabarda y Estocada de Miasma (`POISON`); test `ALGUACIL_TESTS_OK`. |
| F4-04 ✅ | 2026-12-05 | [#33](https://github.com/misoronfox/Fenix-Requiem/pull/33) | Minijefe El Carcelero de los Condenados (`carcelero_condenados.tres`, Acto V) con Segadora y Liberación de Almas (`DISORIENT`); test `CARCELERO_TESTS_OK`. |
| F4-05 ✅ | 2026-12-05 | [#34](https://github.com/misoronfox/Fenix-Requiem/pull/34) | Minijefe Eco del Fénix Caído (`eco_fenix_caido.tres`, Acto VI) con Hoja Abisal, Embate de Ceniza (`BURN`) y cierre `LORE`; test `ECO_FENIX_TESTS_OK`. |
| F5-01 ✅ | 2026-12-05 | [#35](https://github.com/misoronfox/Fenix-Requiem/pull/35) | Jefe Cthulhu (`cthulhu.tres`, Acto II, 2 fases) con Singularidad (`PULL`), Aplastamiento y `propulsor_boots`; test `CTHULHU_TESTS_OK`. |
| F5-02 ✅ | 2026-12-05 | [#36](https://github.com/misoronfox/Fenix-Requiem/pull/36) | Jefe Tifón (`tifon.tres`, Acto III, 2 fases) con Aliento (`BURN`), Cataclismo (`ComboAttack`) y `resonant_dagger`; test `TIFON_TESTS_OK`. |
| F5-03 ✅ | 2026-12-05 | [#37](https://github.com/misoronfox/Fenix-Requiem/pull/37) | Jefe Pazuzu (`pazuzu.tres`, Acto IV, 2 fases) con Vendaval (`POISON`), Juicio y `fireproof_bracers`; test `PAZUZU_TESTS_OK`. |
| F5-04 ✅ | 2026-12-05 | [#38](https://github.com/misoronfox/Fenix-Requiem/pull/38) | Jefe LuzBell (`luzbell.tres`, Acto V, 3 fases, 4 ataques) con progreso al Acto VI; test `LUZBELL_TESTS_OK`. |
| F5-05 ✅ | 2026-12-05 | [#39](https://github.com/misoronfox/Fenix-Requiem/pull/39) | Jefe final Randall Flagg (`randall_flagg.tres`, Acto VI, 3 fases, 36/36 enemigos en catálogo); test `RANDALL_TESTS_OK`. |
| F6-01 ✅ | 2026-12-05 | [#40](https://github.com/misoronfox/Fenix-Requiem/pull/40) | Tabla de balance por acto (`BALANCE_ENEMIGOS.md`) y auditoría automática de 36 enemigos; test `BALANCE_TESTS_OK`. |
| F6-02 ✅ | 2026-12-05 | [#41](https://github.com/misoronfox/Fenix-Requiem/pull/41) | Prueba de estrés con 32 enemigos + 16 proyectiles en pool (`REPORTE_RENDIMIENTO.md`); test `PERF_STRESS_OK`. |
| F6-03 ✅ | 2026-12-05 | [#42](https://github.com/misoronfox/Fenix-Requiem/pull/42) | Telegrafía por forma además de color y opción `GameState.reduced_flash` en `Telegraph`; test `ACCESSIBILITY_TESTS_OK`. |
| F6-04 ✅ | 2026-12-05 | [#43](https://github.com/misoronfox/Fenix-Requiem/pull/43) | QA completa (`QA_ENEMIGOS.md`, 37/37 pruebas headless OK) y runner `tools/run_all_tests.ps1` con timeout. |
| F6-05 ✅ | 2026-12-05 | [#44](https://github.com/misoronfox/Fenix-Requiem/pull/44) | Documentación final (`PLAN_ENEMIGOS.md` v2.0, `ARQUITECTURA_ENEMIGOS.md` v2.0, 36/36 enemigos marcados). |

### Fase 0 — Preparación (antes de tocar enemigos)

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F0-01 ✅ | Auditar y congelar contratos con jugador, `Conductor`, `GameState`, `HUD` y `level.gd`. Documentar qué se puede cambiar y qué no. | — | S | Sección de contratos aprobada |
| F0-02 ✅ | Crear una copia de seguridad del proyecto y una escena de arena de pruebas. | F0-01 | S | `scenes/debug/enemy_arena.tscn` |
| F0-03 ✅ | Definir las capas de colisión (mundo, jugador, enemigo, hitbox de jugador, hitbox de enemigo, proyectiles, pickups). | F0-01 | S | `project.godot` + tabla de capas |
| F0-04 ✅ | Registrar las decisiones de diseño confirmadas y actualizar la tabla de progresión/catálogo. | — | S | Catálogo alineado |

### Fase 1 — Núcleo reutilizable

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F1-01 ✅ | Crear recursos: `EnemyDefinition`, `AttackDefinition` y subclases, `BossPhase`, `TelegraphDefinition`, `HitboxDefinition`, `ProjectileDefinition`, `StatusEffectDefinition`, `RewardDefinition`, `EnemyVisualProfile`, `EnemyCatalog`. | F0-01 | M | `scripts/enemies/data/*.gd` |
| F1-02 ✅ | Implementar `EnemyBase`: ciclo de vida, HP, estados, beat, knockback, flash, muerte, señales y dibujo de barra. | F1-01 | L | `scripts/enemies/enemy_base.gd` |
| F1-03 ✅ | Implementar hitboxes/hurtboxes y capas de colisión; adaptar la firma `hit()` sin romper al jugador. | F1-02 | M | `scripts/combat/hitbox.gd`, `hurtbox.gd` |
| F1-04 ✅ | Implementar `Telegraph` data-driven: arco, rectángulo, círculo, cono y línea; pulso con el beat. | F1-02 | M | `scripts/fx/telegraph.gd` |
| F1-05 ✅ | Implementar `AttackBase`, `MeleeArcAttack`, `SlamAttack` y `LineAttack`. | F1-03, F1-04 | L | `scripts/enemies/attacks/*.gd` |
| F1-06 ✅ | Implementar `Projectile` y `ProjectileAttack`, con pool y limpieza por lifetime/impacto/salida. | F1-03 | L | `scripts/combat/projectile.gd` |
| F1-07 ✅ | Implementar `DashAttack`, `ComboAttack` y `TeleportAttack`. | F1-05 | L | `scripts/enemies/attacks/*.gd` |
| F1-08 ✅ | Implementar estados alterados (slow, poison, disorient, pull, burn) y adaptador opcional para el jugador. | F1-03 | M | `scripts/combat/status_effect.gd` |
| F1-09 ✅ | Implementar `EnemyDatabase`, `EnemyFactory` y la leyenda de spawns en `level.gd`. | F1-01 | M | `scripts/enemies/enemy_database.gd` |
| F1-10 ✅ | Implementar `BossEnemy` y `MinibossEnemy`: fases, selector de ataques, barra de jefe y transiciones. | F1-02, F1-05 | L | `scripts/enemies/boss_enemy.gd` |
| F1-11 ✅ | Implementar recompensas y desbloqueos por enemigo (echoes, habilidades, lore). | F1-09 | M | `scripts/enemies/reward_service.gd` |
| F1-12 ✅ | Crear overlay de depuración y script de validación del catálogo. | F1-02 | M | `scenes/debug/*`, `tests/validate_enemies.gd` |
| F1-13 ✅ | Documentar convenciones, contratos y "cómo añadir un enemigo". | F1-01 | S | `docs/ARQUITECTURA_ENEMIGOS.md` |

### Fase 2 — Vertical slice del Acto I

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F2-01 ✅ | Implementar los 4 comunes del Acto I (`E1-01` a `E1-04`). | F1-05, F1-06, F1-09 | M | 4 `.tres` + pruebas |
| F2-02 ✅ | Implementar al minijefe Capataz de las Cadenas (`E1-M1`). | F1-10, F2-01 | L | Minijefe + recompensa |
| F2-03 ✅ | Implementar a Krampus (`E1-B1`) con 2 fases. | F1-10, F2-01 | L | Jefe + recompensa |
| F2-04 ✅ | Montar una arena de Acto I y ajustar dificultad, telegrafía y ventanas. | F2-01..03 | M | Nivel jugable |
| F2-05 ✅ | Revisión de arquitectura: ¿algún enemigo necesitó código duplicado? Corregir antes de escalar. | F2-04 | S | Checklist de reutilización |

### Fase 3 — Comunes de los Actos II–VI

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F3-01 ✅ | Acto II: `E2-01` a `E2-04`. | F2-05 | M | 4 enemigos |
| F3-02 ✅ | Acto III: `E3-01` a `E3-04`. | F2-05 | M | 4 enemigos |
| F3-03 ✅ | Acto IV: `E4-01` a `E4-04`. | F2-05 | M | 4 enemigos |
| F3-04 ✅ | Acto V: `E5-01` a `E5-04`. | F2-05 | M | 4 enemigos |
| F3-05 ✅ | Acto VI: `E6-01` a `E6-04`. | F2-05 | M | 4 enemigos |
| F3-06 ✅ | Pase de variedad: asegurar que cada acto tenga al menos un cuerpo a cuerpo rápido, uno pesado, uno a distancia y uno volador o embestidor. | F3-01..05 | S | Tabla de roles por acto |

### Fase 4 — Minijefes restantes

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F4-01 ✅ | Profeta Sumergido (`E2-M1`). | F3-01 | L | Minijefe |
| F4-02 ✅ | Heraldo de la Abominación (`E3-M1`). | F3-02 | L | Minijefe |
| F4-03 ✅ | El Alguacil Pestilente (`E4-M1`). | F3-03 | L | Minijefe |
| F4-04 ✅ | El Carcelero de los Condenados (`E5-M1`). | F3-04 | L | Minijefe |
| F4-05 ✅ | Eco del Fénix Caído (`E6-M1`). | F3-05 | L | Minijefe + lore |

### Fase 5 — Jefes restantes

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F5-01 ✅ | Cthulhu (`E2-B1`). | F3-01, F1-10 | L | Jefe |
| F5-02 ✅ | Tifón (`E3-B1`). | F3-02, F1-10 | L | Jefe |
| F5-03 ✅ | Pazuzu (`E4-B1`). | F3-03, F1-10 | L | Jefe |
| F5-04 ✅ | LuzBell (`E5-B1`). | F3-04, F1-10 | L | Jefe |
| F5-05 ✅ | Randall Flagg (`E6-B1`). | F3-05, F1-10 | L | Jefe final |

### Fase 6 — Cierre

| ID | Tarea | Depende | Complejidad | Salida |
|---|---|---|---|---|
| F6-01 ✅ | Balance por acto: daño, HP, densidad, ventanas de castigo. | F2..F5 | M | Tabla de tuning |
| F6-02 ✅ | Rendimiento: 30+ enemigos, proyectiles y VFX a 60 FPS. | F2..F5 | M | Reporte de perfilado |
| F6-03 ✅ | Accesibilidad: telegrafía por forma además de color, opción de reducir destellos. | F1-04 | S | Ajustes |
| F6-04 ✅ | QA completa con las plantillas de la sección 9. | F2..F5 | L | Checklist firmado |
| F6-05 ✅ | Documentación final y catálogo actualizado. | F6-04 | S | Docs al día |

---

## 7. Catálogo completo de enemigos

### Acto I — Puerto / Torre

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E1-01 | Diablillo de Cenizas | Común | `ChargerEnemy` | Varetazo de Abedul | Echoes |
| E1-02 | Espectro de la Opulencia | Común | `MeleeEnemy` | Segada de Cadenas | Echoes |
| E1-03 | Flagelante de Escarcha | Común | `RangedEnemy` | Latigazo Glacial | Echoes |
| E1-04 | Verdugo de la Torre | Común | `HeavyEnemy` | Tajo de Ejecución | Echoes |
| E1-M1 | El Capataz de las Cadenas | Minijefe | `MinibossEnemy` | Azote de Eslabones · Golpe de Grillete | `detonation` (Detonación Fénix) |
| E1-B1 | Krampus | Jefe | `BossEnemy` | Zarpazo del Krampen · Sentencia de la Estrella del Alba | `tactical_headphones` (Audífonos Tácticos) |

**IDs técnicos del Acto I (F2-01..F2-04):** `diablillo_cenizas`, `espectro_opulencia`, `flagelante_escarcha`, `verdugo_torre`, `capataz_cadenas`, `krampus`. Viven en `data/enemies/act_1/` y se indexan desde `data/enemies/catalog.tres`. La vertical slice jugable está en `scenes/debug/act1_arena.tscn`.

### Acto II — Abismo

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E2-01 | Mini Cthulhu | Común | `RangedEnemy` | Burbuja Abisal | Echoes |
| E2-02 | Acechador de las Fosas | Común | `ChargerEnemy` | Zarpazo de las Profundidades | Echoes |
| E2-03 | Oráculo del Abismo | Común | `RangedEnemy` | Pulso Coralino | Echoes |
| E2-04 | Leviatán de Fango | Común | `HeavyEnemy` | Fauces del Pantano | Echoes |
| E2-M1 | Profeta Sumergido | Minijefe | `MinibossEnemy` | Marea de la Concha Abisal · Azote de Tentáculos | Echoes / mejora (TBD) |
| E2-B1 | Cthulhu | Jefe | `BossEnemy` | Singularidad del Abismo · Aplastamiento del Antiguo | `propulsor_boots` (Botas con Propulsores) |

**IDs técnicos del Acto II (F3-01):** `mini_cthulhu`, `acechador_fosas`, `oraculo_abismo`, `leviatan_fango` en `data/enemies/act_2/`.

### Acto III — Brecha Volcánica

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E3-01 | Cría de Escoria | Común | `MeleeEnemy` | Latigazo de Magma + Zarpa Ígnea | Echoes |
| E3-02 | Acólito de la Brecha | Común | `RangedEnemy` | Orbe de la Brecha | Echoes |
| E3-03 | Centinela de Cenizas | Común | `FlyingEnemy` | Picada Incandescente | Echoes |
| E3-04 | Coloso de Basalto | Común | `HeavyEnemy` | Mazazo Magmático | Echoes |
| E3-M1 | Heraldo de la Abominación | Minijefe | `MinibossEnemy` | Tajo de Carnicero Ardiente · Embestida de la Brecha | Echoes / mejora (TBD) |
| E3-B1 | Tifón | Jefe | `BossEnemy` | Aliento de la Brecha Volcánica · Cataclismo del Titán | `resonant_dagger` (Daga Resonante) |

**IDs técnicos del Acto III (F3-02):** `cria_escoria`, `acolito_brecha`, `centinela_cenizas`, `coloso_basalto` en `data/enemies/act_3/`.

### Acto IV — Plaga

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E4-01 | Zángano de la Plaga | Común | `FlyingEnemy` | Aguijón Purulento | Echoes |
| E4-02 | Escupe-Esporas | Común | `RangedEnemy` | Descarga Fúngica | Echoes |
| E4-03 | Asesino de la Niebla | Común | `MeleeEnemy` | Estocada Tóxica | Echoes |
| E4-04 | Portador de Inmundicia | Común | `HeavyEnemy` | Balanceo del Incensario Pestilente | Echoes |
| E4-M1 | El Alguacil Pestilente | Minijefe | `MinibossEnemy` | Segada de la Alabarda Corroída · Estocada de Miasma | Echoes / mejora (TBD) |
| E4-B1 | Pazuzu | Jefe | `BossEnemy` | Vendaval de Fiebre y Pestilencia · Juicio del Soberano Alado | `fireproof_bracers` (Brazaletes Ignífugos) |

**IDs técnicos del Acto IV (F3-03):** `zangano_plaga`, `escupe_esporas`, `asesino_niebla`, `portador_inmundicia` en `data/enemies/act_4/`.

### Acto V — Averno

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E5-01 | Sabueso de Magma | Común | `ChargerEnemy` | Embestida de Brasas | Echoes |
| E5-02 | Torturador Abrazador | Común | `MeleeEnemy` | Latigazo Ígneo + Maza de Púas | Echoes |
| E5-03 | Espectro de Ceniza | Común | `RangedEnemy` | Lamento de Brasas | Echoes |
| E5-04 | Golem de Basalto | Común | `HeavyEnemy` | Puño Sísmico de Magma | Echoes |
| E5-M1 | El Carcelero de los Condenados | Minijefe | `MinibossEnemy` | Tajo de la Segadora Infernal · Liberación de las Almas | Echoes / mejora (TBD) |
| E5-B1 | LuzBell | Jefe | `BossEnemy` | 4 ataques (ver ficha) | Progreso al Acto VI (TBD) |

**IDs técnicos del Acto V (F3-04):** `sabueso_magma`, `torturador_abrazador`, `espectro_ceniza`, `golem_basalto` en `data/enemies/act_5/`.

### Acto VI — Pesadilla / Randall Flagg

| ID | Nombre | Rol | Arquetipo | Ataques | Recompensa |
|---|---|---|---|---|---|
| E6-01 | Sombra de Pesadilla | Común | `ChargerEnemy` | Zarpazo Umbrío | Echoes |
| E6-02 | Espectro de la Tropa | Común | `MeleeEnemy` | Tajo de Espada Sombría | Echoes |
| E6-03 | Tejedor de Ilusiones | Común | `RangedEnemy` | Esfera de Pesadilla | Echoes |
| E6-04 | Mole de Ceniza y Ruina | Común | `HeavyEnemy` | Golpe de Puño Ruinoso | Echoes |
| E6-M1 | Eco del Fénix Caído | Minijefe | `MinibossEnemy` | Tajo de la Hoja Abisal Ardiente · Embate de Ceniza y Ascuas | Lore / mejora (TBD) |
| E6-B1 | Randall Flagg | Jefe final | `BossEnemy` | Tránsito y Portal · Golpe del Bastón · Terror Nocturno | Final del juego |

**IDs técnicos del Acto VI (F3-05):** `sombra_pesadilla`, `espectro_tropa`, `tejedor_ilusiones`, `mole_ceniza_ruina` en `data/enemies/act_6/`.

**Pase de variedad (F3-06):** el Diablillo y la Sombra pasan a `ChargerEnemy`, y el Espectro de Ceniza a `RangedEnemy`, para que cada acto cubra los cuatro roles. Ver [`VARIEDAD_POR_ACTO.md`](./VARIEDAD_POR_ACTO.md).

### 7.1 Checklist de progreso

Marcar a medida que cada enemigo cumpla la definición de terminado.

**Acto I**
- [x] `E1-01` Diablillo de Cenizas
- [x] `E1-02` Espectro de la Opulencia
- [x] `E1-03` Flagelante de Escarcha
- [x] `E1-04` Verdugo de la Torre
- [x] `E1-M1` El Capataz de las Cadenas
- [x] `E1-B1` Krampus

**Acto II**
- [x] `E2-01` Mini Cthulhu
- [x] `E2-02` Acechador de las Fosas
- [x] `E2-03` Oráculo del Abismo
- [x] `E2-04` Leviatán de Fango
- [x] `E2-M1` Profeta Sumergido
- [x] `E2-B1` Cthulhu

**Acto III**
- [x] `E3-01` Cría de Escoria
- [x] `E3-02` Acólito de la Brecha
- [x] `E3-03` Centinela de Cenizas
- [x] `E3-04` Coloso de Basalto
- [x] `E3-M1` Heraldo de la Abominación
- [x] `E3-B1` Tifón

**Acto IV**
- [x] `E4-01` Zángano de la Plaga
- [x] `E4-02` Escupe-Esporas
- [x] `E4-03` Asesino de la Niebla
- [x] `E4-04` Portador de Inmundicia
- [x] `E4-M1` El Alguacil Pestilente
- [x] `E4-B1` Pazuzu

**Acto V**
- [x] `E5-01` Sabueso de Magma
- [x] `E5-02` Torturador Abrazador
- [x] `E5-03` Espectro de Ceniza
- [x] `E5-04` Golem de Basalto
- [x] `E5-M1` El Carcelero de los Condenados
- [x] `E5-B1` LuzBell

**Acto VI**
- [x] `E6-01` Sombra de Pesadilla
- [x] `E6-02` Espectro de la Tropa
- [x] `E6-03` Tejedor de Ilusiones
- [x] `E6-04` Mole de Ceniza y Ruina
- [x] `E6-M1` Eco del Fénix Caído
- [x] `E6-B1` Randall Flagg

---

## 8. Tareas por enemigo

> **Cómo leer las fichas:** cada ficha tiene objetivo, procedimiento, criterio de aceptación y dependencias. Los valores de HP, daño y tiempos son **puntos de partida para el prototipo**, no balance final. Se ajustan en la fase de tuning. Las pruebas se apoyan en las plantillas de la sección 9.

### Acto I — Puerto / Torre

#### E1-01 · Diablillo de Cenizas

**Rol:** Común · `MeleeEnemy` · Acto I  
**Objetivo:** crear el enemigo de inicio que enseña a leer un ataque corto, esquivarlo y castigar la recuperación, sin generar presión excesiva.

**Procedimiento:**

1. Crear `data/enemies/act1/diablillo_cenizas.tres` con HP 30, velocidad de patrulla 45, persecución 70, rango de ataque 30, recompensa 8 echoes y `behavior_scene = melee_enemy.tscn`.
2. Crear `data/attacks/act1/varetazo_abedul.tres` como `MeleeArcAttackDefinition`: daño 6, knockback 60, `windup_beats = 0.5`, `active_beats = 0.25`, `recover_beats = 1.5`, arco 50°, alcance 30.
3. Configurar el *telegraph* como arco frontal corto, color ceniza (`#d8cfc0`), con una chispa en la punta de la vara y pulso sincronizado al beat.
4. Ajustar la IA: patrulla 48 px alrededor del punto de origen; persigue si el jugador está a menos de 90 px; se detiene a 20 px; no ataca en dos beats consecutivos.
5. Añadir *hit flash*, barra de vida, sonido de vara y pequeña ráfaga de ceniza al impactar.
6. Aplicar `QA-MELEE` en la arena con 3 diablillos simultáneos.

**Aceptación:** el ataque se telegrafía al menos 0.5 beat antes del golpe; se puede esquivar y castigar en la recuperación; no hay daño fuera de la ventana activa; la muerte otorga echoes una sola vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E1-02 · Espectro de la Opulencia

**Rol:** Común · `MeleeEnemy` · Acto I  
**Objetivo:** introducir un cuerpo a cuerpo de alcance medio con un barrido ancho que castiga las entradas frontales descuidadas.

**Procedimiento:**

1. Definición: HP 45, velocidad 40, rango 55, recompensa 12 echoes.
2. Ataque `segada_cadenas.tres`: `MeleeArcAttackDefinition`, daño 10, knockback 120, windup 1 beat, active 0.4, recover 2, arco 120°, alcance 55.
3. *Telegraph*: destello dorado en las cadenas y arco amplio a media altura; color `#d4af37`. El aviso debe verse desde ambos lados del espectro.
4. IA: se acerca hasta 45 px, hace *strafe* corto y ataca; tras el barrido queda con la guadaña baja y vulnerable.
5. Añadir estela espectral y sonido metálico; la muerte deja una pequeña ceniza dorada.
6. Aplicar `QA-MELEE`.

**Aceptación:** el arco ancho se lee y se evita retrocediendo, con dash o pasando por detrás; la recuperación permite al menos un golpe ligero; no se solapa con otro espectro de forma injusta.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E1-03 · Flagelante de Escarcha

**Rol:** Común · `RangedEnemy` · Acto I  
**Objetivo:** enseñar a gestionar la distancia media con un látigo lineal rápido que aplica ralentización.

**Procedimiento:**

1. Definición: HP 35, velocidad 35, rango preferido 90–150, recompensa 10 echoes.
2. Ataque `latigazo_glacial.tres`: `LineAttackDefinition`, longitud 150, ancho 12, daño 8, knockback 60, windup 0.75, active 0.25, recover 1.5, estado `slow` 40 % durante 1.5 s.
3. *Telegraph*: línea recta azul pálido (`#9fd8ff`) con cristales de escarcha; el aviso debe marcar exactamente la franja del látigo.
4. IA: retrocede si el jugador está a menos de 70 px; hace *strafe*; ataca si está entre 80 y 150 px; tras el latigazo recoge el arma y queda vulnerable.
5. VFX: ráfaga de cristales al impactar; el estado `slow` debe ser visible en el jugador sin depender solo del color.
6. Aplicar `QA-RANGED`.

**Aceptación:** el látigo no se dispara si el jugador está fuera de rango; la línea se telegrafía antes del daño; el `slow` se aplica una vez por impacto y no se acumula sin límite; la recuperación permite acercarse.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-08, F1-09.

#### E1-04 · Verdugo de la Torre

**Rol:** Común · `HeavyEnemy` · Acto I  
**Objetivo:** introducir un enemigo pesado, lento y castigador, con superarmadura parcial y una ventana de castigo clara tras el hachazo.

**Procedimiento:**

1. Definición: HP 80, velocidad 30, rango 45, recompensa 18 echoes, `stagger_resistance = 0.6`.
2. Ataque `tajo_ejecucion.tres`: `SlamAttackDefinition`, daño 18, knockback 220, windup 1.5, active 0.3, recover 2.5, área frontal 40 × 50 px.
3. *Telegraph*: destello metálico rojizo y rectángulo vertical en el suelo; color `#ff6b4a`. Debe verse el arma alzarse por encima de la cabeza.
4. IA: persecución lenta; no se detiene por golpes ligeros durante el windup; un golpe pesado lo interrumpe y lo pasa a `STAGGER`; tras el impacto tarda en levantar el arma.
5. Añadir temblor de cámara leve y polvo al impactar; barra de vida más grande.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el windup es largo y legible; los golpes ligeros no cancelan el ataque; el golpe pesado sí lo interrumpe; la recuperación es de al menos 2.5 beats; el daño y el empuje no matan de un golpe en el Acto I.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E1-M1 · El Capataz de las Cadenas

**Rol:** Minijefe · `MinibossEnemy` · Acto I  
**Objetivo:** primer examen de lectura de rango y *timing*; al vencerlo se desbloquea Detonación Fénix (la señal de desbloqueo la consume el sistema del jugador).

**Procedimiento:**

1. Definición: HP 300, velocidad 40, arena de 320 px, recompensa `detonation`, barra de minijefe.
2. Ataque 1 `azote_eslabones.tres`: `LineAttackDefinition` con longitud 180, ancho 18, daño 12, knockback 80, `pull_force = 120`, windup 1, active 0.3, recover 2. *Telegraph*: línea horizontal con brillo metálico; al impactar, la cadena arrastra al jugador hacia el capataz.
3. Ataque 2 `golpe_grillete.tres`: `SlamAttackDefinition` con radio 60, daño 20, knockback 260, windup 1.25, active 0.25, recover 2.25. *Telegraph*: semicírculo rojo intenso en el suelo.
4. Selector: si el jugador está a más de 100 px, prioriza el azote; si está a menos de 70 px, prioriza el martillazo; cooldown global de 1.5 beats; no repetir el mismo ataque más de una vez seguida.
5. Montar una arena cerrada con puerta; bloquear la salida hasta la muerte; mostrar barra de minijefe; al morir, emitir la recompensa una sola vez y abrir la puerta.
6. Aplicar `QA-MINIBOSS`.

**Aceptación:** ambos ataques se usan según la distancia; el azote no produce un bucle de arrastre infinito; el martillazo tiene una recuperación clara; la recompensa se concede una sola vez; no hay softlock si el jugador muere.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-08, F1-09, F1-10, F1-11.

#### E1-B1 · Krampus

**Rol:** Jefe · `BossEnemy` · Acto I  
**Objetivo:** jefe de cierre del Acto I que combina presión a distancia y un salto de área, con dos fases y una recompensa de progresión.

**Procedimiento:**

1. Definición: HP 600, velocidad 50, arena de 480 px, dos fases (100–50 % y <50 %), recompensa `tactical_headphones`, barra de jefe.
2. Ataque 1 `zarpazo_krampen.tres`: `DashAttackDefinition` + `SlamAttackDefinition`. Windup 1 beat con rugido y garras carmesí; salto de 0.75 beat; impacto en área de 56 px; daño 22; knockback 240; recover 2 beats agachado con la garra clavada.
3. Ataque 2 `sentencia_estrella_alba.tres`: `ProjectileAttackDefinition`/`LineAttackDefinition` con cadena. Windup 1.5; la estrella recorre 320 px; daño 16; knockback 180; recover 2.5 mientras recoge la cadena.
4. Selector: a más de 140 px usa la estrella; a menos de 90 px usa el salto; cooldown de 2 beats; no repetir el mismo ataque más de dos veces seguidas.
5. Fase 2 al 50 %: velocidad +15 %, cooldown −0.5 beat, telegrafía más intensa; no añadir ataques nuevos para no romper el alcance del Acto I.
6. Añadir introducción con rugido, barra de jefe, muerte con recompensa y transición musical. Aplicar `QA-BOSS`.

**Aceptación:** ambos ataques son legibles y esquivables; la fase 2 se activa exactamente al 50 %; la transición es invulnerable y visible; la recompensa se concede una vez; no hay softlock ni daño inevitable al reaparecer.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-09, F1-10, F1-11.

---

### Acto II — Abismo

#### E2-01 · Mini Cthulhu

**Rol:** Común · `RangedEnemy` · Acto II  
**Objetivo:** enemigo flotante básico que obliga a moverse en horizontal mientras se gestionan otros enemigos.

**Procedimiento:**

1. Definición: HP 28, velocidad 30, flotante, rango preferido 100–180, recompensa 8 echoes.
2. Ataque `burbuja_abisal.tres`: `ProjectileAttackDefinition` con velocidad 70, trayectoria senoidal suave (amplitud 8), daño 6, knockback 0, lifetime 4 s, windup 0.75, recover 1.5.
3. *Telegraph*: brillo verde-violáceo en la boca y burbuja visible antes de salir; color `#7fe0c3`.
4. IA: flota a altura fija, hace *strafe* y mantiene distancia; no dispara si el jugador está a menos de 70 px.
5. VFX: salpicadura abisal al impactar; la burbuja debe ser visible y lenta.
6. Aplicar `QA-RANGED`.

**Aceptación:** la burbuja se ve y se esquiva; no aparece encima del jugador; se limpia al impactar, al expirar o al salir de pantalla; la recuperación permite acercarse.  
**Depende de:** F1-02, F1-03, F1-04, F1-06, F1-09.

#### E2-02 · Acechador de las Fosas

**Rol:** Común · `ChargerEnemy` · Acto II  
**Objetivo:** introducir una embestida corta con zarpazo que castiga la duda a media distancia.

**Procedimiento:**

1. Definición: HP 55, velocidad 60, rango 70, recompensa 12 echoes.
2. Ataque `zarpazo_profundidades.tres`: `DashAttackDefinition` con dash de 120 px, daño 12, knockback 140, windup 0.75, active 0.3, recover 1.5.
3. *Telegraph*: ojos amarillos, puntas rojas de las garras y gotas de agua abisal; color `#ffd23f`. La dirección se fija al iniciar el windup.
4. IA: merodea a media distancia; alineado con el jugador, se agazapa y embiste; tras el zarpazo queda inclinado hacia adelante.
5. Añadir salpicadura de agua y sonido de garra.
6. Aplicar `QA-CHARGER`.

**Aceptación:** la embestida no cambia de dirección a mitad; se detiene en paredes y límites de arena; el hitbox solo está activo durante el dash; la recuperación permite castigar el flanco.  
**Depende de:** F1-02, F1-03, F1-04, F1-07, F1-09.

#### E2-03 · Oráculo del Abismo

**Rol:** Común · `RangedEnemy` · Acto II  
**Objetivo:** caster de abanico frontal que castiga quedarse en la línea de visión y aplica desorientación breve.

**Procedimiento:**

1. Definición: HP 40, velocidad 30, rango preferido 90–160, recompensa 12 echoes.
2. Ataque `pulso_coralino.tres`: `LineAttackDefinition`/cono con longitud 120, ancho 30, daño 10, knockback 80, windup 1, active 0.3, recover 1.75, estado `disorient` 1.5 s.
3. *Telegraph*: núcleo turquesa del báculo y ojos iluminados; color `#4ff0ff`; la forma debe ser un abanico estrecho, no una línea fina.
4. IA: mantiene distancia, hace *strafe* y busca línea de tiro; si el jugador se acerca demasiado, retrocede.
5. VFX: destello acuoso y onda mística; la desorientación debe notarse sin marear.
6. Aplicar `QA-RANGED`.

**Aceptación:** el abanico se telegrafía y se evita moviéndose a un costado; no atraviesa paredes; la desorientación dura lo indicado y no se acumula; la recuperación es castigable.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-08, F1-09.

#### E2-04 · Leviatán de Fango

**Rol:** Común · `HeavyEnemy` · Acto II  
**Objetivo:** unidad pesada de mordisco que enseña a no intercambiar golpes de frente sin medir el tiempo.

**Procedimiento:**

1. Definición: HP 100, velocidad 28, rango 50, recompensa 20 echoes, `stagger_resistance = 0.7`.
2. Ataque `fauces_pantano.tres`: `MeleeArcAttackDefinition`/`SlamAttackDefinition` con arco 90°, alcance 55, daño 20, knockback 220, windup 1.5, active 0.3, recover 2.5.
3. *Telegraph*: ojos amarillos, goteo de fango y arco frontal ancho; color `#8a6a3f`.
4. IA: avanza lento; abre las fauces y se lanza ligeramente hacia adelante; tras cerrar las fauces contra el suelo queda encorvado.
5. VFX: salpicadura de barro y onda de impacto; barra de vida grande.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el windup es claramente más largo que el de un común rápido; el golpe se evita a un costado o por detrás; la recuperación es de al menos 2.5 beats; el empuje no expulsa al jugador de la arena.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E2-M1 · Profeta Sumergido

**Rol:** Minijefe · `MinibossEnemy` · Acto II  
**Objetivo:** minijefe de control de espacio que alterna una onda a distancia y un azote de tentáculos de área cercana.

**Procedimiento:**

1. Definición: HP 350, velocidad 35, arena de 360 px, recompensa de echoes/mejora (TBD), barra de minijefe.
2. Ataque 1 `marea_concha.tres`: `ProjectileAttackDefinition` de onda ancha, velocidad 90, ancho 40, daño 14, knockback 100, `slow` 30 %, windup 1, active 0.5, recover 1.75.
3. Ataque 2 `azote_tentaculos.tres`: `MeleeArcAttackDefinition`/`SlamAttackDefinition` con radio 65, daño 18, knockback 200, windup 1.25, active 0.3, recover 2.
4. Selector: a más de 110 px usa la marea; a menos de 80 px usa los tentáculos; cooldown de 1.5 beats; no repetir más de dos veces.
5. Montar arena con agua y puerta; barra de minijefe; al morir, abrir la salida.
6. Aplicar `QA-MINIBOSS`.

**Aceptación:** la onda y el azote se distinguen por forma y color; ambos se usan según la distancia; el azote no atrapa al jugador contra una pared sin salida; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-08, F1-10, F1-11.

#### E2-B1 · Cthulhu

**Rol:** Jefe · `BossEnemy` · Acto II  
**Objetivo:** jefe de control de espacio con un proyectil-vórtice lento y un golpe pesado de garra/ala, con dos fases.

**Procedimiento:**

1. Definición: HP 750, velocidad 45, arena de 520 px, dos fases (100–50 %, <50 %), recompensa `propulsor_boots`, barra de jefe.
2. Ataque 1 `singularidad_abismo.tres`: `ProjectileAttackDefinition` de orbe grande y lento, velocidad 80, radio 20, daño 18, knockback 160, `pull_force = 60`, windup 1.5, active 0.5, recover 2. *Telegraph*: pulso violeta en el pecho, ojos y mano.
3. Ataque 2 `aplastamiento_antiguo.tres`: `SlamAttackDefinition` + onda de alas, radio 70, daño 24, knockback 280, windup 1.5, active 0.35, recover 2.5.
4. Selector: a más de 130 px usa la singularidad; a menos de 90 px usa el aplastamiento; cooldown de 2 beats.
5. Fase 2 al 50 %: la singularidad se duplica o acelera ligeramente; las alas brillan; la telegrafía se intensifica. No añadir un tercer ataque.
6. Añadir introducción, barra de jefe, muerte y recompensa. Aplicar `QA-BOSS`.

**Aceptación:** el vórtice se ve y se esquiva; el `pull` no impide moverse; el golpe de área tiene recuperación clara; la fase 2 se activa al 50 %; no hay daño inevitable al cambiar de fase; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-08, F1-09, F1-10, F1-11.

---

### Acto III — Brecha Volcánica

#### E3-01 · Cría de Escoria

**Rol:** Común · `MeleeEnemy` · Acto III  
**Objetivo:** enemigo ágil de dos golpes que introduce combos cortos y castiga el exceso de confianza.

**Procedimiento:**

1. Definición: HP 40, velocidad 75, rango 40, recompensa 12 echoes.
2. Ataque `latigazo_magma.tres`: `ComboAttackDefinition` con dos pasos: coletazo en arco (daño 5, knockback 60) y zarpa (daño 7, knockback 100); windup 0.5, active 0.2 por paso, recover 1.25.
3. *Telegraph*: grietas de lava, ojos encendidos y llama en la cola; color `#ff7a1a`. El segundo golpe debe tener un aviso breve propio.
4. IA: se agazapa, salta corto hacia adelante y encadena cola + zarpa; tras el combo queda desequilibrada y expuesta.
5. VFX: chispas volcánicas; sonido de cola y garra.
6. Aplicar `QA-MELEE` con 3 crías para verificar que los combos no se solapan de forma injusta.

**Aceptación:** ambos golpes se leen; se puede esquivar el primero y salir del segundo; la recuperación tras el combo es castigable; no hay daño durante el windup ni después del recover.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-09.

#### E3-02 · Acólito de la Brecha

**Rol:** Común · `RangedEnemy` · Acto III  
**Objetivo:** caster de orbe rápido que presiona a los jugadores que se quedan a distancia sin ritmo.

**Procedimiento:**

1. Definición: HP 45, velocidad 35, rango preferido 100–180, recompensa 14 echoes.
2. Ataque `orbe_brecha.tres`: `ProjectileAttackDefinition` con velocidad 130, daño 12, knockback 100, windup 0.75, recover 1.5; el orbe deja una estela violeta.
3. *Telegraph*: chispas violetas en la mano y grietas de la túnica; color `#b26bff`.
4. IA: mantiene distancia, hace *strafe* y dispara; si el jugador se acerca, retrocede.
5. VFX: estallido ígneo-violáceo; el orbe debe distinguirse del de otros casters por color/forma.
6. Aplicar `QA-RANGED`.

**Aceptación:** el orbe es más rápido que la burbuja del Mini Cthulhu pero sigue siendo visible; no se dispara a quemarropa; la recuperación permite cerrar distancia.  
**Depende de:** F1-02, F1-03, F1-04, F1-06, F1-09.

#### E3-03 · Centinela de Cenizas

**Rol:** Común · `FlyingEnemy` · Acto III  
**Objetivo:** amenaza aérea que rompe la comodidad del combate terrestre con una picada diagonal.

**Procedimiento:**

1. Definición: HP 50, velocidad 70, altura de vuelo 60, rango de picada 140, recompensa 14 echoes.
2. Ataque `picada_incandescente.tres`: `DashAttackDefinition` diagonal, windup 1, dive 0.5, active 0.3, recover 1.5, daño 14, knockback 140.
3. *Telegraph*: alas y garras naranjas, estela de brasas; color `#ff9a3c`. La diagonal debe marcarse en el aire antes de caer.
4. IA: flota, circula y elige una picada cuando el jugador está debajo o a media distancia; tras la picada queda bajo un instante antes de volver a elevarse.
5. Añadir sombra proyectada en el suelo para indicar el punto de impacto.
6. Aplicar `QA-FLYING`.

**Aceptación:** la picada tiene una diagonal legible; el jugador puede golpearla cuando está baja; no se queda atascada en paredes ni fuera de la arena; vuelve a altura de vuelo tras la recuperación.  
**Depende de:** F1-02, F1-03, F1-04, F1-07, F1-09.

#### E3-04 · Coloso de Basalto

**Rol:** Común · `HeavyEnemy` · Acto III  
**Objetivo:** tanque de cuerpo a cuerpo con un mazazo sísmico que obliga a reposicionarse.

**Procedimiento:**

1. Definición: HP 130, velocidad 25, rango 55, recompensa 24 echoes, `stagger_resistance = 0.8`.
2. Ataque `mazazo_magmatico.tres`: `SlamAttackDefinition` con radio 65, onda sísmica corta, daño 24, knockback 260, windup 1.75, active 0.3, recover 2.5.
3. *Telegraph*: brillo volcánico del puño y grietas del cuerpo; color `#ff4d1a`; la zona de impacto debe verse en el suelo.
4. IA: avanza lento; alza el puño y golpea; tras hundirlo en el suelo tarda en despegarlo.
5. VFX: estallido de fuego y rocas; temblor de cámara leve.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el ataque es lento y legible; la onda sísmica no golpea fuera del área marcada; el coloso no cancela el windup con golpes ligeros; la recuperación es amplia.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E3-M1 · Heraldo de la Abominación

**Rol:** Minijefe · `MinibossEnemy` · Acto III  
**Objetivo:** minijefe de dos rangos que alterna un tajo pesado y una embestida taurina.

**Procedimiento:**

1. Definición: HP 450, velocidad 50, arena de 420 px, recompensa de echoes/mejora (TBD), barra de minijefe.
2. Ataque 1 `tajo_carnicero.tres`: `MeleeArcAttackDefinition` con arco 100°, alcance 65, daño 22, knockback 240, windup 1.25, active 0.3, recover 2.
3. Ataque 2 `embestida_brecha.tres`: `DashAttackDefinition` con dash 200, daño 18, knockback 220, windup 1, active 0.35, recover 2.
4. Selector: a menos de 80 px usa el tajo; a más de 120 px usa la embestida; cooldown de 1.5 beats; no repetir más de dos veces.
5. *Telegraph*: filo al rojo vivo y ojos ardientes para el tajo; cuernos encendidos y resoplido para la embestida. La embestida debe marcar la línea de carga.
6. Montar arena cerrada, barra de minijefe y recompensa. Aplicar `QA-MINIBOSS`.

**Aceptación:** ambos ataques se usan según la distancia; la embestida se detiene al final o contra una pared; el tajo tiene recuperación clara; no hay softlock; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-10, F1-11.

#### E3-B1 · Tifón

**Rol:** Jefe · `BossEnemy` · Acto III  
**Objetivo:** jefe dragón de fuego oscuro que combina un aliento de larga distancia y un combo de zarpa + cola a corta distancia.

**Procedimiento:**

1. Definición: HP 900, velocidad 50, arena de 560 px, dos fases (100–50 %, <50 %), recompensa `resonant_dagger`, barra de jefe.
2. Ataque 1 `aliento_brecha.tres`: `LineAttackDefinition`/cono largo, longitud 260, ancho 50, daño 20, knockback 180, windup 1.5, active 0.6, recover 2. *Telegraph*: vetas del pecho, fuego en las fauces y zarcillos violetas; la franja debe cubrir toda la zona de daño.
3. Ataque 2 `cataclismo_titan.tres`: `ComboAttackDefinition` con zarpa frontal (daño 22, knockback 220) y barrido de cola semicircular (daño 18, knockback 260); windup 1.25, active 0.3 + 0.4, recover 2.5.
4. Selector: a más de 150 px usa el aliento; a menos de 100 px usa el combo; cooldown de 2 beats; no repetir el mismo ataque más de dos veces.
5. Fase 2 al 50 %: el aliento barre ligeramente de lado a lado, el combo añade un tercer golpe de cola y la velocidad sube un 10 %. Mantener al menos una apertura limpia por ciclo.
6. Añadir introducción, barra de jefe, muerte y recompensa. Aplicar `QA-BOSS`.

**Aceptación:** el aliento se telegrafía y se evita saliendo de la franja; el combo se lee en dos tiempos y el segundo golpe se puede esquivar; la fase 2 no elimina todas las aperturas; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-09, F1-10, F1-11.

---

### Acto IV — Plaga

#### E4-01 · Zángano de la Plaga

**Rol:** Común · `FlyingEnemy` · Acto IV  
**Objetivo:** unidad voladora rápida que presiona el espacio aéreo y castiga los huecos entre enemigos.

**Procedimiento:**

1. Definición: HP 38, velocidad 80, altura de vuelo 45, recompensa 12 echoes.
2. Ataque `aguijon_purulento.tres`: `DashAttackDefinition` rápido, dash 160, daño 8, knockback 80, `poison` 1.5 s, windup 0.6, active 0.25, recover 1.25.
3. *Telegraph*: ojos facetados verdes y vapor; color `#9dff4f`; la trayectoria debe marcarse antes del impulso.
4. IA: vuela en zigzag, se alinea y embiste; tras la embestida frena batiendo las alas y queda vulnerable un instante.
5. VFX: salpicadura tóxica; el veneno debe ser visible sin depender solo del color.
6. Aplicar `QA-FLYING` con 2 zánganos para verificar legibilidad.

**Aceptación:** la embestida es rápida pero telegrafiada; no se solapa con otro zángano en el mismo carril sin aviso; el veneno se aplica una vez por impacto; la recuperación permite eliminarlo.  
**Depende de:** F1-02, F1-03, F1-04, F1-07, F1-08, F1-09.

#### E4-02 · Escupe-Esporas

**Rol:** Común · `RangedEnemy` · Acto IV  
**Objetivo:** caster de esporas que deja una nube tóxica y obliga a no quedarse en la línea de tiro.

**Procedimiento:**

1. Definición: HP 50, velocidad 30, rango preferido 100–180, recompensa 14 echoes.
2. Ataque `descarga_fungica.tres`: `ProjectileAttackDefinition` de nube/proyectil, velocidad 80, radio 14, daño 10, knockback 60, `poison`/`slow` 2 s, windup 1, recover 1.75.
3. *Telegraph*: hongos bioluminiscentes y gas verde en la boca del arma; color `#7fff5f`.
4. IA: mantiene distancia, apunta y dispara; el culatazo lo hace retroceder ligeramente y tarda en recargar.
5. VFX: nube de esporas con rastro breve; limitar partículas para no tapar la telegrafía.
6. Aplicar `QA-RANGED`.

**Aceptación:** la nube se ve y se esquiva; el estado tóxico no se acumula sin límite; la recarga es castigable; el proyectil no atraviesa paredes.  
**Depende de:** F1-02, F1-03, F1-04, F1-06, F1-08, F1-09.

#### E4-03 · Asesino de la Niebla

**Rol:** Común · `MeleeEnemy` · Acto IV  
**Objetivo:** cuerpo a cuerpo veloz con estocada en diagonal que castiga los intercambios sin ritmo.

**Procedimiento:**

1. Definición: HP 42, velocidad 85, rango 45, recompensa 14 echoes.
2. Ataque `estocada_toxica.tres`: `DashAttackDefinition` corto (80 px) + `MeleeArcAttackDefinition`, daño 12, knockback 100, `poison` 1 s, windup 0.5, active 0.2, recover 1.25.
3. *Telegraph*: ojos amarillos bajo la capucha, humo verdoso y brillo de la daga; color `#c8ff4f`. La diagonal debe verse antes del deslizamiento.
4. IA: se envuelve en humo, se acerca rápido y estoca; tras la estocada queda extendido y con la guardia baja.
5. VFX: estela de humo y destello ácido; no abusar de la opacidad.
6. Aplicar `QA-MELEE`.

**Aceptación:** la estocada se telegrafía; se puede esquivar hacia atrás o a su espalda; la recuperación es clara; el veneno no mata por sí solo en el Acto IV.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-08, F1-09.

#### E4-04 · Portador de Inmundicia

**Rol:** Común · `HeavyEnemy` · Acto IV  
**Objetivo:** unidad pesada de cierre con un incensario en arco amplio y una nube de gas al impactar.

**Procedimiento:**

1. Definición: HP 140, velocidad 25, rango 55, recompensa 24 echoes, `stagger_resistance = 0.8`.
2. Ataque `balanceo_incensario.tres`: `MeleeArcAttackDefinition` con arco 120°, alcance 65, daño 22, knockback 240, windup 1.5, active 0.4, recover 2.5; al impactar libera gas tóxico breve.
3. *Telegraph*: llamas verdes del incensario y nube pestilente; color `#6fff8f`; el arco debe marcar el radio real.
4. IA: lento; balancea el incensario de abajo arriba; tras el balanceo el peso lo obliga a afirmarse.
5. VFX: gas y chispas; limitar la nube para no ocultar el siguiente ataque.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el arco amplio se lee; retroceder o cruzar por detrás funciona; el gas no aplica daño fuera del área; la recuperación es amplia.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-08, F1-09.

#### E4-M1 · El Alguacil Pestilente

**Rol:** Minijefe · `MinibossEnemy` · Acto IV  
**Objetivo:** minijefe de control de espacio con un barrido de alabarda y una estocada de miasma lineal.

**Procedimiento:**

1. Definición: HP 500, velocidad 45, arena de 440 px, recompensa de echoes/mejora (TBD), barra de minijefe.
2. Ataque 1 `segada_alabarda.tres`: `MeleeArcAttackDefinition` con arco 120°, alcance 70, daño 20, knockback 220, windup 1.25, active 0.35, recover 2.
3. Ataque 2 `estocada_miasma.tres`: `LineAttackDefinition` con longitud 200, ancho 18, daño 16, knockback 160, `poison` 2 s, windup 1, active 0.3, recover 1.75.
4. Selector: a menos de 80 px usa el barrido; a más de 110 px usa la estocada; cooldown de 1.5 beats; no repetir más de dos veces.
5. *Telegraph*: visor de la máscara y niebla verde para el barrido; punta serrada y vapor concentrado para la estocada. La línea de miasma debe ser visible.
6. Montar arena cerrada, barra de minijefe y recompensa. Aplicar `QA-MINIBOSS`.

**Aceptación:** ambos ataques se usan según la distancia; el barrido no gira 360°; la estocada no atraviesa paredes; el veneno se aplica una vez por impacto; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-08, F1-10, F1-11.

#### E4-B1 · Pazuzu

**Rol:** Jefe · `BossEnemy` · Acto IV  
**Objetivo:** jefe de vientos pestilentes que alterna una oleada de largo alcance y un golpe de cetro con onda de alas.

**Procedimiento:**

1. Definición: HP 850, velocidad 50, arena de 560 px, dos fases (100–50 %, <50 %), recompensa `fireproof_bracers`, barra de jefe.
2. Ataque 1 `vendaval_fiebre.tres`: `ProjectileAttackDefinition` de oleada ancha, velocidad 100, ancho 60, daño 18, knockback 180, `poison`/`slow` breve, windup 1.5, active 0.6, recover 2. *Telegraph*: alas desplegadas, cetro brillante y corrientes de aire.
3. Ataque 2 `juicio_soberano.tres`: `SlamAttackDefinition` + onda de alas, radio 80, daño 24, knockback 260, windup 1.25, active 0.35, recover 2.25.
4. Selector: a más de 140 px usa el vendaval; a menos de 90 px usa el juicio; cooldown de 2 beats.
5. Fase 2 al 50 %: el vendaval empuja con más fuerza y aparece con más frecuencia; el juicio deja una onda adicional. Mantener una apertura limpia por ciclo.
6. Añadir introducción, barra de jefe, muerte y recompensa. Aplicar `QA-BOSS`.

**Aceptación:** la oleada se telegrafía y se evita saliendo de la franja; el empuje no expulsa de la arena; el juicio tiene recuperación clara; la fase 2 no hace imposible esquivar; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-08, F1-09, F1-10, F1-11.

---

### Acto V — Averno

#### E5-01 · Sabueso de Magma

**Rol:** Común · `ChargerEnemy` · Acto V  
**Objetivo:** embestidor rápido a ras de suelo que presiona en pasillos y espacios abiertos del Averno.

**Procedimiento:**

1. Definición: HP 45, velocidad 90, rango 60, recompensa 14 echoes.
2. Ataque `embestida_brasas.tres`: `DashAttackDefinition` con dash 180, daño 10, knockback 120, windup 0.6, active 0.3, recover 1.25.
3. *Telegraph*: grietas de lava, ojos ígneos y humo caliente; color `#ff5a1a`; la línea de carrera debe marcarse en el suelo.
4. IA: baja el cuerpo, fija la dirección y embiste; tras la embestida derrapa y afirma las garras antes de volver a encarar.
5. VFX: chispas y estela de brasas; sonido de fuego.
6. Aplicar `QA-CHARGER` con 2 sabuesos para verificar que no se solapan sin aviso.

**Aceptación:** la dirección se fija al iniciar el windup; el hitbox solo está activo durante la carrera; se detiene en paredes; la recuperación permite eliminarlo.  
**Depende de:** F1-02, F1-03, F1-04, F1-07, F1-09.

#### E5-02 · Torturador Abrazador

**Rol:** Común · `MeleeEnemy` · Acto V  
**Objetivo:** enemigo de dos manos que obliga a leer un combo de látigo y maza antes de entrar.

**Procedimiento:**

1. Definición: HP 85, velocidad 45, rango 50, recompensa 18 echoes.
2. Ataque `latigazo_maza.tres`: `ComboAttackDefinition` con látigo (línea corta, daño 8, knockback 100) y maza (arco, daño 16, knockback 200); windup 0.75, active 0.2 + 0.3, recover 1.75.
3. *Telegraph*: brillo de la máscara metálica, látigo encendido y maza al rojo; color `#ff7a3c`; el segundo golpe debe tener un aviso propio.
4. IA: agita el látigo y luego descarga la maza; tras el combo queda pesado y vulnerable.
5. VFX: chispas ardientes; el humo no debe ocultar el arma.
6. Aplicar `QA-MELEE`.

**Aceptación:** el combo se lee en dos tiempos; se puede esquivar el látigo y salir de la maza; la recuperación tras el segundo golpe es castigable; no hay daño durante el windup.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-09.

#### E5-03 · Espectro de Ceniza

**Rol:** Común · `MeleeEnemy` · Acto V  
**Objetivo:** enemigo espectral que se desliza y libera una ráfaga de ceniza incandescente, con movimiento errático pero legible.

**Procedimiento:**

1. Definición: HP 55, velocidad 70, rango 50, recompensa 16 echoes.
2. Ataque `lamento_brasas.tres`: `DashAttackDefinition` + `LineAttackDefinition` de ceniza, dash 140, daño 12, knockback 120, windup 0.75, active 0.3, recover 1.5.
3. *Telegraph*: fauces espectrales, ascuas de la túnica y ojos brillantes; color `#ffb347`; la dirección del deslizamiento debe marcarse.
4. IA: flota, grita y se desliza; tras la ráfaga queda suspendido con las ascuas apagándose.
5. VFX: ceniza caliente; evitar que la estela tape el *telegraph* de otros enemigos.
6. Aplicar `QA-MELEE`.

**Aceptación:** el deslizamiento es legible a pesar del movimiento errático; se puede esquivar a un costado o por el flanco; la recuperación permite golpearlo; no atraviesa paredes.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-09.

#### E5-04 · Golem de Basalto

**Rol:** Común · `HeavyEnemy` · Acto V  
**Objetivo:** tanque de roca y magma con un puño sísmico que castiga quedarse cerca sin medir el tiempo.

**Procedimiento:**

1. Definición: HP 150, velocidad 22, rango 55, recompensa 26 echoes, `stagger_resistance = 0.85`.
2. Ataque `puno_sismico.tres`: `SlamAttackDefinition` con radio 70, onda corta, daño 26, knockback 280, windup 1.75, active 0.3, recover 2.5.
3. *Telegraph*: magma del pecho, cuernos y puño; color `#ff3d1a`; el área de impacto debe estar marcada.
4. IA: avanza muy lento; alza el puño y lo hunde; tras el impacto tarda en despegarlo por el magma.
5. VFX: temblor, brasas y humo; barra de vida grande.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el ataque es lento y legible; el área de la onda coincide con el *telegraph*; los golpes ligeros no lo interrumpen; la recuperación es amplia.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E5-M1 · El Carcelero de los Condenados

**Rol:** Minijefe · `MinibossEnemy` · Acto V  
**Objetivo:** minijefe de presión doble: un tajo de gran alcance y una liberación de almas en abanico.

**Procedimiento:**

1. Definición: HP 600, velocidad 40, arena de 480 px, recompensa de echoes/mejora (TBD), barra de minijefe.
2. Ataque 1 `tajo_segadora.tres`: `MeleeArcAttackDefinition` con arco 120°, alcance 80, daño 24, knockback 260, windup 1.25, active 0.4, recover 2.25.
3. Ataque 2 `liberacion_almas.tres`: `ProjectileAttackDefinition` en abanico de 3–5 almas, velocidad 90, daño 12 por alma, knockback 100, `disorient` breve, windup 1.5, recover 2.
4. Selector: a menos de 90 px usa la segadora; a más de 130 px usa las almas; cooldown de 1.5 beats; no repetir más de dos veces.
5. *Telegraph*: casco cornudo y filo ardiente para el tajo; jaula resplandeciente y lamento para las almas. El abanico debe marcar sus carriles.
6. Montar arena cerrada, barra de minijefe y recompensa. Aplicar `QA-MINIBOSS`.

**Aceptación:** ambos ataques se usan según la distancia; el abanico es esquivable y no cubre toda la pantalla; el tajo tiene recuperación clara; no hay softlock; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-08, F1-10, F1-11.

#### E5-B1 · LuzBell

**Rol:** Jefe · `BossEnemy` · Acto V  
**Objetivo:** jefe de tres fases con cuatro ataques que combinan espada, alas, relámpagos y una embestida aérea; exige lectura precisa y gestión de aperturas cortas.

**Procedimiento:**

1. Definición: HP 1000, velocidad 55, arena de 600 px, tres fases (100–66 %, 66–33 %, <33 %), recompensa de progreso al Acto VI (TBD), barra de jefe. El **Módulo Sobrecarga** (`phoenix_overload`) se obtiene en el altar opcional del Averno, no como drop de LuzBell.
2. Ataque 1 `sentencia_arcangel.tres`: `LineAttackDefinition` rápido, daño 20, knockback 180, windup 1, active 0.25, recover 1.5. *Telegraph*: espada cargada de relámpagos celestes y halo brillante.
3. Ataque 2 `eclipse_alas.tres`: `SlamAttackDefinition` + onda radial, radio 80, daño 22, knockback 240, windup 1.25, active 0.35, recover 2. *Telegraph*: alas negras abiertas y chispas celestes.
4. Ataque 3 `descenso_trueno.tres`: `DashAttackDefinition` diagonal + impacto en área, daño 20, knockback 220, windup 1.5, active 0.4, recover 2. *Telegraph*: elevación, halo y estela eléctrica; marcar el punto de aterrizaje.
5. Ataque 4 `tormenta_halo.tres`: `ComboAttackDefinition` con barrido y 3 pulsos eléctricos, daño 10 por golpe, knockback 120, windup 1.5, active 0.3 por paso, recover 2.25. *Telegraph*: zumbido creciente y brillo del halo; cada pulso debe tener un aviso breve.
6. Fases: 100–66 % usa ataques 1–2; 66–33 % añade el 3; <33 % usa los cuatro y acelera un 10 %. Las ventanas de castigo son cortas; garantizar al menos una apertura limpia tras una secuencia pesada.
7. Añadir introducción, barra de jefe, muerte y recompensa. Aplicar `QA-BOSS`.

**Aceptación:** los cuatro ataques se distinguen por forma y color; la embestida aérea marca el punto de impacto; la secuencia de pulsos se puede esquivar entre tiempos; cada fase se activa en el umbral correcto; no hay daño inevitable; la recompensa se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-07, F1-08, F1-09, F1-10, F1-11.

---

### Acto VI — Pesadilla / Randall Flagg

#### E6-01 · Sombra de Pesadilla

**Rol:** Común · `MeleeEnemy` · Acto VI  
**Objetivo:** hostigador ágil de sombra que castiga las entradas descuidadas y presiona cuando hay varios enemigos.

**Procedimiento:**

1. Definición: HP 50, velocidad 85, rango 45, recompensa 16 echoes.
2. Ataque `zarpazo_umbrio.tres`: `DashAttackDefinition` corto (100 px), daño 10, knockback 100, windup 0.5, active 0.2, recover 1.25.
3. *Telegraph*: ojos rojizos/rosados y vetas carmesí en las garras; color `#ff4d6d`; el humo no debe ocultar la dirección.
4. IA: se agazapa, se abalanza y zarpazo; tras el ataque queda extendida y el humo se disipa.
5. VFX: sombra espesa y destello carmesí.
6. Aplicar `QA-MELEE`.

**Aceptación:** el zarpazo se telegrafía; se puede esquivar por detrás o a un costado; la recuperación permite eliminarla; no se vuelve invisible durante el ataque.  
**Depende de:** F1-02, F1-03, F1-04, F1-07, F1-09.

#### E6-02 · Espectro de la Tropa

**Rol:** Común · `MeleeEnemy` · Acto VI  
**Objetivo:** soldado espectral disciplinado con un tajo limpio y decisivo que interrumpe combos largos.

**Procedimiento:**

1. Definición: HP 65, velocidad 55, rango 55, recompensa 18 echoes.
2. Ataque `tajo_espada_sombria.tres`: `MeleeArcAttackDefinition` con arco 90°, alcance 60, daño 14, knockback 140, windup 0.75, active 0.3, recover 1.75.
3. *Telegraph*: cuencas de la calavera, grietas de la armadura y llamas oscuras; color `#ff2e4d`.
4. IA: afirma la postura, alza la espada y corta; tras el tajo queda con la espada baja.
5. VFX: humo de la capa y chispas carmesí.
6. Aplicar `QA-MELEE`.

**Aceptación:** el tajo se lee y se evita retrocediendo o cruzando a su espalda; la recuperación es clara; no encadena dos tajos sin aviso.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E6-03 · Tejedor de Ilusiones

**Rol:** Común · `RangedEnemy` · Acto VI  
**Objetivo:** caster arcano-sombrío que lanza una esfera cargada y aplica desorientación visual breve.

**Procedimiento:**

1. Definición: HP 48, velocidad 35, rango preferido 100–180, recompensa 18 echoes.
2. Ataque `esfera_pesadilla.tres`: `ProjectileAttackDefinition` con velocidad 110, daño 14, knockback 100, `disorient` 1.5 s, windup 1, recover 1.75.
3. *Telegraph*: runas rojizas/violáceas y humo alrededor de la esfera; color `#c04dff`.
4. IA: mantiene distancia, conjura y dispara; tras lanzar la esfera queda con la mano extendida y la energía apagada.
5. VFX: estela rúnica y pulso oscuro; la desorientación no debe impedir ver el siguiente ataque.
6. Aplicar `QA-RANGED`.

**Aceptación:** la esfera es visible y esquivable; la desorientación dura lo indicado y no se acumula; la recuperación permite cerrar distancia; no dispara a través de paredes.  
**Depende de:** F1-02, F1-03, F1-04, F1-06, F1-08, F1-09.

#### E6-04 · Mole de Ceniza y Ruina

**Rol:** Común · `HeavyEnemy` · Acto VI  
**Objetivo:** tanque pesado de cierre con un puño de roca, brasas y energía oscura que rompe la postura.

**Procedimiento:**

1. Definición: HP 170, velocidad 20, rango 60, recompensa 28 echoes, `stagger_resistance = 0.9`.
2. Ataque `puno_ruinoso.tres`: `SlamAttackDefinition` con radio 75, onda corta, daño 28, knockback 300, windup 1.75, active 0.35, recover 2.5.
3. *Telegraph*: ojos, fisuras del torso y puño envuelto en llamas/escombros; color `#ff5a2a`; el área debe estar marcada.
4. IA: afianza las piernas, alza el puño y golpea; tras el impacto tarda en despegarlo.
5. VFX: explosión de brasas y escombros; barra de vida grande.
6. Aplicar `QA-HEAVY`.

**Aceptación:** el ataque es lento y legible; la onda no golpea fuera del área; los golpes ligeros no lo interrumpen; la recuperación es amplia.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-09.

#### E6-M1 · Eco del Fénix Caído

**Rol:** Minijefe · `MinibossEnemy` · Acto VI  
**Objetivo:** cierre emocional antes de Randall Flagg; un caballero caído con un tajo pesado y una embestida de ceniza. Es el antiguo Soldado Fénix corrompido, no la Agente jugable.

**Procedimiento:**

1. Definición: HP 700, velocidad 60, arena de 500 px, recompensa de lore/mejora (TBD), barra de minijefe.
2. Ataque 1 `tajo_hoja_abisal.tres`: `MeleeArcAttackDefinition` con arco 110°, alcance 75, daño 24, knockback 260, windup 1.25, active 0.35, recover 2.
3. Ataque 2 `embate_ceniza.tres`: `DashAttackDefinition` con dash 220, daño 18, knockback 220, windup 1, active 0.35, recover 2; al detenerse libera una ráfaga de brasas.
4. Selector: a menos de 90 px usa el tajo; a más de 130 px usa el embate; cooldown de 1.5 beats; no repetir más de dos veces.
5. Añadir diálogo breve de entrada y salida; opcionalmente, una segunda fase al 50 % que acelere los ataques sin añadir nuevos. La muerte debe emitir el cierre narrativo.
6. Montar arena cerrada, barra de minijefe y recompensa. Aplicar `QA-MINIBOSS`.

**Aceptación:** ambos ataques se usan según la distancia; el embate se detiene al final y deja una recuperación clara; el diálogo no bloquea el combate; la recompensa/lore se concede una vez.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-07, F1-10, F1-11.

#### E6-B1 · Randall Flagg

**Rol:** Jefe final · `BossEnemy` · Acto VI  
**Objetivo:** combate final de tres fases que combina teletransporte, portales, magia a distancia, golpe de bastón y una fase de asedio con corte musical.

**Procedimiento:**

1. Definición: HP 1400, velocidad 60, arena de 640 px, tres fases (100–66 %, 66–33 %, <33 %), recompensa de final del juego, barra de jefe.
2. Ataque 1 `transito_portal.tres`: `TeleportAttackDefinition` + `ProjectileAttackDefinition`. Se disuelve en humo, reaparece a distancia y abre un portal que dispara 3 orbes; windup 0.75, active 0.5, recover 1.5, daño 16 por orbe, knockback 160. *Telegraph*: humo oscuro, destello carmesí y pulso rojo en los ojos; el portal debe abrirse antes de disparar.
3. Ataque 2 `golpe_baston.tres`: `TeleportAttackDefinition` cercano + `SlamAttackDefinition` + onda radial, radio 80, daño 28, knockback 300, windup 0.75, active 0.3, recover 1.75. *Telegraph*: bastón escarlata y humo arremolinado.
4. Ataque 3 `terror_nocturno.tres`: solo fase 3. `ComboAttackDefinition` de asedio con portales, ráfagas y pulsos durante 4–6 beats, daño 14 por impacto, knockback 180; al terminar deja una ventana de castigo de 2 beats. *Telegraph*: singularidad escarlata, mirada y humo; el corte musical debe ser un evento de audio, no una pausa del reloj.
5. Fases: 100–66 % usa ataque 1; 66–33 % usa 1 y 2; <33 % usa los tres y acelera un 10 %. Limitar las posiciones de teletransporte a la arena y nunca aparecer encima del jugador.
6. Implementar el “corte de música” con *ducking* o mute del bus de música, manteniendo `Conductor.song_position` avanzando. Al terminar, restaurar el volumen y la intensidad. Nunca detener el reloj ni el `AudioStreamPlayer`.
7. Añadir introducción, barra de jefe, muerte, secuencia final y recompensa. Aplicar `QA-BOSS` y una prueba específica de desincronización musical.

**Aceptación:** los tres ataques se distinguen y se telegrafían; el teletransporte nunca coloca al jefe fuera de la arena ni encima del jugador; el corte musical no desincroniza el beat; la fase 3 deja una apertura clara tras el asedio; la muerte dispara el final una sola vez; no hay daño inevitable.  
**Depende de:** F1-02, F1-03, F1-04, F1-05, F1-06, F1-07, F1-08, F1-09, F1-10, F1-11.

---

## 9. Plantillas de QA

Usar la plantilla correspondiente al arquetipo y añadir las comprobaciones específicas de la ficha. Todas las pruebas se hacen primero en la arena de depuración y luego en el nivel real.

### QA-MELEE

- [ ] El ataque muestra un *telegraph* visible antes de la ventana activa.
- [ ] No hay daño durante el windup ni después del recover.
- [ ] El jugador puede esquivar desplazándose, saltando o cruzando por detrás.
- [ ] La ventana de castigo permite al menos un golpe ligero.
- [ ] El enemigo no ataca si el jugador está muerto o fuera de rango.
- [ ] La muerte otorga la recompensa una sola vez.
- [ ] Con 3 instancias simultáneas, los ataques no se solapan de forma injusta.

### QA-RANGED

- [ ] El proyectil o la línea es visible y se telegrafía antes de salir.
- [ ] El proyectil no aparece encima del jugador.
- [ ] Se limpia al impactar, al expirar o al salir de pantalla.
- [ ] El estado alterado se aplica una vez por impacto y respeta su límite de stacks.
- [ ] El enemigo mantiene la distancia preferida y no se atasca en paredes.
- [ ] La recuperación tras el disparo permite acercarse.

### QA-FLYING

- [ ] La altura de vuelo es estable y visible.
- [ ] La picada tiene una trayectoria legible y un punto de impacto marcado.
- [ ] El enemigo puede recibir daño cuando está bajo.
- [ ] Vuelve a la altura de vuelo tras la recuperación.
- [ ] No atraviesa paredes ni sale de la arena.
- [ ] No queda permanentemente inalcanzable.

### QA-CHARGER

- [ ] El windup marca la dirección y la línea de carga.
- [ ] La dirección se fija al iniciar el dash y no cambia a mitad.
- [ ] El hitbox solo está activo durante el dash.
- [ ] Se detiene en paredes y límites de arena.
- [ ] La recuperación deja el flanco expuesto.
- [ ] No entra en un bucle infinito de cargas.

### QA-HEAVY

- [ ] El windup es más largo que el de un común rápido y se lee con claridad.
- [ ] Los golpes ligeros no interrumpen el ataque si tiene superarmadura.
- [ ] Los golpes pesados sí lo interrumpen o lo pasan a `STAGGER`.
- [ ] El empuje no expulsa al jugador de la arena.
- [ ] La recuperación es de al menos 2 beats.
- [ ] El daño no mata de un golpe en el acto correspondiente.

### QA-MINIBOSS

- [ ] Usa los dos ataques según la distancia.
- [ ] No repite el mismo ataque más de dos veces seguidas.
- [ ] La arena se cierra al empezar y se abre al morir.
- [ ] La barra de minijefe se muestra y actualiza.
- [ ] La recompensa se concede una sola vez.
- [ ] Si el jugador muere, el encuentro se reinicia sin softlock.

### QA-BOSS

- [ ] Todas las fases se activan en los umbrales correctos.
- [ ] La transición de fase es invulnerable y visible.
- [ ] El selector respeta la fase y el rango; no se queda sin ataques.
- [ ] La barra de jefe se muestra y actualiza.
- [ ] La muerte, la introducción y la recompensa se disparan una sola vez.
- [ ] La música y el beat siguen sincronizados después de cada transición.
- [ ] El rendimiento se mantiene estable con todos los VFX activos.
- [ ] Existe al menos una apertura limpia por ciclo de ataques.

---

## 10. Riesgos y mitigaciones

| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|
| El contrato del jugador cambia y rompe a los enemigos | Media | Alto | F0-01: congelar `take_damage` y `hit`; usar adaptadores y avisos, no cambios silenciosos. |
| Cambios de alcance o de recompensas tras el arranque | Media | Medio | Las decisiones de actos/jefes ya están confirmadas; congelarlas y registrar cualquier cambio en la sección 1. |
| Se duplica código al implementar 36 enemigos | Alta | Alto | Revisión F2-05; regla “si solo cambian datos, no se crea clase”. |
| Los jefes se vuelven bolas de código especial | Media | Alto | `BossEnemy` + `BossPhase` + ataques reutilizables; un jefe a la vez. |
| El arte final no está listo | Alta | Bajo | Placeholders procedurales; la lógica no depende del arte. |
| El beat se desincroniza con `Engine.time_scale` o con el corte musical | Media | Alto | Usar `Conductor` como única fuente de tiempo; probar a 0.6x y 1.0x; el corte de Randall solo hace *ducking*. |
| Exceso de proyectiles y VFX | Media | Medio | Pool, límites por ataque, apagado fuera de pantalla, perfilado en F6-02. |
| Conflictos con el compañero del jugador | Media | Medio | Carpetas separadas (`scripts/enemies`, `scripts/combat`), contratos documentados y PRs pequeños. |
| El alcance de 36 enemigos desborda el tiempo | Alta | Alto | Vertical slice primero; reutilización agresiva; priorizar comunes y jefes de acto. |

---

## 11. Definición de terminado (global)

Un enemigo se considera terminado cuando:

- [ ] Tiene una `EnemyDefinition` en `data/enemies/` con todos sus valores tuneables.
- [ ] Usa un arquetipo existente o justifica una subclase nueva.
- [ ] Todos sus ataques son `AttackDefinition` reutilizables; no hay lógica de ataque copiada.
- [ ] Tiene *telegraph* data-driven, hitbox y ventana de castigo.
- [ ] Aplica estados alterados a través del sistema común, no con código ad hoc.
- [ ] Tiene barra de vida, *hit flash*, muerte y recompensa.
- [ ] Pasa la plantilla de QA de su arquetipo y las comprobaciones específicas.
- [ ] Está registrado en `EnemyCatalog` y en la leyenda de spawn del nivel.
- [ ] Está documentado en el catálogo y, si aporta una mecánica nueva, en `ARQUITECTURA_ENEMIGOS.md`.
- [ ] No genera errores ni advertencias en la consola durante 5 minutos de combate.
- [ ] Se mantiene dentro del presupuesto de rendimiento acordado.

---

## 12. Próximos pasos recomendados

1. **Aprobar la arquitectura** de `ARQUITECTURA_ENEMIGOS.md` con el compañero del jugador (contratos congelados en F0-01).
2. Completar **F0** (arena de pruebas y capas) y **F1** (núcleo reutilizable) antes de crear enemigos.
3. Construir el **vertical slice del Acto I** (Diablillo, Espectro, Flagelante, Verdugo, Capataz y Krampus) y hacer la revisión F2-05.
4. Validar la progresión con los IDs canónicos: Capataz → `detonation`; Krampus → `tactical_headphones`; Cthulhu → `propulsor_boots`; Tifón → `resonant_dagger`; Pazuzu → `fireproof_bracers`; Randall → final. El `phoenix_overload` es del altar oculto del Acto V.
5. Solo después, escalar a los Actos II–VI con el catálogo como checklist.



