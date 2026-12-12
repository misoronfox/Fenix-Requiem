# Guía práctica de implementación de enemigos (desde cero) — Fénix: Réquiem

Esta guía explica **paso a paso** cómo crear, configurar, conectar y probar cualquiera de los **36 enemigos** del juego, pensada para alguien que **nunca ha usado Godot**.

---

## 1. Diccionario rápido de Godot (para empezar sin saber nada)

Si abres Godot por primera vez, solo necesitas entender 5 palabras:

| Término en Godot | Qué es en palabras simples | Ejemplo en este proyecto |
|---|---|---|
| **Nodo (`Node`)** | Un bloque de construcción con una función (moverse, detectar golpes, dibujar). | `CharacterBody2D` (cuerpo que camina y choca), `Area2D` (zona invisible que detecta impactos). |
| **Escena (`.tscn`)** | Una plantilla guardada de uno o más nodos (como un molde). | `scenes/enemies/melee_enemy.tscn` (molde de enemigo cuerpo a cuerpo). |
| **Script (`.gd`)** | El código que le dice a un nodo cómo comportarse. | `scripts/enemies/enemy_base.gd` (reglas comunes de vida, golpes y muerte). |
| **Recurso (`.tres`)** | Una ficha de datos (números, colores, textos), sin código dentro. | `data/enemies/act_1/diablillo_cenizas.tres` (ficha del Diablillo). |
| **Inspector** | El panel derecho de Godot donde editas las casillas de un nodo o de un `.tres` sin escribir código. | Donde cambias `max_hp = 30` o el color del ataque. |
| **Autoload** | Un sistema global que siempre está encendido en cualquier escena. | `Conductor` (el reloj musical) y `GameState` (vida, echoes y mejoras del jugador). |

> **Idea clave del proyecto:** **no** se crea un código nuevo para cada enemigo. Hay **7 moldes de escena** (`.tscn`) y **36 fichas de datos** (`.tres`). Todos leen el mismo sistema.

---

## 2. Dónde está cada cosa en el proyecto

Abre el proyecto en **Godot 4.7** (`project.godot`). En el panel izquierdo (**Sistema de archivos / FileSystem**) verás estas carpetas:

- `scenes/enemies/` — Las **7 escenas molde** de comportamiento:
  - `melee_enemy.tscn` (cuerpo a cuerpo rápido)
  - `heavy_enemy.tscn` (pesado, lento, resistente)
  - `ranged_enemy.tscn` (mantiene distancia y dispara o barre en línea)
  - `flying_enemy.tscn` (flota y hace picadas)
  - `charger_enemy.tscn` (se alinea y embiste en línea recta)
  - `miniboss_enemy.tscn` (minijefe de 1 fase con barra propia)
  - `boss_enemy.tscn` (jefe de varias fases con barra y transiciones)
- `scenes/attacks/` — Las **7 escenas de ataque** reutilizables (`melee_arc_attack.tscn`, `slam_attack.tscn`, `line_attack.tscn`, `projectile_attack.tscn`, `dash_attack.tscn`, `combo_attack.tscn`, `teleport_attack.tscn`).
- `data/enemies/act_1/` … `act_6/` — Las **36 fichas `.tres`** de enemigos, una por enemigo.
- `data/enemies/catalog.tres` — El **catálogo maestro** que junta las 36 fichas para que el juego las encuentre por nombre (`id`).
- `scenes/debug/` — Arenas de prueba jugables (`enemy_arena.tscn` y `act1_arena.tscn`).
- `tools/` — Herramientas automáticas (`rebuild_catalog.tscn` y `run_all_tests.ps1`).
- `tests/` — 37 escenas de prueba automáticas.

---

## 3. Paso 1: Creación y armado de la escena del NPC (`.tscn`)

En la gran mayoría de los casos **no necesitas crear una escena nueva**, porque ya existen las 7 escenas en `scenes/enemies/`.  
Aun así, si necesitas entender cómo se arma una escena de enemigo desde cero (o crear una variante visual con sprites finales), los pasos en el editor de Godot son:

1. En el menú superior: **Escena → Nueva escena** (`Scene → New Scene`).
2. Haz clic en **Otro nodo** (`Other Node`), busca `CharacterBody2D` y pulsa **Crear**.
3. Cambia el nombre del nodo raíz (doble clic sobre `CharacterBody2D`) al nombre del arquetipo (por ejemplo `MeleeEnemy`).
4. Con el nodo raíz seleccionado, en el **Inspector** busca la propiedad **Script** y arrastra uno de los scripts de `scripts/enemies/archetypes/` (por ejemplo `melee_enemy.gd`), o `boss_enemy.gd` / `miniboss_enemy.gd`.
5. **¿Por qué no ves un `CollisionShape2D` ni un `Sprite2D` dentro de `melee_enemy.tscn`?**  
   Porque `EnemyBase` (la clase padre) crea automáticamente al arrancar:
   - La caja de colisión física usando `body_size` de la ficha `.tres`.
   - Las capas de colisión correctas (`CollisionLayers`: el cuerpo del enemigo vive en la capa `enemy` y choca con `world`, `player` y `enemy`).
   - El dibujo temporal de silueta (`EnemyVisualProfile`) y la barra de vida.
6. **Cuando tengas arte definitivo (sprites):**
   - Selecciona el nodo raíz en la escena, pulsa `+` (**Añadir nodo hijo**), busca `AnimatedSprite2D` (o `Sprite2D`) y añádelo como hijo.
   - Carga ahí tus animaciones (`idle`, `walk`, `attack`, `hit`, `death`) sin tocar el script de lógica.
7. Guarda la escena con `Ctrl + S` en `scenes/enemies/`.

---

## 4. Paso 2: Setup de la ficha del NPC (`EnemyDefinition` `.tres`)

Cada enemigo es una ficha de tipo `EnemyDefinition`. La forma más rápida y segura de crear o ajustar uno es **duplicar** una ficha parecida en `data/enemies/act_X/`:

1. En el panel **Sistema de archivos**, haz clic derecho sobre una ficha existente (por ejemplo `data/enemies/act_1/espectro_opulencia.tres`) → **Duplicar…**
2. Ponle nombre en minúsculas con guiones bajos, por ejemplo `mi_enemigo.tres`.
3. Haz **doble clic** sobre `mi_enemigo.tres` para abrirla en el **Inspector** (panel derecho) y rellena sus bloques:

### 4.1 Identidad y molde
- **`id`**: identificador único sin espacios ni tildes (ej. `espectro_opulencia`). **Nunca** repitas un `id`.
- **`display_name`**: nombre visible en pantalla y barras de jefe (ej. `Espectro de la Opulencia`).
- **`act`**: número del `1` al `6`.
- **`role`**:
  - `COMMON` (común)
  - `MINIBOSS` (minijefe — entra automáticamente al grupo `minibosses` para Coda)
  - `BOSS` (jefe — entra al grupo `bosses`)
- **`behavior_scene`**: arrastra aquí la escena de `scenes/enemies/` que corresponda al comportamiento del NPC (ej. `melee_enemy.tscn`).

### 4.2 Estadísticas (`Estadísticas`)
- **`max_hp`**: vida total (comunes entre `28` y `170`; minijefes `160`–`700`; jefes `320`–`1400`).
- **`move_speed`** y **`chase_speed`**: velocidad de patrulla y de persecución en píxeles por segundo.
- **`body_size`**: ancho × alto de la caja física (ej. `Vector2(14, 22)`).
- **`preferred_range`**: rango de distancia mínimo y máximo donde el enemigo intenta pelear (ej. `Vector2(80, 150)` para enemigos a distancia).
- **`hover_height`**: altura sobre el suelo si usa `flying_enemy.tscn` (en los de suelo déjalo en `0`).
- **`stagger_resistance`**: de `0.0` a `1.0`. Si es `>= 0.5`, los golpes ligeros del jugador **no** interrumpen su ataque (solo los golpes pesados).
- **`knockback_resistance`**: cuánto reduce el empuje recibido (`0.0` = empuje normal, `0.9` = casi inmóvil).
- **`echo_reward`**: cantidad de *echoes* que suelta al morir si no hay un `RewardDefinition` personalizado.

### 4.3 Apariencia temporal (`EnemyVisualProfile`)
En el campo **`visual`**, crea un `EnemyVisualProfile` (clic en `<vacío> → Nuevo EnemyVisualProfile`):
- **`silhouette`**: forma base (`humanoid`, `beast`, `floating`, `giant`, `spectral`, `boss`).
- **`primary_color`**, **`accent_color`**, **`outline_color`**, **`glow_color`**: colores del enemigo.
- **`scale`**: tamaño visual (por ejemplo `Vector2(1.2, 1.2)` para hacerlo un 20 % más grande).

### 4.4 Recompensa (`RewardDefinition`)
En el campo **`reward`**:
- Para comunes: puede quedar vacío (usa `echo_reward`) o usar `kind = ECHOES`.
- Para minijefes/jefes con habilidad: `kind = ABILITY`, `payload` = ID exacto de `GameState.abilities` (`detonation`, `tactical_headphones`, `propulsor_boots`, `resonant_dagger`, `fireproof_bracers`), `one_shot = true` para que nunca se entregue dos veces.
- Para recompensas narrativas (como `eco_fenix_caido` o `randall_flagg`): `kind = LORE` y escribe el texto en `message`.

---

## 5. Paso 3: Armado de ataques, telegrafía y fases

Los enemigos no tienen código de ataque propio: en la lista **`attacks`** (para comunes y minijefes) o dentro de **`phases`** (para jefes) se añaden recursos de ataque.

### 5.1 Qué tipo de ataque elegir
| Si el ataque es… | Tipo de recurso (`AttackDefinition`) | Escena (`runner_scene`) |
|---|---|---|
| Tajo o arco frontal | `MeleeArcAttackDefinition` | `scenes/attacks/melee_arc_attack.tscn` |
| Golpe al suelo en círculo | `SlamAttackDefinition` | `scenes/attacks/slam_attack.tscn` |
| Látigo, estocada o aliento largo | `LineAttackDefinition` | `scenes/attacks/line_attack.tscn` |
| Disparo de orbes, burbujas o abanico | `ProjectileAttackDefinition` | `scenes/attacks/projectile_attack.tscn` |
| Salto o embestida hacia el objetivo | `DashAttackDefinition` | `scenes/attacks/dash_attack.tscn` |
| Secuencia de varios golpes seguidos | `ComboAttackDefinition` | `scenes/attacks/combo_attack.tscn` |
| Teletransporte detrás/lejos del jugador | `TeleportAttackDefinition` | `scenes/attacks/teleport_attack.tscn` |

### 5.2 Tiempos en *beats* (regla de oro del combate rítmico)
Todos los tiempos se miden en **beats** de la música (`Conductor`), **no en segundos**:
- **`windup_beats`**: tiempo de aviso antes de hacer daño (mínimo `0.35`, recomendado `0.75`–`1.5`).
- **`active_beats`**: ventana corta donde el hitbox hace daño (ej. `0.25`–`0.4`).
- **`recover_beats`**: tiempo que queda quieto y vulnerable después de golpear (mínimo `0.5`, recomendado `1.2`–`2.5`).
- **`cooldown_beats`**: cuánto tarda en poder repetir ese mismo ataque.

### 5.3 Telegrafía (`telegraph` → `TelegraphDefinition`) y accesibilidad
Cada ataque debe avisar al jugador **antes** de hacer daño:
- **`shape`**: `ARC` (arco), `RECT` (rectángulo), `CIRCLE` (círculo), `CONE` (cono) o `LINE` (línea).
- **`color`**: color del aviso.
- **`size`**: para `ARC`/`CONE`/`CIRCLE`, `size.x` es el radio; para `RECT`/`LINE`, `size` es largo × grosor.
- **`pulses_with_beat`**: déjalo activado (`true`) para que lata al ritmo de la música. Si el jugador activa `GameState.reduced_flash = true`, el sistema suaviza automáticamente el parpadeo y mantiene marcas geométricas distintas por forma.

### 5.4 Hitbox y estados alterados
- **`hitbox`** (`HitboxDefinition`): obligatorio en todos los ataques excepto `ProjectileAttackDefinition` y `ComboAttackDefinition`. Define `shape_kind` (`RECT`, `CIRCLE`, `CAPSULE`), `size`/`radius` y `offset`.
- **`status_effect`** (`StatusEffectDefinition`, opcional): elige `SLOW`, `POISON`, `DISORIENT`, `PULL` o `BURN`, su `duration`, `magnitude` y `max_stacks = 1`.

### 5.5 Fases de jefe (`phases` → `BossPhase`)
- **Comunes y minijefes:** dejan `phases` vacío y ponen sus ataques en `attacks`.
- **Jefes (`BossEnemy`):** dejan `attacks` vacío y crean 2 o 3 `BossPhase` en `phases`, **siempre ordenadas de mayor a menor `hp_threshold`**:
  - Fase 1: `hp_threshold = 1.0`
  - Fase 2: `hp_threshold = 0.5` (o `0.66`)
  - Fase 3 (si hay): `hp_threshold = 0.33`
- En cada fase puedes ajustar `move_speed_multiplier`, `damage_multiplier`, `cooldown_multiplier` y `transition_beats` (durante la transición el jefe es invulnerable).

---

## 6. Paso 4: Registrar el enemigo en el catálogo y en el nivel

Una vez guardada la ficha `.tres` en `data/enemies/act_X/`:

1. **Reconstruir `catalog.tres`** (para que el catálogo incluya tu ficha nueva o editada):
   - En Godot: abre `tools/rebuild_catalog.tscn` y pulsa **Ejecutar escena actual** (`F6`).
   - O desde PowerShell en la carpeta `Fenix-Requiem`:
     ```powershell
     & "C:\Users\Arturo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --quit-after 300 --path . res://tools/rebuild_catalog.tscn
     ```
   - Debe imprimir `CATALOG_REBUILT: 36 definiciones`.

2. **Colocar el enemigo en un nivel (`scripts/level.gd`)**:
   - En los datos del nivel dentro de `LEVELS`, agrega la propiedad `"enemy_legend"` asociando una letra del mapa ASCII al `id` de tu enemigo:
     ```gdscript
     "enemy_legend": {
         "E": &"diablillo_cenizas",
         "F": &"espectro_opulencia",
         "R": &"flagelante_escarcha",
         "H": &"verdugo_torre",
     }
     ```
   - Cada vez que el mapa tenga esa letra, `level.gd` llamará a `EnemyFactory.spawn(id, self, feet)` automáticamente.
   - También puedes invocarlo desde cualquier script con:
     ```gdscript
     EnemyFactory.spawn(&"krampus", get_parent(), Vector2(300, 180))
     ```

---

## 7. Paso 5: Pruebas prácticas (visuales y automáticas)

### 7.1 Prueba visual interactiva en Godot (jugando)
1. Abre **`scenes/debug/enemy_arena.tscn`** y pulsa **`F6`** (Ejecutar escena actual):
   - Tecla **`N`** o **`F2`**: invoca un enemigo en la posición del ratón.
   - Tecla **`F3`**: limpia todos los enemigos de la arena.
   - Tecla **`F4`**: cura y recoloca a la Agente.
   - Tecla **`F5`**: cambia qué enemigo inspecciona el overlay de depuración (muestra ID, HP, estado `IDLE/CHASE/ATTACK/STAGGER`, ataque actual, cooldown y fase de jefe).
   - Tecla **`F6`**: oculta/muestra el overlay.
   - Tecla **`F1`**: reinicia la arena.
   - **Prueba de ritmo lento:** mantén **`L`** o **`Shift`** (Tempo Lento) y verifica que las telegrafías y ataques del enemigo siguen sincronizados a `0.6x` de velocidad.
2. Abre **`scenes/debug/act1_arena.tscn`** y pulsa **`F6`** para probar el flujo completo por rondas (comunes → Capataz → Krampus). Usa **`F2`** para saltar de ronda.

### 7.2 Pruebas automáticas sin abrir el editor (PowerShell)

- **Validar todas las fichas del catálogo** (detecta IDs vacíos, duplicados, ataques sin `runner_scene`, fases desordenadas o valores inválidos):
  ```powershell
  & "C:\Users\Arturo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --quit-after 300 --path . res://tests/validate_enemies.tscn
  ```
  Debe imprimir `ENEMY_VALIDATION_OK: 36 definiciones`.

- **Ejecutar toda la batería de pruebas (37 escenas con límite máximo de 10 s por prueba):**
  ```powershell
  .\tools\run_all_tests.ps1
  ```
  Al final debe mostrar `TOTAL:37 FAILED:0`.

---

## 8. Problemas frecuentes y cómo resolverlos

| Síntoma | Causa más probable | Solución |
|---|---|---|
| Aparece el ninja provisional en vez de mi enemigo | El `id` no está en `catalog.tres` o no coincide con `enemy_legend` | Ejecuta `tools/rebuild_catalog.tscn` y revisa que `id` coincida exactamente. |
| `validate_enemies.tscn` marca error en un ataque | Falta `runner_scene`, falta `hitbox` (en ataques cuerpo a cuerpo/línea/slam) o `windup_beats <= 0` | Asigna la escena correspondiente de `scenes/attacks/` y revisa tiempos/hitbox. |
| Un jefe no cambia de fase | Las fases en `phases` no están ordenadas de mayor a menor `hp_threshold` | Ordena: `1.0` primero, luego `0.66` / `0.5`, luego `0.33`. |
| Un ataque no hace daño al jugador | Las ventanas `active_from_beats`/`active_to_beats` del `HitboxDefinition` están fuera de `active_beats` | Asegúrate de que `active_from_beats = 0.0` y `active_to_beats <= active_beats`. |
| Una prueba se queda colgada en consola | Un error de sintaxis impidió que se ejecute `get_tree().quit()` | Ejecuta con `--quit-after 300` o usa `.\tools\run_all_tests.ps1`. |
