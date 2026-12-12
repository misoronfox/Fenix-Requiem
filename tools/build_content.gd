extends Node
## Generador de contenido (Fase A y C).
##
## Ejecutar una sola vez (y de nuevo tras cambiar los JSON de arte):
##   godot --headless --path . res://tools/build_content.tscn
##
## Genera:
## - `res://animations/player_frames.tres` (15 animaciones de Fénix).
## - `res://animations/enemies/<enemigo>_frames.tres` (6 enemigos del Acto I).
## - `res://resources/tilesets/act1_tower.tres` (tiles 32x32 con física).
## - Asigna los frames a los 6 `EnemyDefinition` del Acto I.
## - `res://scenes/levels/level_template.tscn` y `res://scenes/areas/stage1.tscn`.
##
## Los `.tres` se escriben con ResourceSaver para que Godot 4.7 emita el formato
## correcto; nunca se editan cabeceras a mano.

const CharacterFramesScript := preload("res://scripts/visuals/character_frames.gd")
const LevelScript := preload("res://scripts/levels/level_template.gd")

const PLAYER_DIR := "res://assets/Fenix_Requiem_Assets_Acto1/01_Personaje_Fenix/"
const ENEMY_DIR := "res://assets/Fenix_Requiem_Assets_Acto1/02_Enemigos_Acto1/"
const BACKGROUND_DIR := "res://assets/Fenix_Requiem_Assets_Acto1/04_Fondos_Acto1/"
const TILESET_TEXTURE := "res://assets/Fenix_Requiem_Assets_Acto1/03_Tilesets_Acto1/torre_piedra_godot.png"
const TILESET_PATH := "res://resources/tilesets/act1_tower.tres"
const PLAYER_FRAMES_PATH := "res://animations/player_frames.tres"
const ENEMY_FRAMES_DIR := "res://animations/enemies/"
const ENEMY_DEFINITIONS := "res://data/enemies/act_1/"
const LEVEL_TEMPLATE_PATH := "res://scenes/levels/level_template.tscn"
const STAGE1_PATH := "res://scenes/areas/stage1.tscn"

## El collider de la jugadora mide 10x22 y está centrado en el origen, así que
## sus pies quedan 11 px por debajo. El offset del sprite compensa esa mitad.
const PLAYER_FEET_LIFT := 11.0
## Margen inferior para los enemigos (su collider también está centrado).
const ENEMY_FEET_MARGIN := 1.0

const ENEMY_DEF_BY_KEY := {
	"diablillo": "diablillo_cenizas",
	"espectro": "espectro_opulencia",
	"flagelante": "flagelante_escarcha",
	"verdugo": "verdugo_torre",
	"capataz": "capataz_cadenas",
	"krampus": "krampus",
}

const GROUND_TILES: Array[Vector2i] = [
	Vector2i(1, 6), Vector2i(2, 6), Vector2i(2, 5), Vector2i(3, 6),
]

var _errors: PackedStringArray = []


func _ready() -> void:
	_make_dir("res://animations")
	_make_dir(ENEMY_FRAMES_DIR)
	_make_dir("res://resources/tilesets")
	_make_dir("res://scenes/levels")
	_build_player_frames()
	_build_enemy_frames()
	_build_tileset()
	_build_level(LEVEL_TEMPLATE_PATH, "LevelTemplate", false)
	_build_level(STAGE1_PATH, "Stage1", true)
	if _errors.is_empty():
		print("BUILD_CONTENT_OK")
		get_tree().quit(0)
	else:
		for error in _errors:
			push_error("BUILD_CONTENT_FAILED: " + error)
		get_tree().quit(1)


# --- SpriteFrames ------------------------------------------------------------


func _build_player_frames() -> void:
	var data = _read_json(PLAYER_DIR + "fenix_sprites.json")
	if data == null:
		return
	var frames = CharacterFramesScript.new()
	frames.art_faces_right = true
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for anim_name in data:
		var info: Dictionary = data[anim_name]
		var pivot := Vector2(
			float(info["pivote_pies"][0]),
			float(info["pivote_pies"][1]) - PLAYER_FEET_LIFT
		)
		_add_strip(
			frames,
			PLAYER_DIR + String(info["archivo"]),
			StringName(anim_name),
			int(info["ancho_cuadro"]),
			int(info["alto_cuadro"]),
			int(info["cuadros"]),
			float(info["fps"]),
			bool(info["bucle"]),
			pivot
		)
	_save(frames, PLAYER_FRAMES_PATH)


func _build_enemy_frames() -> void:
	var data = _read_json(ENEMY_DIR + "enemigos_acto1.json")
	if data == null:
		return
	for key in data:
		if not ENEMY_DEF_BY_KEY.has(key):
			continue
		var def_name: String = ENEMY_DEF_BY_KEY[key]
		var def = load(ENEMY_DEFINITIONS + def_name + ".tres")
		if def == null:
			_errors.append("No se pudo cargar la definición " + def_name)
			continue
		var body_size: Vector2 = def.body_size
		var frames = CharacterFramesScript.new()
		frames.art_faces_right = false
		if frames.has_animation(&"default"):
			frames.remove_animation(&"default")
		var animations: Dictionary = data[key]
		for anim_name in animations:
			var info: Dictionary = animations[anim_name]
			var pivot := Vector2(
				float(info["ancho_cuadro"]) * 0.5,
				float(info["alto_cuadro"]) - ENEMY_FEET_MARGIN
			)
			_add_strip(
				frames,
				ENEMY_DIR + String(info["archivo"]),
				StringName(anim_name),
				int(info["ancho_cuadro"]),
				int(info["alto_cuadro"]),
				int(info["cuadros"]),
				float(info["fps"]),
				bool(info["bucle"]),
				pivot,
				body_size.y * 0.5
			)
		var frames_path: String = ENEMY_FRAMES_DIR + key + "_frames.tres"
		_save(frames, frames_path)
		if def.visual == null:
			def.visual = preload("res://scripts/enemies/data/enemy_visual_profile.gd").new()
		# Se recarga desde disco para que la definición guarde una referencia
		# externa (ExtResource) y no una copia embebida del set de animaciones.
		def.visual.sprite_frames = load(frames_path)
		def.visual.art_faces_right = false
		_save(def, ENEMY_DEFINITIONS + def_name + ".tres")


## Crea una animación desde una tira horizontal y guarda su offset.
## `feet_lift` extra desplaza el arte hacia abajo (enemigos: mitad del collider).
func _add_strip(
	frames,
	texture_path: String,
	anim: StringName,
	frame_width: int,
	frame_height: int,
	frame_count: int,
	fps: float,
	loop: bool,
	feet_pivot: Vector2,
	feet_lift := 0.0
) -> void:
	var texture := load(texture_path) as Texture2D
	if texture == null:
		_errors.append("Textura no encontrada: " + texture_path)
		return
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	for index in frame_count:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(index * frame_width, 0, frame_width, frame_height)
		frames.add_frame(anim, atlas)
	frames.offsets[String(anim)] = Vector2(
		frame_width * 0.5 - feet_pivot.x,
		frame_height * 0.5 - feet_pivot.y + feet_lift
	)
	frames.source_pivots[String(anim)] = feet_pivot


# --- TileSet -----------------------------------------------------------------


func _build_tileset() -> void:
	var texture := load(TILESET_TEXTURE) as Texture2D
	if texture == null:
		_errors.append("TileSet: textura no encontrada")
		return
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(32, 32)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(32, 32)
	tileset.add_source(source, 0)
	var columns := int(texture.get_width() / 32)
	var rows := int(texture.get_height() / 32)
	var polygon := PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16),
	])
	for y in rows:
		for x in columns:
			var coords := Vector2i(x, y)
			source.create_tile(coords)
			var tile_data := source.get_tile_data(coords, 0)
			tile_data.add_collision_polygon(0)
			tile_data.set_collision_polygon_points(0, 0, polygon)
	_save(tileset, TILESET_PATH)


# --- Niveles -----------------------------------------------------------------


func _build_level(path: String, root_name: String, with_enemy: bool) -> void:
	var tileset := load(TILESET_PATH) as TileSet
	if tileset == null:
		_errors.append("Nivel: falta el TileSet")
		return
	var root := Node2D.new()
	root.name = root_name
	root.set_script(LevelScript)

	# Environment: fondo parallax y killzone.
	var environment := Node2D.new()
	environment.name = "Environment"
	_add_node(root, environment)
	_add_backgrounds(root, environment)

	var killzone := _instance("res://scenes/components/killzone.tscn", "Killzone", Vector2(640, 320))
	_add_node(environment, killzone)

	# TileMaps.
	var tilemaps := Node2D.new()
	tilemaps.name = "TileMaps"
	_add_node(root, tilemaps)
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tileset
	_add_node(tilemaps, ground)
	var decoration := TileMapLayer.new()
	decoration.name = "Decoration"
	decoration.tile_set = tileset
	decoration.collision_enabled = false
	decoration.z_index = -1
	decoration.modulate = Color(0.72, 0.72, 0.82)
	_add_node(tilemaps, decoration)

	if with_enemy:
		_paint_stage1(ground)
	else:
		_paint_template(ground)

	# Entities: spawn, jugadora y pickups.
	var entities := Node2D.new()
	entities.name = "Entities"
	_add_node(root, entities)
	var spawn := Marker2D.new()
	spawn.name = "SpawnPoint"
	spawn.position = Vector2(96, 117) # pies sobre la fila de suelo y=4 (128 px)
	_add_node(entities, spawn)
	var player := _instance("res://assets/player.tscn", "Player", Vector2(96, 117))
	_add_node(entities, player)
	var pickups := Node2D.new()
	pickups.name = "Pickups"
	_add_node(entities, pickups)
	if with_enemy:
		_add_node(pickups, _instance("res://scenes/pickups/double_jump_pickup.tscn", "DoubleJump", Vector2(240, 96)))
		_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "Echoes", Vector2(560, 96)))
	else:
		_add_node(pickups, _instance("res://scenes/pickups/echoes_pickup.tscn", "Echoes", Vector2(400, 96)))

	# Enemies.
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	_add_node(root, enemies)
	if with_enemy:
		_add_node(enemies, _instance("res://scenes/enemies/act1/diablillo.tscn", "Diablillo", Vector2(320, 128)))

	# Checkpoints.
	var checkpoints := Node2D.new()
	checkpoints.name = "Checkpoints"
	_add_node(root, checkpoints)
	var checkpoint_position := Vector2(800, 128) if with_enemy else Vector2(720, 128)
	_add_node(checkpoints, _instance("res://scenes/components/checkpoint.tscn", "Checkpoint", checkpoint_position))

	# UI.
	var ui := CanvasLayer.new()
	ui.name = "UI"
	ui.layer = 10
	_add_node(root, ui)
	var label := Label.new()
	label.name = "LevelTitle"
	label.text = "STAGE 1" if with_enemy else "LEVEL TEMPLATE"
	label.position = Vector2(8, 6)
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color("#ffd23f"))
	_add_node(ui, label)

	var packed := PackedScene.new()
	var pack_error := packed.pack(root)
	if pack_error != OK:
		_errors.append("No se pudo empaquetar " + path)
	else:
		_save(packed, path)
	root.free()


func _paint_template(ground: TileMapLayer) -> void:
	_paint_row(ground, 0, 17, 4)
	_paint_row(ground, 21, 39, 4)
	_paint_row(ground, 8, 12, 2)
	_paint_row(ground, 27, 29, 3)


func _paint_stage1(ground: TileMapLayer) -> void:
	_paint_row(ground, 0, 11, 4)
	_paint_row(ground, 15, 25, 4)
	_paint_row(ground, 29, 39, 4)
	_paint_row(ground, 4, 7, 2)
	_paint_row(ground, 16, 19, 3)
	_paint_row(ground, 30, 33, 2)


func _paint_row(layer: TileMapLayer, from_x: int, to_x: int, y: int) -> void:
	for x in range(from_x, to_x + 1):
		var tile: Vector2i = GROUND_TILES[(x - from_x) % GROUND_TILES.size()]
		layer.set_cell(Vector2i(x, y), 0, tile)


func _add_backgrounds(root: Node2D, parent: Node2D) -> void:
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
		parallax.position = Vector2(240, 135)
		parallax.repeat_size = Vector2(texture.get_width() * 0.75, 0)
		_add_node(parent, parallax)
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = texture
		sprite.scale = Vector2(0.75, 0.75)
		sprite.position = Vector2(240, 135)
		parallax.add_child(sprite)
		sprite.owner = root


# --- Utilidades --------------------------------------------------------------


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
	child.owner = _root_of(parent)


func _root_of(node: Node) -> Node:
	var current := node
	while current.owner != null:
		current = current.owner
	return current


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		_errors.append("JSON no encontrado: " + path)
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		_errors.append("JSON inválido: " + path)
		return null
	return parsed


func _save(resource: Resource, path: String) -> void:
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		_errors.append("No se pudo guardar %s (error %d)" % [path, error])


func _make_dir(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		var error := DirAccess.make_dir_recursive_absolute(absolute)
		if error != OK:
			_errors.append("No se pudo crear el directorio " + path)
