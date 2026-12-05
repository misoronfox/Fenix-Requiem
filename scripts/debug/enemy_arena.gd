extends Node2D
## Arena de pruebas aislada para enemigos (F0-02).
##
## Reutiliza el jugador, el HUD, Coda y la lógica de beat del juego real, pero
## sustituye el nivel ASCII por una arena plana. Mientras F1-09 no exista, el
## único enemigo disponible es el ninja provisional de `enemy.gd`; a partir de
## esa tarea, `_spawn_enemy()` se conectará a `EnemyDatabase` sin tocar la arena.

const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const CodaScript := preload("res://scripts/coda.gd")
const ArenaLevelScript := preload("res://scripts/debug/arena_level.gd")
const NinjaScript := preload("res://scripts/enemy.gd")

const DEBUG_LAYER := 20

var arena: Node2D
var player: CharacterBody2D
var hud: Control
var coda: Node
var debug_label: Label
var refresh_timer := 0.0
var spawned := 0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#07060b"))
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	_build_scene()
	_build_debug_overlay()
	_spawn_starting_enemies()
	_refresh_debug_label()


func _build_scene() -> void:
	arena = ArenaLevelScript.new()
	add_child(arena)

	var camera_layer := CanvasLayer.new()
	camera_layer.layer = 1
	add_child(camera_layer)
	hud = HudScript.new()
	camera_layer.add_child(hud)

	coda = CodaScript.new()
	add_child(coda)

	player = PlayerScript.new()
	player.position = arena.player_spawn()
	arena.add_child(player)
	coda.observe(player, arena)
	player.died.connect(_on_player_died)

	var camera := Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(arena.arena_size().x)
	camera.limit_bottom = int(arena.arena_size().y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.add_child(camera)
	camera.make_current()

	hud.level_name = "Arena de enemigos · F0-02"
	hud.show_message("F2/N invoca un ninja en el ratón · F3 limpia · F4 cura")


func _spawn_starting_enemies() -> void:
	for point in arena.enemy_spawn_points():
		_spawn_enemy(point)


func _spawn_enemy(at: Vector2) -> CharacterBody2D:
	# TODO(F1-09): sustituir por EnemyDatabase.spawn(&"ninja", ...).
	var enemy: CharacterBody2D = NinjaScript.new()
	enemy.position = Vector2(
		clampf(at.x, 24.0, arena.arena_size().x - 24.0),
		clampf(at.y, 32.0, arena.floor_y() - 10.0)
	)
	arena.add_child(enemy)
	spawned += 1
	return enemy


func _build_debug_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = DEBUG_LAYER
	add_child(layer)

	var panel := ColorRect.new()
	panel.position = Vector2(8, 78)
	panel.size = Vector2(250, 54)
	panel.color = Color(0.02, 0.02, 0.04, 0.72)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)

	debug_label = Label.new()
	debug_label.position = Vector2(13, 82)
	debug_label.size = Vector2(240, 48)
	debug_label.add_theme_font_size_override("font_size", 9)
	debug_label.add_theme_color_override("font_color", Color("#9fe8ff"))
	debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(debug_label)


func _process(delta: float) -> void:
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.25
		_refresh_debug_label()


func _refresh_debug_label() -> void:
	if debug_label == null:
		return
	var enemies: int = get_tree().get_nodes_in_group("enemies").size()
	debug_label.text = "ARENA DE ENEMIGOS (F0-02)\nEnemigos: %d  ·  Invocados: %d  ·  FPS: %d\nF1 reiniciar · F2/N invocar · F3 limpiar · F4 curar" % [
		enemies, spawned, Engine.get_frames_per_second()
	]


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1:
			get_tree().reload_current_scene()
		KEY_F2, KEY_N:
			_spawn_enemy(arena.to_local(get_global_mouse_position()))
			_refresh_debug_label()
		KEY_F3:
			for enemy in get_tree().get_nodes_in_group("enemies"):
				enemy.queue_free()
			_refresh_debug_label()
		KEY_F4:
			GameState.hp = GameState.max_hp
			GameState.combo = 0
			player.position = arena.player_spawn()
			player.velocity = Vector2.ZERO
			GameState.message.emit("Arena: vida y posición restauradas")
			_refresh_debug_label()


func _on_player_died() -> void:
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	player.is_dead = false
	player.hurt_cd = 0.0
	player.position = arena.player_spawn()
	player.velocity = Vector2.ZERO
	GameState.message.emit("Arena: la Agente reaparece")
