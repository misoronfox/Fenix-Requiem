extends Node2D
## Arena jugable del Acto I (F2-04).
##
## Carga el catálogo, encadena tres rondas (comunes → Capataz → Krampus) y
## reutiliza el jugador, HUD, Coda y el overlay de depuración.
##
## Teclas: F1 reinicia, F2 salta de ronda, F5 cambia objetivo, F6 oculta overlay.

const CATALOG_PATH := "res://data/enemies/catalog.tres"
const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const CodaScript := preload("res://scripts/coda.gd")
const ArenaLevelScript := preload("res://scripts/debug/arena_level.gd")
const OverlayScript := preload("res://scripts/debug/enemy_debug_overlay.gd")

const WAVES := [
	{
		"name": "Ronda 1 · Puerto",
		"ids": [
			&"diablillo_cenizas",
			&"diablillo_cenizas",
			&"flagelante_escarcha",
			&"verdugo_torre",
		],
	},
	{
		"name": "Ronda 2 · El Capataz",
		"ids": [&"capataz_cadenas"],
	},
	{
		"name": "Ronda 3 · Krampus",
		"ids": [&"krampus"],
	},
]

var arena: Node2D
var player: CharacterBody2D
var hud: Control
var coda: Node
var overlay: EnemyDebugOverlay

var wave_index := -1
var wave_delay := 1.5
var alive := 0
var finished := false
var _waiting := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#07060b"))
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	_load_catalog()
	_build_scene()
	_start_next_wave()


func _load_catalog() -> void:
	if not ResourceLoader.exists(CATALOG_PATH):
		push_warning("act1_arena: no hay catálogo en %s" % CATALOG_PATH)
		return
	var catalog := load(CATALOG_PATH) as EnemyCatalog
	if catalog == null:
		push_warning("act1_arena: %s no es un EnemyCatalog" % CATALOG_PATH)
		return
	var errors := EnemyDatabase.load_catalog(catalog)
	for error in errors:
		push_warning(error)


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

	overlay = OverlayScript.new()
	add_child(overlay)

	hud.level_name = "Acto I · Puerto / Torre"
	hud.show_message("Vertical slice: comunes → Capataz → Krampus")


func _start_next_wave() -> void:
	wave_index += 1
	if wave_index >= WAVES.size():
		finished = true
		hud.show_message("Acto I completado")
		return

	var wave: Dictionary = WAVES[wave_index]
	var ids: Array = wave["ids"]
	hud.show_message("%s · %d enemigo(s)" % [wave["name"], ids.size()])
	alive = 0
	for index in ids.size():
		var id: StringName = ids[index]
		var enemy := EnemyFactory.spawn(id, arena, _spawn_position(index, ids.size()))
		if enemy == null:
			push_warning("act1_arena: no se pudo crear %s" % id)
			continue
		alive += 1
		enemy.died.connect(_on_enemy_died)
	if overlay != null:
		overlay.select(get_tree().get_first_node_in_group("enemies") as EnemyBase)


func _spawn_position(index: int, count: int) -> Vector2:
	var left := 340.0
	var right := 760.0
	var x := left + (right - left) * (float(index) + 0.5) / float(maxi(count, 1))
	return Vector2(x, arena.floor_y() - 8.0)


func _on_enemy_died(_enemy: EnemyBase) -> void:
	alive = maxi(alive - 1, 0)
	if alive == 0 and not finished:
		_queue_next_wave()


func _queue_next_wave() -> void:
	if _waiting:
		return
	_waiting = true
	await get_tree().create_timer(wave_delay).timeout
	_waiting = false
	if not finished and alive == 0:
		_start_next_wave()


func _process(_delta: float) -> void:
	if not finished and alive == 0 and not _waiting and wave_index >= 0:
		# Cubre el caso de enemigos liberados sin emitir `died` (F2 salta ronda).
		_queue_next_wave()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1:
			get_tree().reload_current_scene()
		KEY_F2:
			_skip_wave()
		KEY_F5:
			if overlay != null:
				overlay.cycle_target()
		KEY_F6:
			if overlay != null:
				overlay.toggle()


func _skip_wave() -> void:
	if finished:
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	alive = 0
	_waiting = false
	_start_next_wave()


func _on_player_died() -> void:
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	player.is_dead = false
	player.hurt_cd = 0.0
	player.position = arena.player_spawn()
	player.velocity = Vector2.ZERO
	GameState.message.emit("Arena: la Agente reaparece")
