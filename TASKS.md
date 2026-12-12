# TASKS — Animaciones y base de Level Design

Proyecto: **Fenix: Réquiem / Requiem de Acero**
Motor: **Godot 4.7** (`config/features=PackedStringArray("4.7")`, validado con `Godot_v4.7.2-stable`).
Resolución base: `480x270`, stretch `viewport`, escala entera, filtro nearest.
Este documento es la fuente de verdad del avance. Cada casilla se marca **inmediatamente** después de implementar y verificar la sub-tarea.

---

## Fase 0 — Auditoría (completada)

- [x] Identificar versión exacta de Godot y configuración de render/input.
- [x] Inventariar assets gráficos reales (spritesheets, frames sueltos, tilesets, fondos).
- [x] Inventariar escenas de personajes, scripts de movimiento y máquinas de estado.
- [x] Revisar el pipeline de enemigos data-driven (`EnemyDefinition` → `EnemyFactory` → arquetipos).
- [x] Verificar que el proyecto abre en headless sin errores de parseo (`--headless --quit`, exit 0).

### Hallazgos principales

| Área | Estado actual |
|---|---|
| `assets/player.tscn` | `CharacterBody2D` + `Sprite2D` (solo `fenix_idle.png`, región 64×64) + `AnimationPlayer` **vacío**. El dibujo real es procedural en `scripts/player.gd` (`_draw`). |
| `scripts/player.gd` | Kit completo (combo, dash, detonación, ultimate, daño, muerte). Crea un `CollisionShape2D` extra en `_ready()` (duplica la cápsula de la escena). No usa animaciones. |
| Enemigos | 7 escenas de arquetipo (`melee`, `ranged`, `heavy`, `flying`, `charger`, `miniboss`, `boss`) que son **solo un nodo raíz con script**. El cuerpo se dibuja procedural en `EnemyBase._draw_body()`. |
| `animations/diablillo.tscn` | Prototipo aislado: `AnimationPlayer` con `Idle` y `caminar` vacía, `AnimationTree` que referencia estados/nodos inexistentes (`Walk`, `Attack`, `Hurt`). No está referenciado por ninguna definición ni escena. |
| Datos | 36 `EnemyDefinition` (6 por acto). Acto I tiene sheets para: Diablillo, Espectro, Flagelante, Verdugo, Capataz, Krampus. Actos II–VI no tienen sprites. |
| Niveles | `scenes/main.tscn` + `scripts/level.gd` (mapa ASCII de 16 px, prototipo). `scenes/areas/stage1.tscn` tiene fondos, un `TileMapLayer` con TileSet embebido (regiones de **16 px** sobre arte de 32 px) y una instancia del jugador, pero **sin límites de cámara, killzone, checkpoints ni UI de nivel**. No existe `level_template.tscn`. |
| Formato de escenas | Mezcla: `stage1.tscn` usa `format=4` + `unique_id` (4.7); el resto usa `format=3`. Los recursos nuevos se generarán/guardarán con 4.7.2 para no corromper formatos. |

### Assets disponibles (Acto I)

- **Jugadora (mira a la DERECHA):** 15 animaciones, 157 frames totales.
  `idle` (8), `arranque` (10), `caminar` (10), `acelera` (3), `correr` (8), `golpe1` (9), `golpe2` (9), `golpe3` (9), `emboscada` (13), `emboscada2` (13), `detonacion` (13), `ascendente` (17), `salto` (13), `danio` (9), `muerte` (13).
  Tamaños de cuadro variables: 64×64, 128×96, 128×128, 96×128, 96×64.
  `fenix_sprites.json` incluye `pivote_pies` por animación.
- **Enemigos (miran a la IZQUIERDA):** 6 personajes × 5 animaciones (`idle`, `caminar`, `ataque`, `danio`, `muerte`) = 30 animaciones, 318 frames.
  - Diablillo: 96×64 / 128×96.
  - Espectro: 96×64 / 128×96.
  - Flagelante: 96×64 / 128×96.
  - Verdugo: 144×96 / 192×144.
  - Capataz: 144×96 / 192×144.
  - Krampus: 192×128 / 256×192.
- **Tilesets:** `torre_piedra` y `torre_hierro`; 16 tiles base de 32×32, hoja `_godot` 768×256 y `_wang` 160×128, más JSON de bordes.
- **Fondos:** `1_cielo` 640×360, `2_lejano` 1342×322, `3_medio` 1428×329, `4_interior` 640×360.
- **Audio jugadora:** 7 WAV (desenvunde, dagas, emboscada, daño, detonación, ascendente).

### Convenciones técnicas que respetará la implementación

- Capas físicas: `1 world`, `2 player`, `3 enemy`, `4 player_hitbox`, `5 enemy_hitbox`, `6 projectile`, `7 pickup`.
- Jugadora: pivote de pies tomado de `fenix_sprites.json`; se espeja con `flip_h` cuando mira a la izquierda.
- Enemigos: alineación pies-centro (margen inferior 1 px) y `flip_h` cuando miran a la derecha (el arte base mira a la izquierda).
- `AnimatedSprite2D` para cuerpos animados; `AnimationPlayer` solo donde haya que sincronizar hitboxes, VFX o colliders (no es el caso del arte actual).
- Recursos `SpriteFrames` generados con `ResourceSaver` desde 4.7.2 (evita escribir `.tres` a mano y corromper cabeceras).

---

## Fase A — Configuración de SpriteFrames / AnimationPlayer

- [x] **A.1** Generar `res://animations/player_frames.tres` con las 15 animaciones, FPS y loop según `fenix_sprites.json`. *(generado con `tools/build_content.tscn`)*
- [x] **A.2** Definir pivotes de pies de la jugadora (constante espejo de `fenix_sprites.json`) y offset por animación. *(offset = `size/2 - pivote_pies + 11`)*
- [x] **A.3** Generar `res://animations/enemies/<enemigo>_frames.tres` para los 6 enemigos del Acto I (`idle`, `caminar`, `ataque`, `danio`, `muerte`). *(6 recursos en `animations/enemies/`)*
- [x] **A.4** Extender `EnemyVisualProfile` con `sprite_frames` (y escala/offset opcional) y asignarlo en los 6 `.tres` del Acto I. *(asignación desde el generador, referencia externa)*
- [x] **A.5** Archivar el prototipo roto `animations/diablillo.tscn`, `enemyAnimatorTree.gd` y `assets/diablillo-animation-tree.gd` en `docs/legacy/` (no se borran); evitar que se confundan con el pipeline real. *(`docs/legacy/*.txt`, sin referencias activas)*

## Fase B — Lógica de animaciones en scripts

- [x] **B.1** Crear componente reutilizable `scripts/visuals/sprite_actor.gd` (AnimatedSprite2D + alineación de pies + flip + lock de one-shot + señal `animation_finished` + flash).
- [x] **B.2** Integrar la jugadora: `idle`, `caminar`, `correr` por velocidad; `arranque`/`acelera` como transición breve; `salto` en aire (último frame como fallback de caída).
- [x] **B.3** Jugadora: acciones `golpe1/2/3`, `emboscada`, `emboscada2`, `detonacion`, `ascendente`, `danio`, `muerte`; prioridad de acción, `speed_scale` sincronizado con los timers de gameplay, sin interrupciones de idle/run.
- [x] **B.4** Jugadora: flip horizontal coherente, sprite por delante del fondo y FX por delante del sprite; collider ajustado al cuerpo (sin duplicados). *(collider único 10×22; FX en el nodo raíz z=1, sprite z=0)*
- [x] **B.5** Enemigos: `idle`/`caminar` según velocidad; `ataque` al iniciar runner (velocidad según `total_beats()`); `danio` en golpe/aturdimiento; `muerte` al morir.
- [x] **B.6** Enemigos: flash de impacto por `modulate`, flip por `facing`, retardo de despawn mientras dura `muerte`, cuerpo procedural oculto cuando hay sprite.
- [x] **B.7** No romper el pipeline data-driven: `behavior_scene` sigue apuntando a los arquetipos; las pruebas de actos siguen pasando. *(`act1`–`act6_commons_test` OK)*

## Fase C — Level Design Ready

- [x] **C.1** Crear `res://resources/tilesets/act1_tower.tres`: Tileset 32×32 con `physics_layer_0/collision_layer=1`, tiles declarados y colisión por tile.
- [x] **C.2** Crear `res://scenes/levels/level_template.tscn` con raíz `Node2D` y contenedores `Environment`, `TileMaps`, `Entities`, `Enemies`, `Checkpoints`, `UI`.
- [x] **C.3** Añadir `TileMaps/Ground` (con físicas) y `TileMaps/Decoration` (sin físicas), más fondos de parallax (0.1 / 0.3 / 0.6).
- [x] **C.4** Instanciar al jugador con `Camera2D` suavizada y límites automáticos desde el nivel (`level_template.gd`).
- [x] **C.5** Crear `Killzone` reutilizable (`Area2D` + señal) y conectarla al respawn del nivel.
- [x] **C.6** Crear `Checkpoint` reutilizable (actualiza `GameState`) y `Marker2D` de spawn; respawn en checkpoint o en spawn inicial.
- [x] **C.7** Crear pickup genérico reutilizable (`echoes` / `double_jump`) sin dependencias de nivel.
- [x] **C.8** Crear escenas autocontenidas por enemigo del Acto I en `scenes/enemies/act1/` (definición ya asignada, instanciables sin código). *(`diablillo`, `espectro`, `flagelante`, `verdugo`, `capataz`, `krampus`)*
- [x] **C.9** Migrar `stage1.tscn` al TileSet compartido y al patrón del template (cámara, killzone, spawn). *(`format=4` conservado; demo con Diablillo)*
- [x] **C.10** Validación final: import headless, carga de todas las escenas nuevas y suite de tests existente. *(`animation_assets_test` + `--headless --quit` exit 0)*

---

## Etapa 2: Stage 1, Jefe Final y GUI

### FASE 4 — Diseño y ensamblaje del Stage 1

- [x] **4.1** Crear `res://scenes/levels/stage_1.tscn` a partir del patrón de `level_template.tscn` conservando `Environment`, `TileMaps`, `Entities`, `Enemies`, `Checkpoints` y `UI`.
- [x] **4.2** Diseñar el recorrido lateral completo: zona inicial segura, plataformeo con saltos variados, zonas de combate intermedio, pasillo previo al jefe y arena cerrada.
- [x] **4.3** Ajustar los límites de la `Camera2D` al rectángulo real del nivel y a la arena del jefe, sin mostrar vacío exterior.
- [x] **4.4** Colocar al menos dos `Checkpoint` (mitad del nivel y antes de la arena) y un `SpawnPoint` seguro.
- [x] **4.5** Añadir `Killzone` en los fosos y pickups (`echoes`, `double_jump`) existentes en el proyecto.
- [x] **4.6** Poblar con enemigos del Acto I (diablillo, espectro, flagelante, verdugo y capataz) sobre suelo continuo, evitando que caigan a los fosos o se atasquen.
- [x] **4.7** Validar que el nivel se instancia, el jugador aparece sobre el suelo y las capas de física/colisión funcionan. *(`stage1_gui_test`: suelo poblado, jugadora en suelo, cámara y colisiones OK)*

### FASE 5 — Jefe Final del Stage 1

- [x] **5.1** Crear `res://scenes/enemies/boss_stage_1.tscn` autocontenido usando la definición de Krampus y el arquetipo `BossEnemy`.
- [x] **5.2** Verificar animaciones y estados del jefe: `idle`, `caminar`, `ataque`, `danio`, `muerte`, con al menos dos patrones de ataque y fase de furia al 50 %.
- [x] **5.3** Implementar `BossTrigger` (`Area2D`): cierre de compuerta, activación/intro del jefe, ajuste de cámara a la arena y emisión de señales de inicio de combate y vida.
- [x] **5.4** Implementar compuerta de arena reutilizable que bloquee la salida durante la pelea y se abra al morir el jefe.
- [x] **5.5** Al morir el jefe, desbloquear la salida y disparar la secuencia de Victoria / Stage Clear.
- [x] **5.6** Validar que la pelea se activa una sola vez, la barra del jefe recibe daño y la victoria solo ocurre tras su muerte. *(`stage1_gui_test`: engage único, barra sincronizada, victoria solo al morir)*

### FASE 6 — GUI y flujo de juego

- [x] **6.1** Crear autoload ligero `EventBus` con señales de jefe, Game Over y Victoria; registrarlo en `project.godot`.
- [x] **6.2** Crear `res://scenes/ui/game_hud.tscn` sobre `CanvasLayer`, modular y conectado por señales (sin lógica de nivel acoplada).
- [x] **6.3** HUD en partida: vida del jugador en tiempo real, contador de ecos/ítems y barra de jefe oculta que aparece suavemente con nombre y vida.
- [x] **6.4** Menú de Pausa (`Esc`/`P`) con `process_mode=ALWAYS`, botones *Reanudar*, *Reiniciar Nivel* y *Salir*; foco inicial para teclado/gamepad.
- [x] **6.5** Pantalla de Game Over al morir o caer en Killzone, con *Reintentar desde checkpoint*, *Reiniciar Nivel* y *Menú*.
- [x] **6.6** Pantalla de Victoria / Stage Clear tras derrotar al jefe, con *Reiniciar* y *Menú*.
- [x] **6.7** Crear `res://scenes/ui/main_menu.tscn` con título, *Jugar* (carga `stage_1.tscn`) y *Salir*; configurarlo como escena principal.
- [x] **6.8** Integrar el HUD en `stage_1.tscn` y conectar todas las señales (daño, jefe, pausa, reintento, victoria).
- [x] **6.9** Verificar que todos los botones funcionan con mouse y teclado/gamepad (`grab_focus`) y que no hay errores/advertencias críticas. *(`focus_mode=ALL` y foco inicial verificados; import headless exit 0)*
- [x] **6.10** Validación final de Etapa 2: import headless, test dedicado de Stage 1/GUI y suite existente sin regresiones. *(`stage1_gui_test` OK; suite completa 39/39 exit 0; `--headless --quit` exit 0)*

---

## Validación (comandos de referencia)

```powershell
$godot = "C:\Users\Arturo\Desktop\Godot_v4.7.2-stable_win64.exe"
& $godot --headless --path . --quit                       # parseo + import
& $godot --headless --path . res://tests/fenix_design_test.tscn
& $godot --headless --path . res://tests/act1_commons_test.tscn
& $godot --headless --path . res://tests/validate_enemies.tscn
& $godot --headless --path . res://tests/animation_assets_test.tscn   # Fase A/C: frames, enemigos, niveles
& $godot --headless --path . res://tests/stage1_gui_test.tscn         # Etapa 2: Stage 1, jefe, HUD y menús
```

Criterio: exit code `0`, sin errores de carga de recursos, sin `ext_resource` rotos, y sin cambios de comportamiento en las pruebas de combate/arquetipos.

---

## Pendientes / Assets faltantes

- **Jugadora:** no hay animación de caída (`caer`) ni de aterrizaje (`aterrizar`). Se usará el último frame de `salto` como fallback; documentado para arte futuro.
- **Jugadora:** no hay animación de bloqueo/parry ni de interacción (palanca, puerta).
- **Enemigos:** no hay `salto`/`caer`; los voladores no tienen animación de hover distinta de `idle`.
- **Enemigos:** no hay animaciones específicas por ataque. Todos los ataques reutilizan `ataque`. El `LEEME` del Acto I ya advierte que faltan ataques extra de Capataz y Krampus.
- **Actos II–VI:** existen 30 definiciones de enemigos sin sprites; no se pueden configurar animaciones reales todavía.
- **Items / UI de nivel:** no hay arte para pickups, checkpoints, puertas de salida, killzone ni HUD de nivel; se usarán placeholders procedurales.
- **Tilesets:** el arte es de 32×32; `stage1.tscn` ya usa el TileSet compartido generado (C.9). Faltan tiles decorativos específicos (bordes, columnas) más allá de la losa base.
- **Retratos:** existen retratos de los 6 enemigos del Acto I, pero ningún sistema de UI los consume todavía.

---

## Registro de avance

| Fecha | Cambio | Validación |
|---|---|---|
| 2026-12-12 | Fase 0 completada: auditoría y creación de `TASKS.md`. | `--headless --quit` exit 0 |
| 2026-12-12 | Fase A: `player_frames.tres` (15 anims), 6 `*_frames.tres` de enemigos, `EnemyVisualProfile.sprite_frames` asignado, prototipos legacy archivados. | `animation_assets_test` OK |
| 2026-12-12 | Fase B: `sprite_actor.gd` y animación de jugadora/enemigos integrada (locomoción, acciones, daño, muerte, flip, flash). | `fenix_design_test`, `enemy_base_test`, `attack_test`, `advanced_attack_test`, `boss_enemy_test`, `capataz_test`, `krampus_test`, `combat_hitbox_test` OK |
| 2026-12-12 | Fase C: TileSet compartido, `level_template.tscn`, killzone/checkpoint/pickups, 6 escenas de enemigos del Acto I y `stage1.tscn` migrado. | `animation_assets_test` OK; `--headless --quit` exit 0 |
| 2026-12-12 | Suite completa revalidada. | 39/40 tests exit 0; `projectile_test` imprime OK pero el proceso cerró de forma intermitente con `0xC0000005` al salir (4/5 corridas exit 0, test sin relación con animaciones). |
| 2026-12-12 | Etapa 2 / Fase 4: `stage_1.tscn` generado con recorrido lateral, 4 fosos con Killzone, 3 checkpoints, 5 pickups y 7 enemigos del Acto I; cámara 4480×704. | `stage1_gui_test` OK; `--headless --quit` exit 0 |
| 2026-12-12 | Etapa 2 / Fase 5: `boss_stage_1.tscn` (Krampus, 2 fases/ataques), `BossTrigger`, compuerta de arena, intro, barra de jefe y victoria al morir. | `stage1_gui_test` OK; `krampus_test`/`boss_enemy_test` OK |
| 2026-12-12 | Etapa 2 / Fase 6: `EventBus`, HUD modular, pausa, Game Over, Stage Clear y menú principal; `main_menu.tscn` como escena principal. | `stage1_gui_test` OK; suite 39/39 exit 0 |
