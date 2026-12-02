extends Node2D
## Punto de entrada: carga etapas, crea a la Agente, la cámara y el HUD.

const LevelScript := preload("res://scripts/level.gd")
const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const CodaScript := preload("res://scripts/coda.gd")

var level: Node2D
var player: CharacterBody2D
var hud: Control
var coda: Node
var current := 0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#0b0a12"))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	layer.add_child(hud)
	coda = CodaScript.new()
	add_child(coda)
	load_level(0)


func load_level(index: int) -> void:
	Conductor.set_speed(1.0)
	if level:
		level.queue_free()
	current = index
	level = LevelScript.new()
	add_child(level)
	var spawn: Vector2 = level.build(index)

	player = PlayerScript.new()
	player.position = spawn
	level.add_child(player)
	level.player = player
	coda.observe(player, level)
	player.died.connect(_on_player_died)
	level.exit_reached.connect(_on_exit_reached)

	var cam := Camera2D.new()
	var size: Vector2 = level.level_size()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)

	hud.level_name = level.data.name
	hud.show_message(level.data.hint)


func _process(_delta: float) -> void:
	# Caída fuera del mapa
	if player and is_instance_valid(player) and player.position.y > level.level_size().y + 64:
		_on_player_died()


func _on_exit_reached() -> void:
	if current + 1 < LevelScript.LEVELS.size():
		call_deferred("load_level", current + 1)
	else:
		hud.show_message("Fin de la demo. El Oyabun te espera en lo alto del rascacielos Kurogane...")


func _on_player_died() -> void:
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	GameState.message.emit("La Agente cae... reintentando la etapa")
	call_deferred("load_level", current)
