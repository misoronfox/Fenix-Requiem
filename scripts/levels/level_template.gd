class_name LevelTemplate
extends Node2D
## Controlador base de un nivel jugable.
##
## La escena `level_template.tscn` (y cualquier mapa que siga su estructura)
## expone contenedores fijos:
##   Environment  -> fondos y Killzone
##   TileMaps     -> Ground (con física) y Decoration (sin física)
##   Entities     -> SpawnPoint, Player (con Camera2D), pickups
##   Enemies      -> enemigos instanciados desde `scenes/enemies/act1/`
##   Checkpoints  -> puntos de control
##   UI           -> HUD de nivel
##
## Este script:
## - Ajusta la cámara del jugador a los límites reales del nivel o a un
##   rectángulo explícito (`camera_bounds`).
## - Guarda el punto de respawn y lo actualiza con cada checkpoint.
## - Responde a la Killzone y a la muerte del jugador. Por defecto reanima en el
##   último punto seguro; los niveles con pantalla de Game Over desactivan
##   `auto_respawn` y escuchan `player_downed`.

signal player_downed
signal player_revived

@export var respawn_delay := 1.1
@export var camera_margin := Vector2(96, 96)
## Si su tamaño es mayor que cero, sustituye a los límites calculados desde el
## TileMapLayer. Útil para mapas con mucho cielo o arena de jefe.
@export var camera_bounds := Rect2()
## Mantiene el horizonte estable en niveles laterales. Evita que un salto haga
## desaparecer el piso y deja siempre visible el lugar de aterrizaje.
@export var lock_camera_vertical := false
@export var camera_vertical_position := 0.0
## `false` deja la decisión de reanimar en manos del nivel (Game Over).
@export var auto_respawn := true

var respawn_position := Vector2.ZERO
var _downed := false
var _respawning := false
var _level_finished := false
var _locked_camera_y := 0.0
var _camera_follow_offset_x := 0.0

@onready var player = get_node_or_null("Entities/Player")
@onready var spawn_point: Marker2D = get_node_or_null("Entities/SpawnPoint")
@onready var ground: TileMapLayer = get_node_or_null("TileMaps/Ground")
@onready var camera: Camera2D = get_node_or_null("Entities/Player/Camera2D")
@onready var killzone: Area2D = get_node_or_null("Environment/Killzone")


func _ready() -> void:
	add_to_group("level")
	respawn_position = spawn_point.global_position if spawn_point != null else Vector2(64, 64)
	_apply_camera_limits()
	if lock_camera_vertical and camera != null:
		_camera_follow_offset_x = camera.position.x
		# La cámara deja de heredar el salto del CharacterBody2D. Conserva el
		# seguimiento lateral, pero su horizonte queda realmente fijo.
		camera.top_level = true
		camera.drag_vertical_enabled = false
		_locked_camera_y = camera_vertical_position if not is_zero_approx(camera_vertical_position) else camera.global_position.y
		_sync_locked_camera()
		camera.reset_smoothing()
	_connect_actors()


func _process(_delta: float) -> void:
	if lock_camera_vertical and is_instance_valid(camera):
		_sync_locked_camera()


func _sync_locked_camera() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return
	camera.global_position = Vector2(player.global_position.x + _camera_follow_offset_x, _locked_camera_y)


func _connect_actors() -> void:
	if killzone != null and killzone.has_signal("player_entered"):
		killzone.player_entered.connect(_on_killzone_entered)
	if player != null and player.has_signal("died"):
		player.died.connect(_on_player_died)
	var checkpoint_root := get_node_or_null("Checkpoints")
	if checkpoint_root != null:
		for checkpoint in checkpoint_root.get_children():
			if checkpoint.has_signal("activated"):
				checkpoint.activated.connect(_on_checkpoint_activated)


func _apply_camera_limits() -> void:
	if camera == null:
		return
	if camera_bounds.size.x > 0.0 and camera_bounds.size.y > 0.0:
		_apply_bounds(camera_bounds)
		return
	if ground == null or ground.tile_set == null:
		return
	var used := ground.get_used_rect()
	if used.size == Vector2i.ZERO:
		return
	var tile := Vector2(ground.tile_set.tile_size)
	var top_left := ground.to_global(ground.map_to_local(used.position) - tile * 0.5)
	var bottom_right := ground.to_global(ground.map_to_local(used.end - Vector2i.ONE) + tile * 0.5)
	_apply_bounds(Rect2(
		top_left - camera_margin,
		(bottom_right - top_left) + Vector2(camera_margin.x * 2.0, camera_margin.y * 3.5)
	))


## Reajusta la cámara en tiempo de ejecución (p. ej. al entrar en la arena del
## jefe). `reset_smoothing` evita un salto visual al cambiar de rectángulo.
func set_camera_bounds(bounds: Rect2, snap := true) -> void:
	camera_bounds = bounds
	if camera == null:
		return
	_apply_bounds(bounds)
	if snap:
		camera.reset_smoothing()


func _apply_bounds(bounds: Rect2) -> void:
	camera.limit_enabled = true
	camera.limit_left = int(floor(bounds.position.x))
	camera.limit_top = int(floor(bounds.position.y))
	camera.limit_right = int(ceil(bounds.end.x))
	camera.limit_bottom = int(ceil(bounds.end.y))
	camera.limit_smoothed = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0


func _on_checkpoint_activated(position: Vector2) -> void:
	respawn_position = position


func _on_killzone_entered(_body: Node) -> void:
	_handle_downed()


func _on_player_died() -> void:
	_handle_downed()


## Centraliza la muerte para que Killzone + señal `died` no disparen dos veces.
func _handle_downed() -> void:
	if _downed or _level_finished:
		return
	_downed = true
	player_downed.emit()
	if auto_respawn:
		_schedule_respawn()


func _schedule_respawn() -> void:
	if _respawning:
		return
	_respawning = true
	await get_tree().create_timer(respawn_delay).timeout
	revive_from_checkpoint()
	_respawning = false


## Reincorpora al jugador en el último checkpoint. La usan la reanimación
## automática y el botón "Reintentar" de la pantalla de Game Over.
func revive_from_checkpoint() -> void:
	if not is_instance_valid(player):
		return
	_downed = false
	_respawning = false
	player.global_position = respawn_position
	if player.has_method("revive"):
		player.revive()
	player_revived.emit()


## Marca el nivel como terminado: ignora muertes tardías y detiene el respawn.
func finish_level() -> void:
	_level_finished = true


func is_level_finished() -> bool:
	return _level_finished
