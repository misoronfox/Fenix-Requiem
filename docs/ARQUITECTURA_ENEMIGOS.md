# Arquitectura de enemigos — Fénix: Réquiem

**Versión:** 2.0  
**Fecha:** 2026-12-05  
**Proyecto:** `Fenix-Requiem` (Godot 4.7, 2D)  
**Plan de implementación:** [`PLAN_ENEMIGOS.md`](./PLAN_ENEMIGOS.md)

---

## 1. Propósito

Este documento explica **cómo se construyen los enemigos** para que el código sea mantenible, reutilizable y fácil de extender. No repite la lista de tareas ni el catálogo; eso está en el plan. Aquí se documentan:

- La jerarquía de clases y el reparto de responsabilidades.
- Los contratos con el jugador, `Conductor`, `GameState`, HUD y niveles.
- El modelo de datos (recursos `.tres`).
- El sistema de ataques, telegrafía, estados y fases.
- Las convenciones para añadir un enemigo o un ataque sin duplicar código.
- El plan de migración desde el `enemy.gd` actual.

**Regla de oro:** si dos enemigos solo difieren en estadísticas, colores, daño o tiempos, **no se crea una clase nueva**: se crea otra definición de datos. Solo se añade código cuando cambia la forma de moverse, decidir o atacar.

---

## 2. Principios técnicos

1. **Herencia para familias de comportamiento, no para cada enemigo.**  
   `MeleeEnemy`, `RangedEnemy`, `FlyingEnemy`, `ChargerEnemy` y `BossEnemy` cubren a los 36 enemigos. Las variantes son datos.

2. **Polimorfismo en los ataques.**  
   Cada tipo de ataque es una clase que extiende `AttackBase`. El enemigo no sabe *cómo* se ejecuta un ataque; solo pide a su `AttackRunner` que lo ejecute.

3. **Composición para lo que varía.**  
   Telegrafía, hitbox, proyectil, estado alterado y recompensa son recursos/nodos independientes que se combinan. No se heredan 36 variantes de “enemigo con látigo”.

4. **Datos tipados, no diccionarios sueltos.**  
   Los recursos usan `@export` y clases con `class_name`. Evitar `Dictionary` para parámetros de combate; se pierde validación y autocompletado.

5. **Una única fuente de tiempo.**  
   Todos los tiempos de ataque se miden en *beats* contra `Conductor`. No hay `Timer` independientes para windup/active/recover.

6. **Contratos estables.**  
   El jugador, el HUD y los niveles dependen de pocas funciones y señales. Cambiarlas requiere coordinar con el equipo.

7. **Legibilidad antes que espectáculo.**  
   Todo ataque tiene aviso, ventana activa y recuperación. Los VFX nunca tapan la telegrafía.

8. **Rendimiento por diseño.**  
   Recursos compartidos, *pooling* de proyectiles, apagado fuera de pantalla y límites de VFX.

---

## 3. Vista general de clases

### 3.1 Comportamiento

```mermaid
classDiagram
    CharacterBody2D <|-- EnemyBase
    EnemyBase <|-- MeleeEnemy
    MeleeEnemy <|-- HeavyEnemy
    EnemyBase <|-- RangedEnemy
    EnemyBase <|-- FlyingEnemy
    EnemyBase <|-- ChargerEnemy
    EnemyBase <|-- BossEnemy
    BossEnemy <|-- MinibossEnemy

    class EnemyBase {
        +EnemyDefinition definition
        +State state
        +float hp
        +hit(dmg, from_dir, heavy)
        +_behavior_tick(delta)
        +_select_attack() AttackDefinition
        +_on_beat(beat_index)
        +_die()
    }

    class MeleeEnemy {
        +_behavior_tick(delta)
        +_select_attack() AttackDefinition
    }

    class HeavyEnemy {
        +float stagger_resistance
        +bool super_armor
    }

    class RangedEnemy {
        +Vector2 preferred_range
        +_keep_distance(delta)
    }

    class FlyingEnemy {
        +float hover_height
        +_return_to_hover()
    }

    class ChargerEnemy {
        +_align_and_charge()
    }

    class BossEnemy {
        +Array~BossPhase~ phases
        +int phase_index
        +_select_attack() AttackDefinition
        +_change_phase()
    }

    class MinibossEnemy {
        +bool is_miniboss
    }
```

### 3.2 Ataques

```mermaid
classDiagram
    Node2D <|-- AttackBase
    AttackBase <|-- MeleeArcAttack
    AttackBase <|-- SlamAttack
    AttackBase <|-- LineAttack
    AttackBase <|-- ProjectileAttack
    AttackBase <|-- DashAttack
    AttackBase <|-- ComboAttack
    AttackBase <|-- TeleportAttack

    class AttackBase {
        +AttackDefinition definition
        +EnemyBase attacker
        +Node2D target
        +start()
        +_tick(delta)
        +_finish()
        +signal hit_landed(target)
        +signal finished()
    }
```

### 3.3 Datos

```mermaid
classDiagram
    Resource <|-- EnemyDefinition
    Resource <|-- AttackDefinition
    AttackDefinition <|-- MeleeArcAttackDefinition
    AttackDefinition <|-- SlamAttackDefinition
    AttackDefinition <|-- LineAttackDefinition
    AttackDefinition <|-- ProjectileAttackDefinition
    AttackDefinition <|-- DashAttackDefinition
    AttackDefinition <|-- ComboAttackDefinition
    AttackDefinition <|-- TeleportAttackDefinition
    Resource <|-- BossPhase
    Resource <|-- TelegraphDefinition
    Resource <|-- HitboxDefinition
    Resource <|-- ProjectileDefinition
    Resource <|-- StatusEffectDefinition
    Resource <|-- RewardDefinition
    Resource <|-- EnemyVisualProfile
    Resource <|-- EnemyCatalog
```

**Por qué separar definición y ejecución:** el `.tres` describe *qué* hace el ataque (daño, tiempos, forma, color). La clase `AttackBase` y sus subclases describen *cómo* se ejecuta. Así se pueden crear decenas de ataques nuevos sin escribir código nuevo.

---

## 4. Contratos con otros sistemas

### 4.0 Estado de congelación (F0-01)

Auditoría realizada contra `main` (`847a0eb`, kit completo de la Agente Fénix). Los contratos marcados como **congelados** no cambian sin coordinar con el responsable del jugador; los marcados como **en migración** se resuelven en las tareas indicadas.

| Contrato | Estado | Regla para los enemigos |
|---|---|---|
| Grupo `"player"` + `global_position` | Congelado | Localizar al objetivo solo por grupo. |
| `take_damage(amount: int)` | Congelado | No cambiar la firma; el jugador gestiona invulnerabilidad, combo y muerte. |
| `is_dead: bool`, `facing: int` | Congelado | Solo lectura. |
| `enemy.hit(dmg: float, from_dir: int, heavy: bool = false)` | Congelado | El jugador ya invoca esta firma; cualquier parámetro nuevo debe tener valor por defecto. |
| `unlock_progression_reward(id: String) -> bool` | Congelado | Único punto para entregar recompensas de progresión. |
| `get_combat_resources() -> Dictionary` | Congelado | Solo lo consume Coda/HUD; los enemigos no lo necesitan. |
| `apply_status(effect)` | Implementado (F1-08) | El jugador delega en `StatusEffect.apply_to()` y expone `set_status_*`; si el objetivo no lo implementa, el golpe queda en daño puro. |
| `Conductor` (beats y `sec_per_beat`) | Congelado | Única fuente de tiempo de combate. |
| Grupos de Coda | Congelado | `heavy_enemies`, `minibosses`, `bosses`, `vulnerable_bosses`. |
| `level.gd` con mapa ASCII `E` | Implementado (F1-09) | La letra `E` consulta `enemy_legend` y cae al ninja provisional si el ID no está registrado. |
| Capas de colisión | En migración (F0-03) | Se definen antes de crear hitboxes. |

### 4.1 Jugador

El jugador es responsabilidad de otro compañero. Los enemigos solo usan esta interfaz:

| Elemento | Tipo | Uso | Estado |
|---|---|---|---|
| Grupo `"player"` | Grupo | Localizar al objetivo | Congelado |
| `global_position` | `Vector2` | Distancia y dirección | Congelado |
| `take_damage(amount: int)` | Método | Aplicar daño | Congelado, **no cambiar** |
| `apply_status(effect: StatusEffectDefinition)` | Método opcional | Aplicar slow/poison/disorient | **Implementado (F1-08)** |
| `set_status_speed_scale(value: float)` | Método opcional | Adaptador de movimiento para `SLOW` | Implementado (F1-08) |
| `set_status_pull(velocity: Vector2)` | Método opcional | Adaptador de movimiento para `PULL` | Implementado (F1-08) |
| `set_status_disoriented(value: bool)` | Método opcional | Adaptador de input para `DISORIENT` | Implementado (F1-08) |
| `is_dead` | `bool` | Evitar atacar a un jugador muerto | Congelado |
| `facing` | `int` | Reacciones direccionales | Congelado |
| `unlock_progression_reward(id)` | Método | Entregar recompensas de progresión | Congelado |
| `ability_unlocked(ability)` | Señal | Confirmar el desbloqueo | Congelado |
| `combat_resources_changed` | Señal | Refrescar la interfaz de recursos | Congelado |

**Compatibilidad:** si `apply_status` no existe, el ataque aplica solo el daño y emite una advertencia en la consola de depuración. No se debe romper el combate del jugador por un estado no soportado.

### 4.2 Enemigo visto por el jugador

| Elemento | Tipo | Uso |
|---|---|---|
| Grupo `"enemies"` | Grupo | El jugador busca objetivos |
| `hit(dmg: float, from_dir: int, heavy: bool = false)` | Método | Recibir daño y knockback |
| `global_position` | `Vector2` | Distancia para el ataque del jugador |
| `died(enemy)` | Señal | Recompensas, contadores, puertas |
| `health_changed(current, maximum)` | Señal | Barras de vida |
| `definition` | `EnemyDefinition` | ID, rol, recompensa |

La firma `hit()` se mantiene compatible. Los parámetros nuevos son opcionales y con valores por defecto.

**Grupos que los enemigos deben habitar:**

| Grupo | Quién lo usa | Cuándo se asigna |
|---|---|---|
| `enemies` | Jugador y Coda | Siempre. |
| `heavy_enemies` | Coda | Arquetipo `HeavyEnemy` o rol equivalente. |
| `minibosses` | Coda | `MinibossEnemy`. |
| `bosses` | Coda | `BossEnemy` con varias fases. |
| `vulnerable_bosses` | Coda | Solo durante la ventana de castigo del jefe. |
| `coda_priority` | Coda (lo gestiona ella) | No lo asigna el enemigo. |

### 4.3 Conductor

`Conductor` es el reloj musical y la única fuente de tiempo de combate.

| Elemento | Uso |
|---|---|
| `beat(beat_index)` | Señal para iniciar ataques y transiciones |
| `beat_index` | Beat actual |
| `beat_phase() -> float` | Fase 0–1 dentro del beat; se usa para pulir el *telegraph* |
| `nearest_beat() -> int` | Cuantizar acciones |
| `evaluate(bonus)` | Calidad rítmica del jugador (no la usan los enemigos) |
| `sec_per_beat` | Convertir beats a segundos cuando haga falta |
| `song_position` | Tiempo de canción; útil para depuración |
| `set_speed(value)` | Lo controla el jugador (Tempo Lento); los enemigos no lo tocan |

**Tiempo y `Engine.time_scale`:** los temporizadores de ataque acumulan `delta / Conductor.sec_per_beat`. Como `delta` ya viene escalado por `Engine.time_scale`, los beats avanzan al mismo ritmo que la música ralentizada. No usar `Time.get_ticks_msec()` para esto.

### 4.4 GameState

| Elemento | Uso |
|---|---|
| `add_echoes(amount)` | Recompensa de enemigos comunes |
| `message` (señal) | Avisos al HUD |
| `abilities` (diccionario) | Estado de los desbloqueos; los enemigos **no** lo escriben directamente salvo fallback |
| `damage_player(amount)` | No lo usan los enemigos directamente; el jugador lo gestiona en `take_damage` |
| `stats_changed` / `grade_registered` | Los consume el HUD, no los enemigos |

**Entrega de recompensas:** `RewardService.grant()` llama `unlock_progression_reward(id)` si hay jugador compatible. Si no lo hay, avisa y no aplica la recompensa de habilidad/mejora; los echoes y el lore sí se entregan. `one_shot` evita duplicados.

### 4.5 HUD / Coda

Los enemigos no conocen al HUD. La integración actual es por **grupos** (Coda escanea `get_nodes_in_group`) y por señales propias del enemigo para la barra de jefe:

| Elemento | Cuándo | Uso |
|---|---|---|
| Grupo `heavy_enemies` | Al aparecer una unidad pesada | Aviso de Coda. |
| Grupo `minibosses` | Al aparecer un minijefe | Aviso de Coda. |
| Grupo `bosses` | Al aparecer un jefe | Aviso de Coda. |
| Grupo `vulnerable_bosses` | Durante la ventana de castigo | Aviso “usa Fénix Ascendente”. |
| `threat_spawned(definition)` | Al aparecer un minijefe o jefe | Gancho opcional para HUD/radar. |
| `boss_health_changed(current, maximum, display_name)` | Al dañar a un jefe | Barra de jefe. |
| `boss_phase_changed(phase_index, display_name)` | Al cambiar de fase | Aviso y música. |
| `boss_defeated(definition)` | Al morir un jefe | Cierre de arena / recompensa. |
| `died(enemy)` | Al morir cualquier enemigo | Contadores, puertas, drops. |

Coda ya está implementada en `scripts/coda.gd`; **no se modifica** para añadir enemigos. Basta con que `EnemyBase` asigne los grupos correctos.

### 4.6 Niveles

`level.gd` conserva el ninja provisional como *fallback*, pero la letra `E` ya consulta una leyenda por nivel (F1-09):

```gdscript
# En los datos del nivel:
"enemy_legend": {
    "E": &"diablillo_cenizas",
    "F": &"espectro_opulencia",
    "R": &"flagelante_escarcha",
    "H": &"verdugo_torre",
},
```

- `level.gd` guarda la leyenda en `enemy_legend` al construir la etapa; por defecto `{"E": &"kurogane_ninja"}`.
- Para cada `E`, si `EnemyDatabase` tiene el ID, `EnemyFactory.spawn()` crea el enemigo; si no, se instancia el ninja provisional.
- Las letras de la leyenda son locales a cada nivel; no hay un significado global.
- La lista `spawns` para minijefes/jefes y encuentros con puerta queda pendiente de las tareas de contenido; el contador `enemies_alive` ya funciona con `tree_exited`.

### 4.7 Capas de colisión (F0-03)

Definidas en `project.godot` (`[layer_names]`) y en `scripts/combat/collision_layers.gd`. El código debe usar las constantes `CollisionLayers`, nunca valores numéricos sueltos.

| Capa | Bit | Valor | Uso | Máscara por defecto |
|---|---|---|---|---|
| `world` | 1 | 1 | Suelo, paredes, plataformas | 0 (estático) |
| `player` | 2 | 2 | Cuerpo de la Agente | `world` + `enemy` |
| `enemy` | 3 | 4 | Cuerpo de enemigos | `world` + `player` + `enemy` |
| `player_hitbox` | 4 | 8 | Ataques de la Agente | `enemy` |
| `enemy_hitbox` | 5 | 16 | Ataques de enemigos | `player` |
| `projectile` | 6 | 32 | Proyectiles | `world` + objetivo del equipo |
| `pickup` | 7 | 64 | Ítems y recogibles | `player` |

Reglas:

- Los `Hitbox` son `Area2D` en la capa de su equipo y detectan solo el cuerpo contrario.
- Un proyectil enemigo vive en `projectile` y enmascara `player` + `world`; uno del jugador enmascara `enemy` + `world`. La máscara se compone con `CollisionLayers.hitbox_mask(team)` y `CollisionLayers.WORLD` cuando `despawn_on_wall` está activo.
- Los cuerpos no detectan hitboxes; la detección vive en el `Area2D`.
- Los pickups son `Area2D` con `PICKUP_MASK`; el nivel actual sigue usando distancia manual hasta que se migre.

### 4.8 `Hitbox` y `Hurtbox` (F1-03)

Implementados en `scripts/combat/hitbox.gd` y `scripts/combat/hurtbox.gd`.

`Hitbox` (Area2D):

- Se configura por equipo: `PLAYER` usa capa `player_hitbox` y máscara `enemy`; `ENEMY` usa `enemy_hitbox` y `player`.
- `activate(duration)` abre la ventana de daño; `deactivate()` la cierra.
- Detecta cuerpos contrarios y `Hurtbox` mediante señales y sondeo explícito (cubre objetivos que ya estaban solapados al activar).
- Respeta `max_targets`, `hit_once_per_target` y `repeat_interval`.
- Aplica `hit(dmg, from_dir, heavy)` si existe; si no, `take_damage(int)`.
- Los estados alterados se aplican solo si el objetivo implementa `apply_status()`; si no, el golpe degrada a daño puro.
- Emite `target_hit(target, damage)`.

`Hurtbox` (Area2D):

- No escucha (`monitoring = false`); es `monitorable` para que el `Hitbox` lo detecte.
- Vive en la capa del cuerpo y redirige el golpe al nodo dueño (`owner_body` o su padre).
- Útil para jefes con áreas grandes o partes concretas.
- `damage_multiplier` permite debilidades por zona.

Ambos conservan la firma del kit actual, así que `player.gd` sigue funcionando sin cambios.

---

## 5. Jerarquía de comportamiento

### 5.1 `EnemyBase`

Implementado en `scripts/enemies/enemy_base.gd` (F1-02). Extiende `CharacterBody2D` y es la única clase que conoce el ciclo de vida común.

Responsabilidades:

- Aplicar `definition` al entrar en el árbol (`max_hp`, velocidades, rango, cuerpo físico).
- Gestionar HP, muerte, *hit flash*, knockback, aturdimiento y barra de vida.
- Conectar la señal `Conductor.beat` y repartir el pulso a `_on_beat_tick()`.
- Registrarse en `enemies` y, según rol/etiquetas, en `bosses`, `minibosses`, `heavy_enemies` y `coda_priority`.
- Filtrar ataques por rango y peso (`attacks_in_range()`, `pick_attack()`).
- Gestionar cooldown por ataque y arrancar el runner con `try_start_attack()`.
- Emitir `health_changed`, `damaged`, `died`, `reward_granted`, `attack_started` y `attack_finished`.
- Servir de base para los cinco arquetipos comunes y para `BossEnemy`.

Estados: `IDLE`, `CHASE`, `ATTACK`, `STAGGER`, `DEAD`.

Ganchos para subclases:

| Gancho | Uso |
|---|---|
| `_on_ready()` | Inicialización propia del arquetipo. |
| `_think(delta)` | Movimiento y decisión de ataque. |
| `_on_beat_tick(index)` | Reacciones al pulso musical. |
| `_on_damaged(amount, heavy)` | Reacción al daño (VFX, contraataque). |
| `_on_death()` | VFX o despedida antes de `queue_free()`. |
| `_draw_body()` | Silueta propia; la barra de vida la dibuja la base. |

Firma de daño compatible con el kit actual: `hit(dmg: float, from_dir: int, heavy: bool)`.

No debe:

- Decidir qué ataque usar (eso es del arquetipo).
- Ejecutar ataques: eso lo hace `AttackBase`; `try_start_attack()` solo lo instancia y conecta sus señales.
- Dibujar telegrafía concreta (eso es de `Telegraph`).
- Contener lógica de un enemigo específico ni conocer IDs.

Superarmadura: los golpes ligeros solo aturden si `stagger_resistance < 0.5`; los pesados aturden siempre.

### 5.2 Arquetipos comunes

Implementados en `scripts/enemies/archetypes/`:

- `melee_enemy.gd` — persigue la banda `preferred_range` y elige ataque.
- `heavy_enemy.gd` — extiende `MeleeEnemy`; la diferencia vive en los datos.
- `ranged_enemy.gd` — mantiene distancia, hace *strafe* por compás y elige ataque.
- `flying_enemy.gd` — mantiene `hover_height` y elige picada o ataque a distancia.
- `charger_enemy.gd` — se alinea, fija dirección y elige un `DashAttackDefinition`.

Los cinco son delgados: el moveset real sale de `EnemyDefinition.attacks` y lo ejecuta `AttackBase` (F1-05).

### 5.3 `BossEnemy`

Implementado en `scripts/enemies/boss_enemy.gd` (F1-10).

- Extiende `EnemyBase`.
- `phases` se ordena de mayor a menor `hp_threshold`; si la definición no trae fases, sintetiza una con `definition.attacks`.
- `current_phase` define ataques, `move_speed_multiplier`, `damage_multiplier`, `cooldown_multiplier` y `max_repeats`.
- `attacks_in_range()` filtra por la fase activa y excluye un ataque repetido más de `max_repeats` veces.
- Al cruzar un umbral inicia una transición invulnerable durante `transition_beats`; `hit()` no entra durante la transición.
- Señales `phase_changed`, `phase_transition_started`, `phase_transition_finished`, `intro_started` e `intro_finished`.
- `begin_intro(beats)` ofrece una intro invulnerable opcional.
- `_configure_runner()` hereda `damage_multiplier` al runner; `mark_attack_used()` aplica `cooldown_multiplier`.
- No contiene la lógica de cada ataque; solo la secuencia.

### 5.4 `MinibossEnemy`

Implementado en `scripts/enemies/miniboss_enemy.gd` (F1-10).

- Extiende `BossEnemy`.
- `_can_transition()` devuelve `false`: un solo encuentro, sin transición.
- La definición de un minijefe no declara `phases`; `BossEnemy` sintetiza una fase única con `definition.attacks`.
- Entra al grupo `minibosses` desde `EnemyBase` según `definition.role`.

### 5.5 `Telegraph` (F1-04)

Implementado en `scripts/fx/telegraph.gd`. Es un `Node2D` que dibuja el aviso de un ataque a partir de `TelegraphDefinition`:

- `play(def, duration, facing)` muestra el aviso; `stop()` lo oculta; `duration <= 0` lo mantiene hasta `stop()`.
- Se coloca como hijo del atacante para heredar su transformación. Si `follow_attacker` está activo, se recoloca en el origen del atacante.
- Formas: `ARC`, `RECT`, `CIRCLE`, `CONE` y `LINE`.
  - `ARC`/`CONE`: radio = `size.x`, apertura = `arc_degrees`; `CONE` marca además los bordes radiales.
  - `CIRCLE`: radio = `size.x`.
  - `RECT`: `size` centrado en `offset`.
  - `LINE`: `size` es largo × grosor y sale del `offset` hacia `facing`.
- `pulse()` devuelve `1 - Conductor.beat_phase()` cuando `pulses_with_beat`; nunca modifica el reloj.
- `sector_points()` y `shape_rect()` exponen la geometría para pruebas y para que el `Hitbox` use la misma forma en F1-05.

---

## 6. Modelo de datos

### 6.1 `EnemyDefinition`

```gdscript
class_name EnemyDefinition
extends Resource

enum Role { COMMON, MINIBOSS, BOSS }

@export var id: StringName
@export var display_name: String = ""
@export_range(1, 6) var act: int = 1
@export var role: Role = Role.COMMON
@export var behavior_scene: PackedScene

@export_group("Estadísticas")
@export var max_hp: float = 30.0
@export var move_speed: float = 45.0
@export var chase_speed: float = 60.0
@export var gravity_scale: float = 1.0
@export var body_size: Vector2 = Vector2(12, 20)
@export var preferred_range: Vector2 = Vector2(0, 40)
@export var hover_height: float = 0.0
@export var stagger_resistance: float = 0.0
@export var knockback_resistance: float = 0.0
@export var echo_reward: int = 8

@export_group("Combate")
@export var attacks: Array[AttackDefinition] = []
@export var phases: Array[BossPhase] = []
@export var status_immunities: PackedStringArray = []

@export_group("Presentación")
@export var visual: EnemyVisualProfile
@export var reward: RewardDefinition
@export var tags: PackedStringArray = []
```

**Uso:** un `.tres` por enemigo. `behavior_scene` decide el arquetipo; `attacks` y `phases` deciden el moveset. `visual` y `reward` son opcionales pero recomendados. Si `reward` es `null`, se usa `echo_reward` como recompensa simple de echoes; si `reward` existe, tiene prioridad.

### 6.2 `AttackDefinition` y subclases

La clase base contiene lo común a todos los ataques:

```gdscript
class_name AttackDefinition
extends Resource

@export var id: StringName
@export var display_name: String = ""
@export var runner_scene: PackedScene

@export_group("Tiempos en beats")
@export var windup_beats: float = 1.0
@export var active_beats: float = 0.25
@export var recover_beats: float = 1.0
@export var cooldown_beats: float = 2.0

@export_group("Impacto")
@export var damage: float = 5.0
@export var knockback: float = 80.0
@export var heavy: bool = false
@export var status_effect: StatusEffectDefinition
@export var hitbox: HitboxDefinition

@export_group("Rango y selección")
@export var aim: Aim = Aim.TARGET
@export var range_min: float = 0.0
@export var range_max: float = 40.0
@export_range(0.0, 100.0) var weight: float = 1.0

@export_group("Presentación")
@export var telegraph: TelegraphDefinition
@export var sfx: AudioStream
@export var vfx_scene: PackedScene
```

Con `enum Aim { TARGET, FACING, SELF }` y los métodos `total_beats()`, `active_start_beat()`, `active_end_beat()`, `is_in_range(distance)`, `requires_hitbox()` y `validate()`.

Subclases:

```gdscript
class_name MeleeArcAttackDefinition   # arc_degrees
class_name SlamAttackDefinition       # radius, shockwave_scene, shockwave_delay_beats, shockwave_damage_multiplier
class_name LineAttackDefinition       # pull_force, pierce_walls, line_length(), line_width()
class_name ProjectileAttackDefinition # projectile, projectile_count, spread_degrees, spread_mode, spawn_offset, inherit_velocity
class_name DashAttackDefinition       # dash_distance, dash_duration_beats, stop_on_wall, diagonal, landing_telegraph
class_name ComboAttackDefinition      # steps: Array[AttackStep]
class_name TeleportAttackDefinition   # teleport_behind_target, teleport_distance, max_offset, invulnerable_during_teleport
```

`ProjectileAttackDefinition` no duplica datos del proyectil: referencia un `ProjectileDefinition`. `ComboAttackDefinition` y `ProjectileAttackDefinition` devuelven `requires_hitbox() == false`; el resto exige `hitbox`.

```gdscript
class_name AttackStep
extends Resource

@export var attack: AttackDefinition
@export var delay_beats: float = 0.0
@export_range(1, 8) var repeat: int = 1
```

Cada subclase añade sus reglas a `validate()` (por ejemplo, arco en `(0, 360]`, combo sin pasos, recursión directa o `max_offset >= teleport_distance`). El validador del catálogo (F1-12) reutiliza ese contrato.

**Regla:** si un ataque nuevo se puede describir combinando estas clases, no se crea código. Si necesita una mecánica nueva (por ejemplo, un rayo que rebota), se crea `BounceAttackDefinition` + `BounceAttack`, y se documenta.

### 6.3 `BossPhase`

```gdscript
class_name BossPhase
extends Resource

@export var display_name: String = ""
@export_range(0.0, 1.0) var hp_threshold: float = 1.0
@export var attacks: Array[AttackDefinition] = []
@export var move_speed_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var cooldown_multiplier: float = 1.0
@export var transition_beats: float = 2.0
@export var invulnerable_during_transition: bool = true
@export var music_intensity: float = 1.0
@export var telegraph_color_override: Color = Color.TRANSPARENT
@export_range(1, 8) var max_repeats: int = 2
```

Las fases se ordenan de mayor a menor `hp_threshold`. El jefe cambia cuando `hp / max_hp <= threshold`. `max_repeats` limita cuántas veces seguidas puede repetirse el mismo ataque.

### 6.4 `TelegraphDefinition`

```gdscript
class_name TelegraphDefinition
extends Resource

enum Shape { ARC, RECT, CIRCLE, CONE, LINE }

@export var shape: Shape = Shape.ARC
@export var color: Color = Color.WHITE
@export var size: Vector2 = Vector2(40, 20)
@export var offset: Vector2 = Vector2.ZERO
@export var arc_degrees: float = 90.0
@export var pulses_with_beat: bool = true
@export var fill_alpha: float = 0.25
@export var outline_alpha: float = 0.8
@export var follow_attacker: bool = true
```

Convención de tamaños: en `ARC`, `CIRCLE` y `CONE` el radio es `size.x`; en `RECT` y `LINE`, `size` es ancho × alto. El ataque muestra la forma durante el `windup` y la oculta al entrar en la ventana activa.

### 6.5 `HitboxDefinition`

```gdscript
class_name HitboxDefinition
extends Resource

enum ShapeKind { RECT, CIRCLE, CAPSULE }

@export var shape_kind: ShapeKind = ShapeKind.RECT
@export var size: Vector2 = Vector2(24, 16)
@export var radius: float = 16.0
@export var offset: Vector2 = Vector2.ZERO
@export var active_from_beats: float = 0.0
@export var active_to_beats: float = 0.25
@export var max_targets: int = 1
@export var hit_once_per_target: bool = true
```

`active_from_beats` y `active_to_beats` son relativos al inicio de la ventana activa. `max_targets = 0` significa sin límite.

### 6.6 `ProjectileDefinition`

```gdscript
class_name ProjectileDefinition
extends Resource

enum Motion { LINEAR, SINE, HOMING, ARC }

@export var id: StringName
@export var scene: PackedScene
@export var speed: float = 100.0
@export var lifetime: float = 4.0
@export var motion: Motion = Motion.LINEAR
@export var damage: float = 8.0
@export var knockback: float = 80.0
@export var status_effect: StatusEffectDefinition
@export var max_pierces: int = 0
@export var radius: float = 4.0
@export var color: Color = Color("#d7263d")
@export var gravity: float = 0.0
@export var homing_strength: float = 0.0
@export var sine_amplitude: float = 0.0
@export var sine_frequency: float = 1.0
@export var despawn_on_wall: bool = true
```

### 6.7 `StatusEffectDefinition`

```gdscript
class_name StatusEffectDefinition
extends Resource

enum Kind { SLOW, POISON, DISORIENT, PULL, BURN }

@export var id: StringName
@export var kind: Kind = Kind.SLOW
@export var duration: float = 1.5
@export var magnitude: float = 0.4
@export var max_stacks: int = 1
@export var tick_interval: float = 0.5
@export var damage_per_tick: float = 0.0
@export var color: Color = Color.WHITE
@export var icon: Texture2D
```

### 6.8 `RewardDefinition`

```gdscript
class_name RewardDefinition
extends Resource

enum Kind { ECHOES, ABILITY, UPGRADE, LORE }

@export var id: StringName
@export var kind: Kind = Kind.ECHOES
@export var amount: int = 0
@export var payload: StringName
@export var message: String = ""
@export var one_shot: bool = true
```

### 6.9 `EnemyVisualProfile`

```gdscript
class_name EnemyVisualProfile
extends Resource

@export var silhouette: StringName = &"humanoid"
@export var primary_color: Color = Color("#22222c")
@export var accent_color: Color = Color("#d7263d")
@export var outline_color: Color = Color("#0b0a12")
@export var glow_color: Color = Color("#d7263d")
@export var scale: Vector2 = Vector2.ONE
@export var draw_script: Script
```

Para el prototipo, `EnemyVisual` dibuja siluetas placeholder (humanoide, bestia, flotante, gigante, espectral, jefe) con los colores del perfil. El arte final se conecta después con `AnimatedSprite2D` o `Sprite2D` sin tocar la lógica.

### 6.10 `EnemyCatalog`

```gdscript
class_name EnemyCatalog
extends Resource

@export var enemies: Array[EnemyDefinition] = []

func find(id: StringName) -> EnemyDefinition
func ids() -> PackedStringArray
func validate() -> PackedStringArray
```

`EnemyDatabase` carga este catálogo al inicio y construye un índice por `id`. Es el único lugar donde se resuelven IDs. `EnemyCatalog.validate()` comprueba IDs vacíos, duplicados y delega en `EnemyDefinition.validate()`.

### 6.11 Contrato de validación (F1-01)

Todos los recursos implementan `validate() -> PackedStringArray` y devuelven una lista vacía cuando son válidos. Las reglas mínimas:

- IDs y nombres no vacíos en enemigos y ataques.
- `behavior_scene` nunca nulo; `runner_scene` nunca nulo en ataques.
- `max_hp > 0`; velocidades y recompensas no negativas.
- Comunes y minijefes no usan `phases`; los jefes las exigen.
- `range_max >= range_min`; `cooldown_beats >= 0`.
- Arcos en `(0, 360]`; proyectiles con `speed > 0` y `lifetime > 0`.
- `ProjectileAttackDefinition` exige `projectile`; `ComboAttackDefinition` exige pasos y no admite recursión directa.

`tests/enemy_data_test.tscn` valida estos recursos en modo *headless* (`ENEMY_DATA_TESTS_OK`). El validador completo del catálogo llega en F1-12.

---

## 7. Ejecución de ataques

### 7.1 Flujo

```mermaid
sequenceDiagram
    participant E as EnemyBase
    participant C as Conductor
    participant T as Telegraph
    participant A as AttackRunner
    participant H as Hitbox
    participant P as Player

    E->>C: nearest_beat()
    E->>A: create(definition)
    E->>T: show(definition.telegraph)
    A->>A: windup (beats)
    C-->>A: beat
    A->>H: activate(active window)
    H->>P: take_damage()
    A->>A: recover (beats)
    A->>T: hide()
    A-->>E: finished
```

### 7.2 `AttackBase`

```gdscript
class_name AttackBase
extends Node2D

enum Phase { IDLE, WINDUP, ACTIVE, RECOVER, DONE }

signal finished(attack: AttackBase)
signal hit_landed(target: Node, damage: float)

var definition: AttackDefinition
var attacker: Node2D
var target: Node2D
var facing := 1.0

func execute(owner: Node2D, attack_target: Node2D) -> bool
func advance(delta: float) -> void   # público para pruebas deterministas
func cancel() -> void
func configure_hitbox(hitbox: Hitbox) -> void
```

Implementado en `scripts/enemies/attacks/attack_base.gd` (F1-05):

- Las fases se miden en beats convertidos con `Conductor.sec_per_beat`.
- `WINDUP`: crea `Telegraph` si la definición lo trae y lo mantiene durante la preparación.
- `ACTIVE`: oculta la telegrafía, crea el `Hitbox` enemigo y lo activa durante `active_beats`.
- `RECOVER`: desactiva y libera el hitbox; el enemigo queda vulnerable.
- Al terminar emite `finished` y se libera. `cancel()` hace lo mismo al aturdir o morir.
- `runner_scene` debe apuntar al runner concreto en los recursos de contenido. `AttackFactory` (`scripts/enemies/attacks/attack_factory.gd`) puede resolverlo por tipo cuando falta, pero el validador exige que esté declarado.
- `damage_multiplier` (F1-10) escala el daño del hitbox; los jefes lo fijan por fase.
- `EnemyBase._configure_runner()` permite que jefes ajusten el runner antes de ejecutarlo.
- `EnemyBase` gestiona el cooldown por `attack.id` y solo elige ataques listos (`pick_attack()`).

### 7.3 `MeleeArcAttack`

Implementado en `scripts/enemies/attacks/melee_arc_attack.gd`.

1. El `Telegraph` de arco se muestra durante `windup`.
2. En `active`, el `Hitbox` usa la forma y el `offset` de `HitboxDefinition`, orientados por `facing`.
3. Daña una vez por objetivo (`hit_once_per_target`).
4. En `recover`, el enemigo queda vulnerable.

### 7.4 `SlamAttack`

Implementado en `scripts/enemies/attacks/slam_attack.gd`.

1. La telegrafía es circular.
2. En `active`, el hitbox es un círculo centrado en el atacante con `radius` de la definición.
3. La onda de choque (`shockwave_scene`) y el daño secundario quedan pendientes; `shockwave_damage_multiplier` aún no se usa.
4. La recuperación suele ser más larga que la de un ataque ligero (dato, no código).

### 7.5 `LineAttack`

Implementado en `scripts/enemies/attacks/line_attack.gd`.

1. La telegrafía es una `LINE` que sale del atacante hacia `facing`.
2. En `active`, el hitbox es un rectángulo de `size.x` de largo y `size.y` de grosor, centrado a media longitud.
3. `pull_force` y `pierce_walls` están en la definición; su efecto llega con el pulido de actos.
4. No atraviesa paredes mientras `pierce_walls` sea falso (recorte por *raycast* pendiente).

### 7.6 `ProjectileAttack`

Implementado en `scripts/enemies/attacks/projectile_attack.gd`.

1. En el primer instante de `active` llama a `fire()`.
2. `fire()` crea `projectile_count` proyectiles con `spawn_offset` y la dispersión de la definición (`EVEN` o `RANDOM`).
3. La dirección base sale de `aim`: `TARGET` apunta al jugador, `FACING` usa el lado del atacante y `SELF` dispara hacia arriba.
4. Los proyectiles sobreviven al runner; el ataque no los libera en `_cleanup()`.
5. Emite `projectiles_fired(projectiles)` para pruebas y VFX.
6. `inherit_velocity` suma la velocidad del atacante al proyectil.

#### 7.6.1 `Projectile`

Implementado en `scripts/combat/projectile.gd`, con pool en `scripts/combat/projectile_pool.gd`.

- `Area2D` en la capa `projectile`; `monitorable = true` para que detecte también cuerpos estáticos (paredes) en Godot 4.7.
- `configure(def, team, direction, source, homing_target)` fija datos, máscara, forma y velocidad; puede llamarse antes de entrar al árbol.
- Movimiento: `LINEAR`, `SINE`, `HOMING` (gira hacia el objetivo con `homing_strength`) y `ARC` (aplica `gravity`).
- Detección por señales y sondeo explícito; deduplica por instancia.
- Daño con `hit(dmg, from_dir, heavy)` y degradación a `take_damage(int)`. Estado alterado solo si el objetivo implementa `apply_status()`.
- Se apaga por `lifetime`, por impacto (salvo `max_pierces`), por pared (`despawn_on_wall`) o por salir de `bounds`.
- `ProjectilePool.acquire()` reutiliza instancias; `release()` las saca del árbol y las guarda; `clear()` las libera.

### 7.7 `DashAttack`

Implementado en `scripts/enemies/attacks/dash_attack.gd`.

1. La dirección se fija en `_begin_windup()` (horizontal o diagonal según `diagonal`) y no persigue durante el dash.
2. La ventana `ACTIVE` dura `dash_duration_beats` (no `active_beats`) y recorre `dash_distance` a velocidad constante.
3. El hitbox heredado permanece activo durante todo el desplazamiento.
4. Con `stop_on_wall`, `test_move()` detiene el avance antes de atravesar una pared; el ataque sigue su curso.
5. `landing_telegraph` queda como gancho visual para el pulido por acto.

### 7.8 `ComboAttack`

Implementado en `scripts/enemies/attacks/combo_attack.gd`.

1. No tiene hitbox propio: encadena `AttackStep` con `AttackFactory`.
2. Cada paso respeta su `delay_beats` y su `repeat`; los hijos conservan su propia telegrafía, hitbox y recuperación.
3. Los runners hijos se añaden al combo con `set_process(false)` y el combo los avanza manualmente para controlar el ritmo.
4. El combo termina cuando se agotan los pasos o se cancela; `cancel()` interrumpe también al hijo en curso.
5. La señal `finished` llega a `EnemyBase`, que devuelve al enemigo a `CHASE`.

### 7.9 `TeleportAttack`

Implementado en `scripts/enemies/attacks/teleport_attack.gd`.

1. Durante el `windup` el enemigo permanece en su sitio y se calcula el destino.
2. El destino queda detrás del objetivo (`teleport_behind_target`) a `teleport_distance`, limitado por `max_offset`.
3. Al entrar en `ACTIVE`, el cuerpo salta al destino, se orienta al objetivo y recién entonces se activa el hitbox heredado.
4. `invulnerable_during_teleport` se delega a `attacker.set_invulnerable(bool)` si existe; si no, el runner sigue sin invulnerabilidad real.
5. El límite de arena queda como gancho pendiente para los jefes que lo necesiten.

---

## 8. Máquina de estados

```mermaid
stateDiagram-v2
    [*] --> SPAWN
    SPAWN --> IDLE
    IDLE --> PATROL
    IDLE --> CHASE
    PATROL --> CHASE: jugador en rango
    CHASE --> WINDUP: ataque seleccionado
    WINDUP --> ACTIVE: fin del windup
    ACTIVE --> RECOVER: fin de la ventana activa
    RECOVER --> CHASE: fin de la recuperación
    CHASE --> STAGGER: golpe pesado
    WINDUP --> STAGGER: golpe pesado interrumpible
    STAGGER --> CHASE: fin del aturdimiento
    CHASE --> PHASE: umbral de vida
    PHASE --> CHASE: transición terminada
    CHASE --> DEAD: vida <= 0
    DEAD --> [*]
```

### Reglas

- `WINDUP`, `ACTIVE` y `RECOVER` se miden en beats. El enemigo no elige un ataque nuevo hasta que termina `RECOVER`.
- `STAGGER` solo se aplica si el ataque recibido es `heavy` y el enemigo no tiene superarmadura para ese ataque.
- `PHASE` solo existe en jefes; durante la transición son invulnerables y no atacan.
- `DEAD` desactiva colisiones, IA y señales duplicadas; emite la recompensa una vez.
- Si el jugador desaparece o muere, el enemigo vuelve a `IDLE`/`PATROL` y no genera errores.

### Temporización

```gdscript
func _on_beat(beat_index: int) -> void:
    if state == State.WINDUP:
        _windup_beats_left -= 1
        if _windup_beats_left <= 0:
            _enter_state(State.ACTIVE)
    elif state == State.ACTIVE:
        _active_beats_left -= 1
        if _active_beats_left <= 0:
            _enter_state(State.RECOVER)
    elif state == State.RECOVER:
        _recover_beats_left -= 1
        if _recover_beats_left <= 0:
            _enter_state(State.CHASE)
```

Para tiempos fraccionarios (0.5 beats), no basta con contar beats enteros. Se acumula `delta / Conductor.sec_per_beat` y se compara con los valores de la definición. El ejemplo anterior es conceptual; la implementación final debe soportar fracciones.

---

## 9. Telegrafía y legibilidad

### 9.1 Responsabilidades

- `Telegraph` es un `Node2D` hijo del enemigo o del ataque.
- Se configura con `TelegraphDefinition`.
- Dibuja la forma y la anima con `Conductor.beat_phase()`.
- Se muestra al iniciar el windup y se oculta al terminar el active.
- No aplica daño; solo comunica.

### 9.2 Formas

| Forma | Uso | Ejemplo |
|---|---|---|
| `ARC` | Arcos y tajos | Diablillo, Espectro, Verdugo |
| `RECT` | Franjas lineales | Flagelante, Capataz, Alguacil |
| `CIRCLE` | Impactos en área | Krampus, Coloso, Pazuzu |
| `CONE` | Alientos y abanicos | Tifón, Oráculo |
| `LINE` | Láseres y estocadas | LuzBell, Randall |

### 9.3 Colores por tipo

| Tipo | Color base | Notas |
|---|---|---|
| Físico | Blanco cálido / naranja | Armas y golpes |
| Hielo / slow | Azul pálido | Flagelante |
| Abismo / arcano | Violeta / turquesa | Cthulhu, Oráculo |
| Fuego / magma | Naranja / rojo | Acto III y V |
| Plaga / veneno | Verde | Acto IV |
| Sombra / vacío | Carmesí / negro | Acto VI |
| Eléctrico / celestial | Cian / dorado | LuzBell |

**Accesibilidad:** no depender solo del color. Cada ataque debe tener una forma y, si es posible, un icono o un patrón de pulso distinto. Añadir una opción para reducir el *flash* y la opacidad de los VFX.

### 9.4 Reglas de legibilidad

- El *telegraph* debe ser visible al menos 0.5 beat antes del daño; los ataques pesados, 1 beat o más.
- El *telegraph* no debe quedar oculto por el cuerpo del enemigo, otros enemigos o VFX.
- Si hay varios enemigos, los *telegraphs* se priorizan visualmente; los comunes pueden usar un contorno más fino.
- La ventana activa puede tener un destello más intenso, pero no debe confundirse con el windup.
- La recuperación no necesita *telegraph*; el enemigo debe verse claramente vulnerable (postura baja, arma en el suelo, humo disipándose).

---

## 10. Estados alterados

### 10.1 Tipos

| Estado | Efecto | Ejemplos |
|---|---|---|
| `SLOW` | Reduce velocidad de movimiento y/o cadencia | Flagelante, Oráculo, Escupe-Esporas |
| `POISON` | Daño en el tiempo o reducción de curación | Zángano, Escupe-Esporas, Alguacil |
| `DISORIENT` | Distorsión visual y reducción de precisión | Oráculo, Cthulhu, Tejedor, Randall |
| `PULL` | Atrae al jugador hacia el enemigo | Capataz, Krampus, Cthulhu |
| `BURN` | Daño breve y VFX de fuego | Tifón, Acto V |

### 10.2 Contrato con el jugador (implementado en F1-08)

`scripts/combat/status_effect.gd` implementa el contrato:

```gdscript
# Cualquier ataque o proyectil puede hacer:
if target.has_method("apply_status"):
    target.apply_status(effect)

# El jugador implementa:
func apply_status(effect: StatusEffectDefinition) -> StatusEffect:
    return StatusEffect.apply_to(self, effect)
```

- `StatusEffect.apply_to(target, def, source)` crea un nodo hijo del objetivo.
- Reutiliza un estado existente con el mismo `id` y suma acumulaciones hasta `max_stacks`.
- Duración y ticks avanzan en `_physics_process`; `step(delta)` permite pruebas deterministas.
- `SLOW` fija `set_status_speed_scale(1 - magnitude * stacks)`.
- `PULL` calcula una velocidad hacia `source` y la entrega con `set_status_pull()`.
- `DISORIENT` activa `set_status_disoriented(true)`.
- `POISON` y `BURN` aplican `damage_per_tick * stacks` cada `tick_interval` con `take_damage(int)`.
- Al expirar restaura velocidad 1, pull cero y desorientación falsa.
- Si el objetivo no expone los métodos `set_status_*`, el estado no altera movimiento; nunca rompe el combate.

El jugador ya lee `status_speed_scale`, `status_pull` y `status_disoriented` en su movimiento. Los enemigos que quieran recibir estados del jugador deben implementar los mismos tres métodos `set_status_*` y `take_damage`.

- El enemigo no modifica directamente `GameState.hp` ni la velocidad del jugador.
- Los estados tienen un límite de stacks y una duración; no se acumulan indefinidamente.
- Los jefes pueden ser inmunes a `PULL` o `DISORIENT`; se declarará en `status_immunities` cuando exista el control de inmunidades (F1-10).

### 10.3 Representación

- El estado debe ser visible: icono sobre el jugador, tinte suave, partículas o barra.
- No usar solo un cambio de color; añadir un icono o un patrón.
- El HUD puede mostrar los estados activos; es responsabilidad del sistema del jugador/HUD.

---

## 11. Jefes y fases

### 11.1 `BossEnemy`

```gdscript
class_name BossEnemy
extends EnemyBase

@export var phases: Array[BossPhase] = []
@export var min_attack_cooldown_beats: float = 2.0
@export var max_repeat_same_attack: int = 2

var phase_index: int = 0
var _last_attack_id: StringName = &""
var _repeat_count: int = 0
var _cooldown_beats_left: float = 0.0

func _select_attack() -> AttackDefinition:
    var phase := phases[phase_index]
    var candidates := phase.attacks.filter(func(a: AttackDefinition) -> bool:
        var dist := global_position.distance_to(player.global_position)
        return dist >= a.range_min and dist <= a.range_max
    )
    if candidates.is_empty():
        return null
    # Evitar repetir demasiado el mismo ataque.
    var filtered := candidates.filter(func(a: AttackDefinition) -> bool:
        return a.id != _last_attack_id or _repeat_count < max_repeat_same_attack
    )
    return (filtered if not filtered.is_empty() else candidates).pick_random()

func _change_phase() -> void:
    phase_index += 1
    _enter_state(State.PHASE)
    # Invulnerabilidad, VFX, señal de HUD y música.
```

### 11.2 Reglas de fases

- Las fases se ordenan de mayor a menor `hp_threshold`.
- La transición es invulnerable y visible; el jefe no ataca durante `transition_beats`.
- La fase puede cambiar la velocidad, el daño, el cooldown, la lista de ataques y la intensidad musical.
- No se añaden ataques nuevos en una fase si eso rompe la legibilidad del acto; se puede aumentar la frecuencia o combinarlos.
- La barra de jefe se actualiza con `boss_health_changed`.
- La muerte emite `boss_defeated` una sola vez y dispara la recompensa/final.

### 11.3 Selección de ataques

- Filtrar por rango (`range_min`/`range_max`).
- Filtrar por fase.
- Evitar repetir el mismo ataque más de `max_repeat_same_attack` veces.
- Respetar el cooldown global y el cooldown por ataque.
- Si no hay candidatos, el jefe se reposiciona o espera; nunca se queda bloqueado.
- Para ataques de teletransporte, validar la posición antes de ejecutar.

### 11.4 Randall Flagg y el corte de música

El ataque “Terror Nocturno” corta la música. **No se debe detener `Conductor` ni `AudioStreamPlayer`**, porque el reloj de beats se desincroniza. Implementación correcta:

- Bajar el volumen del bus de música con un *tween* rápido (o silenciar el bus).
- Mantener `AudioStreamPlayer.playing = true` y `Conductor.song_position` avanzando.
- Durante el asedio, los ataques siguen usando `Conductor.beat`.
- Al terminar, restaurar el volumen y la intensidad musical.
- Añadir una prueba que verifique que `Conductor.beat_index` sigue avanzando durante el silencio.

---

## 12. Spawns y encuentros

### 12.1 `EnemyDatabase`

Implementado en `scripts/enemies/enemy_database.gd` (F1-09) como índice estático:

```gdscript
class_name EnemyDatabase
extends RefCounted

static func register(definition: EnemyDefinition) -> bool
static func load_catalog(catalog: EnemyCatalog) -> PackedStringArray
static func find(id: StringName) -> EnemyDefinition
static func has(id: StringName) -> bool
static func ids() -> PackedStringArray
static func all() -> Array[EnemyDefinition]
static func count() -> int
static func validate() -> PackedStringArray
static func clear() -> void
```

- `register()` rechaza definiciones nulas o sin `id`.
- `load_catalog()` reemplaza el índice con las entradas del catálogo.
- `EnemyFactory` (`scripts/enemies/enemy_factory.gd`) instancia `behavior_scene`, asigna `definition` antes de entrar al árbol y coloca el cuerpo.
- Los IDs se resuelven solo aquí; las tareas de contenido deben registrar sus definiciones (o cargar un `EnemyCatalog`).
- Escenas base de arquetipo en `scenes/enemies/`: `melee_enemy.tscn`, `heavy_enemy.tscn`, `ranged_enemy.tscn`, `flying_enemy.tscn`, `charger_enemy.tscn`.
- **Catálogo externo:** `catalog.tres` debe contener referencias `ExtResource` a `data/enemies/act_*/*.tres`, no copias embebidas. Tras editar o añadir una definición, reconstruirlo con:
  ```bash
  godot --headless --path . res://tools/rebuild_catalog.tscn
  ```

### 12.2 Spawns en el nivel

- Los comunes usan la leyenda de letras del mapa ASCII (`enemy_legend`); si el ID no está registrado se usa el ninja provisional.
- `spawns` para minijefes y jefes queda pendiente de las tareas de contenido.
- La puerta de arena se cierra al iniciar el encuentro y se abre al morir el enemigo.
- `enemies_alive` se actualiza con la señal `died`, no con `tree_exited`, para evitar dobles decrementos al liberar el nivel.

### 12.3 Encuentros y oleadas

Para el prototipo, cada jefe/minijefe es un encuentro único. Si más adelante se añaden oleadas:

- `EncounterDefinition` con lista de oleadas, spawns, puerta y música.
- `EncounterManager` escucha `died` y avanza de oleada.
- No se crea un script por encuentro; se usan datos.

---

## 13. Recompensas y desbloqueos

### 13.1 `RewardService`

Implementado en `scripts/enemies/reward_service.gd` (F1-11).

`RewardService.grant(reward, player)` es el único punto de entrega:

- `ECHOES` → `GameState.add_echoes(amount)`.
- `ABILITY`/`UPGRADE` → `player.unlock_progression_reward(payload)`; si no hay jugador compatible, avisa y devuelve `false` sin aplicar nada.
- `LORE` → `GameState.message.emit(message)`.
- `one_shot` se registra por `id` (o por una clave derivada si falta) y evita entregas duplicadas.
- `has_delivered()`, `delivered_count()` y `reset()` para HUD, pruebas y nueva partida.

`EnemyBase._grant_rewards()` llama al servicio con `get_player()` y solo emite `reward_granted` si la entrega fue efectiva. Si la definición no trae `reward`, usa `echo_reward` como antes.

### 13.2 Recompensas de progresión

| Enemigo / hito | ID canónico | Recompensa visible | Estado |
|---|---|---|---|
| Capataz de las Cadenas (I, minijefe) | `detonation` | Detonación Fénix | Confirmado |
| Krampus (I, jefe) | `tactical_headphones` | Audífonos Tácticos | Confirmado |
| Cthulhu (II, jefe) | `propulsor_boots` | Botas con Propulsores | Confirmado |
| Sala secreta de los Actos II/III | `reinforced_suit` | Traje Reforzado | Confirmado |
| Tifón (III, jefe) | `resonant_dagger` | Daga Resonante | Confirmado |
| Pazuzu (IV, jefe) | `fireproof_bracers` | Brazaletes Ignífugos | Confirmado |
| Altar oculto del Acto V | `phoenix_overload` | Módulo Sobrecarga | Confirmado |
| LuzBell (V, jefe) | — | Progreso al Acto VI | Jefe confirmado; drop por definir |
| Randall Flagg (VI, jefe final) | — | Final del juego | Confirmado |

**Módulo Sobrecarga:** se obtiene en el altar/desafío opcional del Averno, no como drop de LuzBell. Se mantiene fuera de la tabla de drops de jefe.

**Orden de jefes confirmado:** Krampus (I) → Cthulhu (II) → Tifón (III) → Pazuzu (IV) → LuzBell (V) → Randall Flagg (VI). El Eco del Fénix Caído es el minijefe previo a Randall en el Acto VI.

**Importante:** la implementación del efecto de la recompensa es del sistema del jugador (`scripts/player.gd`). Los enemigos solo conceden el ID y el mensaje. Los IDs deben coincidir exactamente con las claves de `GameState.abilities`.

---

## 14. Rendimiento

### 14.1 Reglas

- **Recursos compartidos:** un `.tres` por enemigo/ataque, no una copia por instancia.
- **Pool de proyectiles:** preasignar 32–64 proyectiles por tipo; reutilizar; no instanciar por disparo.
- **Apagado fuera de pantalla:** si un enemigo no es visible y no es jefe, desactivar IA y animaciones; reactivar al entrar.
- **Caché del jugador:** obtenerlo una vez en `_ready` y actualizarlo si cambia de escena.
- **Evitar `get_nodes_in_group` por frame:** usar señales o listas cacheadas.
- **Límite de VFX:** máximo de partículas por ataque; los jefes pueden tener más, pero con presupuesto.
- **Telegrafía:** actualizar el *shader*/alpha solo cuando cambie el beat o con una frecuencia limitada; no recalcular geometría cada frame si es estática.
- **Física:** los hitboxes se activan solo durante la ventana activa; no dejar `Area2D` monitorizando todo el tiempo.
- **Dibujo procedural:** para el prototipo es aceptable; para el arte final, usar sprites/AnimationPlayer y evitar `_draw` costoso.

### 14.2 Presupuesto orientativo

- 30 enemigos comunes + 10 proyectiles + VFX a 60 FPS en el hardware objetivo.
- Un jefe + VFX a 60 FPS.
- Sin picos de más de 16 ms por frame en el peor caso del acto.
- Medir con el profiler de Godot en la arena de estrés.

---

## 15. Depuración y pruebas

### 15.1 Arena de enemigos

La arena existe desde **F0-02** en `scenes/debug/enemy_arena.tscn`. Se ejecuta directamente, sin pasar por el nivel ASCII:

```bash
godot --path . res://scenes/debug/enemy_arena.tscn
```

Estado actual (F1-12):

- Arena plana de 960 × 320 con suelo, paredes y tres puntos de aparición.
- Reutiliza el jugador real, el HUD, Coda y el reloj de `Conductor`.
- `_spawn_enemy()` usa `EnemyFactory` si `EnemyDatabase` tiene `kurogane_ninja`; si no, cae al ninja provisional.
- Teclas: `F1` reinicia, `F2`/`N` invoca en el ratón, `F3` limpia, `F4` cura y recoloca, `F5` cambia el objetivo del overlay y `F6` lo oculta.
- Panel de depuración con número de enemigos, invocados y FPS.
- `EnemyDebugOverlay` (`scripts/debug/enemy_debug_overlay.gd`) muestra ID, HP, estado, ataque actual, cooldown, posición y fase de jefe del objetivo.

### 15.1.1 Arena del Acto I (F2-04)

`scenes/debug/act1_arena.tscn` monta la vertical slice completa:

- Carga `data/enemies/catalog.tres` en `EnemyDatabase`.
- Ronda 1: 2 diablillos, flagelante y verdugo.
- Ronda 2: Capataz de las Cadenas (recompensa `detonation`).
- Ronda 3: Krampus (dos fases, recompensa `tactical_headphones`).
- Al limpiar la última ronda muestra “Acto I completado”.
- `F1` reinicia, `F2` salta de ronda, `F5`/`F6` controlan el overlay.

Pendiente para tareas de contenido:

- Elegir cualquier `EnemyDefinition` del catálogo por ID desde la arena.
- Instanciar 1, 3 o 10 copias.
- Activar/desactivar hitboxes y *telegraphs*.
- Congelar el beat, avanzar un beat y cambiar la velocidad del tiempo.
- Hacer al jugador invulnerable o inmóvil.
- Probar el corte de música de Randall sin detener el reloj.

### 15.2 Validación automática

Estas pruebas de humo se ejecutan como escena:

```bash
godot --headless --path . res://tests/enemy_data_test.tscn    # ENEMY_DATA_TESTS_OK (F1-01)
godot --headless --path . res://tests/enemy_base_test.tscn    # ENEMY_BASE_TESTS_OK (F1-02)
godot --headless --path . res://tests/combat_hitbox_test.tscn # COMBAT_HITBOX_TESTS_OK (F1-03)
godot --headless --path . res://tests/telegraph_test.tscn    # TELEGRAPH_TESTS_OK (F1-04)
godot --headless --path . res://tests/attack_test.tscn       # ATTACK_TESTS_OK (F1-05)
godot --headless --path . res://tests/projectile_test.tscn   # PROJECTILE_TESTS_OK (F1-06)
godot --headless --path . res://tests/advanced_attack_test.tscn # ADVANCED_ATTACK_TESTS_OK (F1-07)
godot --headless --path . res://tests/status_effect_test.tscn   # STATUS_EFFECT_TESTS_OK (F1-08)
godot --headless --path . res://tests/enemy_database_test.tscn  # ENEMY_DATABASE_TESTS_OK (F1-09)
godot --headless --path . res://tests/boss_enemy_test.tscn     # BOSS_TESTS_OK (F1-10)
godot --headless --path . res://tests/reward_service_test.tscn # REWARD_SERVICE_TESTS_OK (F1-11)
godot --headless --path . res://tests/enemy_validation_test.tscn # ENEMY_VALIDATION_TESTS_OK (F1-12)
godot --headless --path . res://tests/debug_overlay_test.tscn   # DEBUG_OVERLAY_TESTS_OK (F1-12)
godot --headless --path . res://tests/validate_enemies.tscn     # ENEMY_VALIDATION_OK (F1-12)
godot --headless --path . res://tests/act1_commons_test.tscn    # ACT1_COMMONS_TESTS_OK (F2-01)
godot --headless --path . res://tests/capataz_test.tscn         # CAPATAZ_TESTS_OK (F2-02)
godot --headless --path . res://tests/krampus_test.tscn         # KRAMPUS_TESTS_OK (F2-03)
godot --headless --path . res://tests/act1_arena_test.tscn      # ACT1_ARENA_TESTS_OK (F2-04)
godot --headless --path . res://tests/act2_commons_test.tscn    # ACT2_COMMONS_TESTS_OK (F3-01)
godot --headless --path . res://tests/act3_commons_test.tscn    # ACT3_COMMONS_TESTS_OK (F3-02)
godot --headless --path . res://tests/act4_commons_test.tscn    # ACT4_COMMONS_TESTS_OK (F3-03)
godot --headless --path . res://tests/act5_commons_test.tscn    # ACT5_COMMONS_TESTS_OK (F3-04)
godot --headless --path . res://tests/act6_commons_test.tscn    # ACT6_COMMONS_TESTS_OK (F3-05)
godot --headless --path . res://tests/profeta_test.tscn         # PROFETA_TESTS_OK (F4-01)
godot --headless --path . res://tests/heraldo_test.tscn         # HERALDO_TESTS_OK (F4-02)
godot --headless --path . res://tests/alguacil_test.tscn        # ALGUACIL_TESTS_OK (F4-03)
godot --headless --path . res://tests/carcelero_test.tscn       # CARCELERO_TESTS_OK (F4-04)
godot --headless --path . res://tests/eco_fenix_test.tscn       # ECO_FENIX_TESTS_OK (F4-05)
godot --headless --path . res://tests/cthulhu_test.tscn         # CTHULHU_TESTS_OK (F5-01)
godot --headless --path . res://tests/tifon_test.tscn           # TIFON_TESTS_OK (F5-02)
godot --headless --path . res://tests/pazuzu_test.tscn          # PAZUZU_TESTS_OK (F5-03)
godot --headless --path . res://tests/luzbell_test.tscn         # LUZBELL_TESTS_OK (F5-04)
godot --headless --path . res://tests/randall_test.tscn         # RANDALL_TESTS_OK (F5-05)
godot --headless --path . res://tests/balance_test.tscn         # BALANCE_TESTS_OK (F6-01)
godot --headless --path . res://tests/performance_stress_test.tscn # PERF_STRESS_OK (F6-02)
godot --headless --path . res://tests/accessibility_test.tscn      # ACCESSIBILITY_TESTS_OK (F6-03)
```

`tests/validate_enemies.tscn` (F1-12) se ejecuta en modo *headless* y comprueba:

- IDs únicos y no vacíos.
- `behavior_scene` instanciable y con script que extiende `EnemyBase`.
- `attacks` no vacío en comunes, minijefes y jefes (según `EnemyDefinition.validate()`).
- Cada ataque tiene `runner_scene`, `telegraph` y tiempos válidos.
- Los ataques de proyectil validan su `ProjectileDefinition`.
- Los ataques de arco tienen `arc_degrees` en rango.
- Las fases están ordenadas de mayor a menor umbral y tienen al menos un ataque.
- Las recompensas `ABILITY`/`UPGRADE` usan un payload canónico y `LORE` trae mensaje.
- No hay IDs duplicados.

Ejemplo de ejecución:

```bash
godot --headless --path . res://tests/validate_enemies.tscn
```

### 15.3 Pruebas manuales

- Aplicar las plantillas `QA-MELEE`, `QA-RANGED`, `QA-FLYING`, `QA-CHARGER`, `QA-HEAVY`, `QA-MINIBOSS` y `QA-BOSS` del plan.
- Probar cada enemigo a 1.0x y 0.6x de velocidad.
- Probar con el jugador muerto, fuera de la arena y en modo invulnerable.
- Probar 3–5 instancias simultáneas.
- Probar el reinicio del nivel y la muerte del jefe.
- Revisar la consola: sin errores ni advertencias repetidas.

---

## 16. Convenciones de código

- **Idioma:** identificadores en inglés; comentarios y documentación en español. Es la convención actual del proyecto.
- **Archivos:** un `class_name` por archivo; el nombre del archivo coincide con la clase en `snake_case`.
- **Tipos:** usar tipos estáticos (`var hp: float`, `Array[AttackDefinition]`), evitar `Variant` innecesario.
- **Nombres:** `PascalCase` para clases, `snake_case` para variables/funciones, `SCREAMING_SNAKE_CASE` para constantes, `StringName` para IDs.
- **Señales:** en pasado (`died`, `attack_finished`, `phase_changed`); métodos en imperativo (`start_attack`, `apply_damage`).
- **Recursos:** `@export` para todo lo tuneable; agrupar con `@export_group`.
- **Números mágicos:** no en scripts; en `.tres` o constantes con nombre.
- **IDs:** nunca usar un `match` sobre `enemy.id` en código compartido. Si hace falta un comportamiento especial, usar una propiedad del recurso o una subclase.
- **Dependencias:** los enemigos no deben depender del HUD ni de Coda; solo emiten señales.
- **Errores:** usar `push_error` para fallos de configuración y `push_warning` para degradaciones (por ejemplo, estado no soportado por el jugador).
- **Formato:** tabs, como el código existente; líneas de hasta ~100 caracteres; comentarios solo donde aportan.

### 16.1 Mapa de archivos

| Ruta | Responsabilidad |
|---|---|
| `scripts/enemies/enemy_base.gd` | Vida, estados, knockback, grupos, señales, recompensas y dibujo base. |
| `scripts/enemies/archetypes/` | `MeleeEnemy`, `HeavyEnemy`, `RangedEnemy`, `FlyingEnemy`, `ChargerEnemy`. |
| `scripts/enemies/boss_enemy.gd` | Fases, transiciones, intro y selección de ataques de jefe. |
| `scripts/enemies/miniboss_enemy.gd` | Minijefe de una sola fase. |
| `scripts/enemies/attacks/` | `AttackBase`, `MeleeArcAttack`, `SlamAttack`, `LineAttack`, `ProjectileAttack`, `DashAttack`, `ComboAttack`, `TeleportAttack`, `AttackFactory`. |
| `scripts/enemies/data/` | Recursos y clases de datos (`EnemyDefinition`, ataques, fases, recompensas, visual). |
| `scripts/enemies/enemy_database.gd` | Índice de definiciones por `id`. |
| `scripts/enemies/enemy_factory.gd` | Instanciación desde `behavior_scene`. |
| `scripts/enemies/reward_service.gd` | Entrega de echoes, desbloqueos y lore. |
| `scripts/enemies/enemy_validator.gd` | Validación de catálogo y definiciones. |
| `scripts/combat/` | `Hitbox`, `Hurtbox`, `Projectile`, `ProjectilePool`, `StatusEffect`, capas. |
| `scripts/fx/telegraph.gd` | Telegrafía data-driven. |
| `scripts/debug/enemy_arena.gd` | Arena ejecutable y teclas F1–F6. |
| `scripts/debug/act1_arena.gd` | Vertical slice del Acto I por rondas (F2-04). |
| `scripts/debug/enemy_debug_overlay.gd` | Overlay con estado/HP/ataque/fase. |
| `scenes/enemies/` | Escenas base de arquetipos, jefe y minijefe. |
| `tools/rebuild_catalog.tscn` | Reconstruye `catalog.tres` con referencias externas. |
| `tools/run_all_tests.ps1` | Ejecuta las 37 escenas headless con timeout máximo por prueba. |
| `docs/BALANCE_ENEMIGOS.md` | Tabla de balance y tuning por acto (F6-01). |
| `docs/REPORTE_RENDIMIENTO.md` | Reporte de estrés de 32 enemigos y pool (F6-02). |
| `docs/QA_ENEMIGOS.md` | Checklist firmado de QA y cobertura 37/37 (F6-04). |
| `tests/` | Pruebas headless y `validate_enemies.tscn`. |

---

## 17. Cómo añadir un enemigo nuevo

1. **Elegir arquetipo.** ¿Se acerca y golpea? `MeleeEnemy`. ¿Es pesado? `HeavyEnemy`. ¿Mantiene distancia? `RangedEnemy`. ¿Vuela? `FlyingEnemy`. ¿Embiste? `ChargerEnemy`. ¿Es jefe/minijefe? `BossEnemy`/`MinibossEnemy`.
2. **Crear la definición.** Duplicar un `.tres` similar en `data/enemies/<acto>/`; cambiar `id`, nombre, HP, velocidades, rango, recompensa y `behavior_scene`.
3. **Crear o reutilizar ataques.** Duplicar un `.tres` de ataque similar; ajustar tiempos, daño, rango, *telegraph*, hitbox, proyectil y estado. Asignar `runner_scene` (el validador lo exige).
4. **Asignar ataques.** Añadirlos a `definition.attacks`; para jefes, repartirlos en `phases` ordenadas de mayor a menor `hp_threshold`.
5. **Configurar visual.** Asignar `EnemyVisualProfile` o un `AnimatedSprite2D` si ya existe arte.
6. **Registrar.** Añadir la definición al catálogo reconstruyéndolo desde los `.tres` externos:
   ```bash
   godot --headless --path . res://tools/rebuild_catalog.tscn
   ```
   Para contenido por acto también se puede llamar `EnemyDatabase.register(definition)` en tiempo de ejecución.
7. **Asignar al nivel.** Añadir la letra/ID a `enemy_legend` del nivel; el ID debe existir en `EnemyDatabase` para que `EnemyFactory` lo instancie.
8. **Validar.** Ejecutar `tests/validate_enemies.tscn` (catálogo) y `tests/enemy_validation_test.tscn` (reglas del validador).
9. **Probar.** Arena (`F5`/`F6` para el overlay) + plantilla de QA del arquetipo + prueba en el nivel real.
10. **Documentar.** Añadir la fila al catálogo del plan y, si aporta una mecánica nueva, una sección en este documento.

**No crear** un script `enemigo_x.gd` si el enemigo se puede describir con un arquetipo y datos. Esa es la principal fuente de redundancia que este diseño evita.

### 17.1 Definición de terminado para un enemigo de contenido

- [ ] Definición `.tres` con `id` único y `behavior_scene` que extiende `EnemyBase`.
- [ ] Ataques con `runner_scene`, `telegraph`, tiempos en beats y rangos coherentes.
- [ ] Si es jefe: fases ordenadas, transición y recompensa.
- [ ] Registrado en el catálogo y en la leyenda del nivel.
- [ ] `validate_enemies.tscn` en OK.
- [ ] Prueba en arena y en el nivel real, a 1.0x y 0.6x.
- [ ] Fila marcada en `PLAN_ENEMIGOS.md`.

### 17.2 Revisiones de reutilización

- **Acto I (F2-05):** [`REVISION_REUTILIZACION_F2.md`](./REVISION_REUTILIZACION_F2.md). Veredicto GO: seis enemigos, cero scripts propios, solo datos sobre arquetipos y runners compartidos. Pendiente menor: si aparece una tercera arena de depuración, extraer `ArenaShell` para no repetir la construcción de jugador/HUD/cámara.
- **Actos I–VI (F3-06):** [`VARIEDAD_POR_ACTO.md`](./VARIEDAD_POR_ACTO.md). Matriz de roles y tres ajustes de datos (Diablillo y Sombra como embestidores; Espectro de Ceniza a distancia).

---

## 18. Cómo añadir un ataque nuevo

1. **¿Encaja en un tipo existente?** Si es un arco, usa `MeleeArcAttack`. Si es un proyectil, `ProjectileAttack`. Si es una embestida, `DashAttack`. Si es una secuencia, `ComboAttack`. Si es un salto, `TeleportAttack`.
2. **Si encaja:** crear solo un `.tres` nuevo y asignarlo al enemigo. No tocar código.
3. **Si no encaja:** crear una subclase de `AttackDefinition` con sus parámetros y una subclase de `AttackBase` con la ejecución.
4. **Resolver el runner:** asignar `runner_scene` en el `.tres` o registrar la nueva definición en `AttackFactory.create()`.
5. **Añadir validación** en `EnemyValidator` si el nuevo tipo tiene requisitos propios.
6. **Documentar** el nuevo tipo en la sección 7 y añadir un ejemplo de uso.
7. **Probar** que no rompe los ataques existentes y que el *telegraph* sigue siendo legible.

---

## 19. Migración desde `enemy.gd`

El `enemy.gd` actual es un enemigo ninja monolítico. Plan de migración:

1. **Congelar** el comportamiento actual como referencia; no borrarlo hasta que el nuevo sistema esté probado. ✅ (tag `backup/pre-enemigos-2026-12-05`)
2. **Crear** `EnemyBase` y los arquetipos con el nuevo sistema. ✅ F1-02
3. **Convertir** el ninja actual en una `EnemyDefinition` (`kurogane_ninja`) + `MeleeEnemy`, con sus stats y ataque en beat. Pendiente de contenido.
4. **Mantener** la compatibilidad de `hit()` para que `player.gd` siga funcionando. ✅
5. **Migrar** `level.gd` para usar `EnemyDatabase` y la leyenda de spawns. ✅ F1-09
6. **Eliminar** `enemy.gd` solo cuando el ninja migrado pase QA y ningún nivel lo referencie. Pendiente.
7. **Actualizar** `README.md` y la documentación. ✅ F1-13

**Riesgo:** el ninja actual usa `Conductor.beat` directamente y dibuja con `_draw`. La migración debe preservar su cadencia y su *telegraph* antes de añadir los 36 enemigos.

---

## 20. Checklist de revisión de código

- [ ] ¿La clase nueva es realmente necesaria, o bastaba con un `.tres`?
- [ ] ¿El enemigo usa un arquetipo existente?
- [ ] ¿Los ataques usan `AttackBase` y no un `match` de tipos?
- [ ] ¿Los tiempos están en beats y usan `Conductor`?
- [ ] ¿Hay *telegraph* antes del daño y ventana de castigo después?
- [ ] ¿El daño solo ocurre en la ventana activa?
- [ ] ¿Los estados alterados usan `StatusEffectDefinition` y el adaptador del jugador?
- [ ] ¿La muerte y la recompensa se emiten una sola vez?
- [ ] ¿Funciona con el jugador muerto/ausente?
- [ ] ¿Funciona a 0.6x y 1.0x de velocidad?
- [ ] ¿Se probó con 3–5 instancias?
- [ ] ¿No hay números mágicos ni IDs hardcodeados?
- [ ] ¿`validate_enemies.tscn` sigue en OK y las pruebas headless pasan?
- [ ] ¿El overlay muestra estado/HP/ataque/fase sin errores?
- [ ] ¿La documentación y el catálogo están actualizados?

---

## 21. Glosario

| Término | Significado |
|---|---|
| **Beat** | Pulso musical; unidad de tiempo del combate. |
| **Windup** | Preparación del ataque; el *telegraph* se muestra aquí. |
| **Active** | Ventana en la que el ataque hace daño. |
| **Recover** | Recuperación tras el ataque; ventana de castigo. |
| **Telegraph** | Aviso visual/sonoro previo al ataque. |
| **Hitbox** | Área que aplica daño. |
| **Hurtbox** | Área que recibe daño. |
| **Arquetipo** | Familia de comportamiento (`MeleeEnemy`, `RangedEnemy`, etc.). |
| **Definición** | Recurso `.tres` con los datos de un enemigo o ataque. |
| **Runner** | Nodo que ejecuta un ataque (`MeleeArcAttack`, `ProjectileAttack`, etc.). |
| **Fase** | Etapa de un jefe definida por un umbral de vida y un moveset. |
| **Minijefe** | Enemigo especial de un acto, con barra propia y recompensa. |
| **Pool** | Reserva de objetos reutilizables para evitar instanciar/destruir. |

---

## 22. Mantenimiento de este documento

- Actualizar la sección 4 si cambia un contrato con el jugador, `Conductor`, `GameState` o el HUD.
- Actualizar la sección 6 si se añade un recurso o un campo.
- Actualizar la sección 7 si se añade un tipo de ataque.
- Actualizar la sección 17/18 si cambia el flujo de trabajo.
- Mantener el catálogo del plan (`PLAN_ENEMIGOS.md`) sincronizado con `catalog.tres`.
- Añadir cada nueva prueba headless a §15.2 y al flujo de validación.
- Revisar este documento al cerrar cada acto.

