extends Node
## Generador del Stage 1 completo (Fase 4).
##
## Ejecutar desde la raíz del proyecto:
##   godot --headless --path . res://tools/build_stage1.tscn
##
## Genera `res://scenes/levels/stage_1.tscn` con el recorrido, enemigos,
## checkpoints, fosos, arena del jefe y HUD. El TileMap se rellena aquí para no
## escribir `tile_map_data` a mano; el resto de la escena se empaqueta con
## `PackedScene` para conservar el formato de Godot 4.7.

const TILESET_PATH := "res://resources/tilesets/act1_tower.tres"
const LEVEL_SCRIPT := "res://scripts/levels/stage_1.gd"
const GATE_SCRIPT := "res://scripts/components/arena_gate.gd"
const TRIGGER_SCRIPT := "res://scripts/components/boss_trigger.gd"
const BACKGROUND_DIR := "res://assets/Fenix_Requiem_Assets_Acto1/04_Fondos_Acto1/"
const TILESET_TEXTURE := "res://assets/Fenix_Requiem_Assets_Acto1/03_Tilesets_Acto1/torre_piedra_godot.png"

const WIDTH := 140
const HEIGHT := 22
const GROUND_TOP := 18
const FLOOR_Y := 576.0
const PLAYER_START := Vector2(112, 565)

const ENEMY_SCENES := {
	"diablillo": "res://scenes/enemies/act1/diablillo.tscn",
	"espectro": "res://scenes/enemies/act1/espectro.tscn",
	"flagelante": "res://scenes/enemies/act1/flagelante.tscn",
	"verdugo": "res://scenes/enemies/act1/verdugo.tscn",
	"capataz": "res://scenes/enemies/act1/capataz.tscn",
}
const ENEMY_DEFINITIONS := {
	"diablillo": "res://data/enemies/act_1/diablillo_cenizas.tres",
	"espectro": "res://data/enemies/act_1/espectro_opulencia.tres",
	"flagelante": "res://data/enemies/act_1/flagelante_escarcha.tres",
	"verdugo": "res://data/enemies/act_1/verdugo_torre.tres",
	"capataz": "res://data/enemies/act_1/capataz_cadenas.tres",
}

const GROUND_TILES: Array[Vector2i] = [
	Vector2i(1, 6), Vector2i(2, 6), Vector2i(2, 5), Vector2i(3, 6),
]

var _root: Node2D
var _errors: PackedStringArray = []


func _ready() -> void:
	_make_dir("res://scenes/levels")
	_build()
	if _errors.is_empty():
		print("BUILD_STAGE1_OK")
		get_tree().quit(0)
	else:
		for error in _errors:
			push_error("BUILD_STAGE1_FAILED: " + error)
		get_tree().quit(1)


func _build() -> void:
	var tileset := load(TILESET_PATH) as TileSet
	if tileset == null:
		_errors.append("No se pudo cargar el TileSet compartido")
		return
	_root = Node2D.new()
	_root.name = "Stage1"
	_root.set_script(load(LEVEL_SCRIPT))
	_root.set("auto_respawn", false)
	_root.set("level_bounds", Rect2(0, 0, WIDTH * 32.0, HEIGHT * 32.0))
	_root.set("camera_bounds", Rect2(0, 0, WIDTH * 32.0, HEIGHT * 32.0))
	_root.set("boss_arena_bounds", Rect2(3200, 0, (WIDTH - 100) * 32.0, HEIGHT * 32.0))
	_root.position = Vector2.ZERO

	var environment := Node2D.new()
	environment.name = "Environment"
	_add_node(_root, environment)
	_add_backgrounds(environment)
	var killzone := _instance("res://scenes/components/killzone.tscn", "Killzone", Vector2(1050, 700))
	_add_node(environment, killzone)

	var tilemaps := Node2D.new()
	tilemaps.name = "TileMaps"
	_add_node(_root, tilemaps)
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tileset
	_add_node(tilemaps, ground)
	var decoration := TileMapLayer.new()
	decoration.name = "Decoration"
	decoration.tile_set = tileset
	decoration.collision_enabled = false
	decoration.z_index = -1
	decoration.modulate = Color(0.26, 0.24, 0.36, 0.7)
	_add_node(tilemaps, decoration)
	_paint_level(ground, decoration)

	var entities := Node2D.new()
	entities.name = "Entities"
	_add_node(_root, entities)
	var spawn := Marker2D.new()
	spawn.name = "SpawnPoint"
	spawn.position = PLAYER_START
	_add_node(entities, spawn)
	var player := _instance("res://assets/player.tscn", "Player", PLAYER_START)
	_add_node(entities, player)
	var pickups := Node2D.new()
	pickups.name = "Pickups"
	_add_node(entities, pickups)
	_add_node(pickups, _instance("res://scenes/pickups/double_jump_pickup.tscn", "DoubleJump", Vector2(336, 468)))
	_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "EchoesStart", Vector2(448, 540)))
	_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "EchoesPit", Vector2(1104, 540)))
	_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "EchoesMid", Vector2(1984, 540)))
	_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "EchoesBoss", Vector2(2944, 540)))

	var enemies := Node2D.new()
	enemies.name = "Enemies"
	_add_node(_root, enemies)
	_add_enemies(enemies)

	var checkpoints := Node2D.new()
	checkpoints.name = "Checkpoints"
	_add_node(_root, checkpoints)
	_add_node(checkpoints, _instance("res://scenes/components/checkpoint.tscn", "MidCheckpoint", Vector2(1984, 576)))
	_add_node(checkpoints, _instance("res://scenes/components/checkpoint.tscn", "BossCheckpoint", Vector2(3136, 576)))
	_add_node(checkpoints, _instance("res://scenes/components/checkpoint.tscn", "ArenaCheckpoint", Vector2(3456, 576)))

	var arena := Node2D.new()
	arena.name = "BossArena"
	_add_node(_root, arena)
	var gate := StaticBody2D.new()
	gate.name = "Gate"
	gate.set_script(load(GATE_SCRIPT))
	gate.position = Vector2(3216, 416)
	gate.set("gate_size", Vector2(32, 320))
	_add_node(arena, gate)

	var trigger := Area2D.new()
	trigger.name = "BossTrigger"
	trigger.set_script(load(TRIGGER_SCRIPT))
	trigger.position = Vector2(3296, 560)
	trigger.set("boss_path", NodePath("../../Enemies/Boss"))
	trigger.set("gate_path", NodePath("../Gate"))
	_add_node(arena, trigger)
	var trigger_shape := CollisionShape2D.new()
	trigger_shape.name = "TriggerShape"
	var trigger_rect := RectangleShape2D.new()
	trigger_rect.size = Vector2(72, 120)
	trigger_shape.shape = trigger_rect
	_add_node(trigger, trigger_shape)

	var ui := CanvasLayer.new()
	ui.name = "UI"
	ui.layer = 10
	_add_node(_root, ui)
	var hud := _instance("res://scenes/ui/game_hud.tscn", "GameHUD", Vector2.ZERO)
	_add_node(ui, hud)

	var packed := PackedScene.new()
	var error := packed.pack(_root)
	if error != OK:
		_errors.append("No se pudo empaquetar el Stage 1")
		_root.free()
		return
	var save_error := ResourceSaver.save(packed, "res://scenes/levels/stage_1.tscn")
	if save_error != OK:
		_errors.append("No se pudo guardar stage_1.tscn (%d)" % save_error)
	_root.free()


func _paint_level(ground: TileMapLayer, decoration: TileMapLayer) -> void:
	# Suelo continuo con cuatro fosos de dos tiles (saltables sin dash).
	var segments := [
		Vector2i(0, 17), Vector2i(20, 23), Vector2i(26, 29),
		Vector2i(32, 35), Vector2i(38, 139),
	]
	for segment in segments:
		for y in range(GROUND_TOP, HEIGHT):
			_paint_row(ground, segment.x, segment.y, y)

	# Escalera inicial (1 tile por escalón para que el salto base sea suficiente).
	_paint_row(ground, 6, 8, 17)
	_paint_row(ground, 8, 10, 16)
	_paint_row(ground, 10, 12, 15)

	# Repisas de combate y ruta alta.
	_paint_row(ground, 50, 54, 17)
	_paint_row(ground, 54, 57, 16)
	_paint_row(ground, 70, 74, 17)
	_paint_row(ground, 72, 74, 15)
	_paint_row(ground, 88, 91, 17)

	# Muros de la arena: columna alta en la entrada y pared final.
	for y in range(0, 8):
		_paint_cell(ground, 100, y)
	for y in range(0, HEIGHT):
		_paint_cell(ground, 139, y)

	# Columnas decorativas (sin colisión), detrás del gameplay.
	for x in [3, 7, 15, 24, 33, 47, 63, 81, 96]:
		for y in range(12, 18):
			if (x * 3 + y) % 5 != 0:
				_paint_cell(decoration, x, y)
	_paint_cell(decoration, 4, 17)
	_paint_cell(decoration, 64, 17)


func _add_enemies(parent: Node2D) -> void:
	var placements := [
		{"kind": "diablillo", "x": 1424},
		{"kind": "espectro", "x": 1616},
		{"kind": "flagelante", "x": 1808},
		{"kind": "diablillo", "x": 2064},
		{"kind": "verdugo", "x": 2256},
		{"kind": "espectro", "x": 2448},
		{"kind": "capataz", "x": 2832},
	]
	var index := 0
	for placement in placements:
		var kind: String = placement["kind"]
		var definition = load(ENEMY_DEFINITIONS[kind])
		if definition == null:
			_errors.append("Falta la definición de " + kind)
			continue
		var feet_y: float = FLOOR_Y - float(definition.body_size.y) * 0.5
		var node := _instance(ENEMY_SCENES[kind], "%s%d" % [kind.capitalize(), index], Vector2(float(placement["x"]), feet_y))
		_add_node(parent, node)
		index += 1

	var boss := _instance("res://scenes/enemies/boss_stage_1.tscn", "Boss", Vector2(4000, 559))
	boss.visible = false
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	_add_node(parent, boss)


func _add_backgrounds(parent: Node2D) -> void:
	var definitions := [
		{"name": "Sky", "file": "1_cielo.png", "scroll": 0.1, "z": -30},
		{"name": "Far", "file": "2_lejano.png", "scroll": 0.3, "z": -20},
		{"name": "Mid", "file": "3_medio.png", "scroll": 0.6, "z": -10},
	]
	for definition in definitions:
		var texture := load(BACKGROUND_DIR + String(definition["file"])) as Texture2D
		if texture == null:
			_errors.append("Fondo no encontrado: " + String(definition["file"]))
			continue
		var parallax := Parallax2D.new()
		parallax.name = String(definition["name"])
		parallax.scroll_scale = Vector2(float(definition["scroll"]), float(definition["scroll"]))
		parallax.z_index = int(definition["z"])
		parallax.repeat_size = Vector2(texture.get_width() * 0.75, 0)
		_add_node(parent, parallax)
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = texture
		sprite.scale = Vector2(0.75, 0.75)
		sprite.position = Vector2(240, 135)
		_add_node(parallax, sprite)


func _paint_row(layer: TileMapLayer, from_x: int, to_x: int, y: int) -> void:
	for x in range(from_x, to_x + 1):
		_paint_cell(layer, x, y)


func _paint_cell(layer: TileMapLayer, x: int, y: int) -> void:
	var tile: Vector2i = GROUND_TILES[(x + y) % GROUND_TILES.size()]
	layer.set_cell(Vector2i(x, y), 0, tile)


func _instance(path: String, node_name: String, at: Vector2) -> Node:
	var scene := load(path) as PackedScene
	if scene == null:
		_errors.append("Escena no encontrada: " + path)
		return Node2D.new()
	var node := scene.instantiate()
	node.name = node_name
	if node is Node2D:
		node.position = at
	return node


## Añade un nodo y fija el owner para que PackedScene lo serialice.
func _add_node(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = _root


func _make_dir(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		var error := DirAccess.make_dir_recursive_absolute(absolute)
		if error != OK:
			_errors.append("No se pudo crear el directorio " + path)
