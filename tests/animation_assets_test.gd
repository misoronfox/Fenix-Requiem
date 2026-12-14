extends Node
## Validador de la Fase A/B: SpriteFrames, escenas instanciables y niveles.
##
## Uso:
##   godot --headless --path . res://tests/animation_assets_test.tscn

const PLAYER_FRAMES := "res://animations/player_frames.tres"
const ENEMY_FRAMES := {
	"diablillo": "res://animations/enemies/diablillo_frames.tres",
	"espectro": "res://animations/enemies/espectro_frames.tres",
	"flagelante": "res://animations/enemies/flagelante_frames.tres",
	"verdugo": "res://animations/enemies/verdugo_frames.tres",
	"capataz": "res://animations/enemies/capataz_frames.tres",
	"krampus": "res://animations/enemies/krampus_frames.tres",
}
const ENEMY_DEFINITIONS := {
	"diablillo": "res://data/enemies/act_1/diablillo_cenizas.tres",
	"espectro": "res://data/enemies/act_1/espectro_opulencia.tres",
	"flagelante": "res://data/enemies/act_1/flagelante_escarcha.tres",
	"verdugo": "res://data/enemies/act_1/verdugo_torre.tres",
	"capataz": "res://data/enemies/act_1/capataz_cadenas.tres",
	"krampus": "res://data/enemies/act_1/krampus.tres",
}
const PLAYER_ANIMATIONS := [
	"idle", "arranque", "caminar", "acelera", "correr",
	"golpe1", "golpe2", "golpe3", "emboscada", "emboscada2",
	"detonacion", "ascendente", "salto", "danio", "muerte",
]

var errors: PackedStringArray = []


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_player_frames()
	_check_enemy_frames()
	await _check_player_scene()
	await _check_enemy_scene()
	await _check_legacy_diablillo_alias()
	await _check_level("res://scenes/levels/level_template.tscn", false)
	await _check_level("res://scenes/areas/stage1.tscn", true)

	if errors.is_empty():
		print("ANIMATION_ASSETS_OK")
		get_tree().quit(0)
		return
	for error in errors:
		push_error("ANIMATION_ASSETS_FAILED: " + error)
	print("ANIMATION_ASSETS_FAILED: %d errores" % errors.size())
	get_tree().quit(1)


func _check_player_frames() -> void:
	var frames := load(PLAYER_FRAMES) as SpriteFrames
	_check(frames != null, "no se pudo cargar player_frames.tres")
	if frames == null:
		return
	for anim in PLAYER_ANIMATIONS:
		_check(frames.has_animation(anim), "falta la animación " + anim)
	_check(frames.get_frame_count(&"idle") == 8, "idle debe tener 8 cuadros")
	_check(frames.get_animation_loop(&"idle"), "idle debe repetirse")
	_check(not frames.get_animation_loop(&"golpe1"), "golpe1 no debe repetirse")
	_check(is_equal_approx(frames.get_animation_speed(&"golpe1"), 12.0), "golpe1 debe ir a 12 fps")
	_check(frames.get_script() != null, "los frames deben guardar metadatos de offset")
	if frames.get_script() != null:
		var offsets: Dictionary = frames.get("offsets")
		_check(offsets.get("idle") == Vector2(0, -18), "offset de idle incorrecto: %s" % offsets.get("idle"))


func _check_enemy_frames() -> void:
	for key in ENEMY_FRAMES:
		var frames := load(ENEMY_FRAMES[key]) as SpriteFrames
		_check(frames != null, "no se pudo cargar %s_frames.tres" % key)
		if frames == null:
			continue
		for anim in ["idle", "caminar", "ataque", "danio", "muerte"]:
			_check(frames.has_animation(anim), "%s: falta %s" % [key, anim])
		_check(not frames.get_animation_loop(&"ataque"), "%s: ataque no debe repetirse" % key)
		var definition = load(ENEMY_DEFINITIONS[key])
		_check(definition != null, "%s: falta la definición" % key)
		if definition == null:
			continue
		_check(definition.visual != null, "%s: falta EnemyVisualProfile" % key)
		if definition.visual != null:
			_check(definition.visual.sprite_frames != null, "%s: la definición no tiene frames" % key)
			_check(not definition.visual.art_faces_right, "%s: el arte mira a la izquierda" % key)
		_check(definition.behavior_scene != null, "%s: behavior_scene roto" % key)


func _check_player_scene() -> void:
	var scene := load("res://assets/player.tscn") as PackedScene
	_check(scene != null, "no se pudo cargar assets/player.tscn")
	if scene == null:
		return
	var player := scene.instantiate()
	add_child(player)
	await get_tree().process_frame
	var sprite = player.get_node_or_null("Sprite")
	_check(sprite != null, "player.tscn no tiene nodo Sprite")
	if sprite != null:
		_check(sprite.sprite_frames != null, "el Sprite no tiene frames")
		_check(sprite.sprite_frames.has_animation(&"idle"), "el Sprite no tiene idle")
	var shapes := 0
	for child in player.get_children():
		if child is CollisionShape2D:
			shapes += 1
	_check(shapes == 1, "el jugador debe tener un único CollisionShape2D (tiene %d)" % shapes)
	player.queue_free()
	await get_tree().process_frame


func _check_enemy_scene() -> void:
	var scene := load("res://scenes/enemies/act1/diablillo.tscn") as PackedScene
	_check(scene != null, "no se pudo cargar diablillo.tscn")
	if scene == null:
		return
	var enemy := scene.instantiate()
	add_child(enemy)
	await get_tree().physics_frame
	_check(enemy is EnemyBase, "diablillo.tscn no instancia EnemyBase")
	_check(enemy.definition != null, "diablillo.tscn no tiene definición")
	_check(enemy.get_node_or_null("Sprite") != null, "el enemigo no creó su Sprite")
	enemy.queue_free()
	await get_tree().process_frame


func _check_legacy_diablillo_alias() -> void:
	var scene := load("res://animations/diablillo.tscn") as PackedScene
	_check(scene != null, "el acceso historico animations/diablillo.tscn debe seguir abriendo")
	if scene == null:
		return
	var enemy := scene.instantiate()
	add_child(enemy)
	await get_tree().physics_frame
	_check(enemy is EnemyBase, "el acceso historico debe instanciar el Diablillo real")
	_check(enemy.get_node_or_null("Animator") == null, "el acceso historico no debe usar el Animator obsoleto")
	enemy.queue_free()
	await get_tree().process_frame


func _check_level(path: String, expect_enemy: bool) -> void:
	var scene := load(path) as PackedScene
	_check(scene != null, "no se pudo cargar " + path)
	if scene == null:
		return
	var level := scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ground := level.get_node_or_null("TileMaps/Ground") as TileMapLayer
	_check(ground != null, "%s: falta TileMaps/Ground" % path)
	if ground != null:
		_check(ground.tile_set != null, "%s: Ground sin TileSet" % path)
		_check(ground.get_used_cells().size() > 0, "%s: Ground no tiene celdas" % path)
		if ground.tile_set != null:
			_check(ground.tile_set.get_physics_layers_count() > 0, "%s: TileSet sin física" % path)
	_check(level.get_node_or_null("TileMaps/Decoration") is TileMapLayer, "%s: falta Decoration" % path)
	_check(level.get_node_or_null("Environment/Killzone") != null, "%s: falta Killzone" % path)
	_check(level.get_node_or_null("Entities/Player") != null, "%s: falta Player" % path)
	_check(level.get_node_or_null("Entities/SpawnPoint") != null, "%s: falta SpawnPoint" % path)
	_check(level.get_node_or_null("Checkpoints/Checkpoint") != null, "%s: falta Checkpoint" % path)
	var camera := level.get_node_or_null("Entities/Player/Camera2D") as Camera2D
	_check(camera != null, "%s: falta Camera2D" % path)
	if camera != null:
		_check(camera.limit_right > camera.limit_left, "%s: límites de cámara inválidos" % path)
		_check(camera.position_smoothing_enabled, "%s: cámara sin suavizado" % path)
	if expect_enemy:
		_check(level.get_node_or_null("Enemies/Diablillo") != null, "%s: falta el enemigo de ejemplo" % path)
	level.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
