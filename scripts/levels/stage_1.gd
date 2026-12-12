extends "res://scripts/levels/level_template.gd"
## Stage 1 completo: recorrido, checkpoints, arena y jefe final.
##
## El nivel usa `auto_respawn = false`: al morir emite Game Over a la GUI y
## espera la decisión del jugador. La arena del jefe ajusta la cámara y al
## derrotarlo dispara Victoria / Stage Clear.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

@export var boss_arena_bounds := Rect2()
@export var level_bounds := Rect2()

@onready var hud = get_node_or_null("UI/GameHUD")
@onready var boss_trigger = get_node_or_null("BossArena/BossTrigger")
@onready var boss = get_node_or_null("Enemies/Boss")

var _boss_active := false
var _victory_pending := false


func _ready() -> void:
	auto_respawn = false
	super._ready()
	if level_bounds.size.x > 0.0 and level_bounds.size.y > 0.0:
		set_camera_bounds(level_bounds, false)
	if hud != null:
		hud.set_level_title("STAGE 1 — EL PUERTO")
		hud.retry_requested.connect(_on_retry_requested)
		hud.restart_requested.connect(_on_restart_requested)
		hud.menu_requested.connect(_on_menu_requested)
	if boss_trigger != null:
		boss_trigger.boss_started.connect(_on_boss_started)
		boss_trigger.boss_health_changed.connect(_on_boss_health_changed)
		boss_trigger.boss_defeated.connect(_on_boss_defeated)
	player_downed.connect(_on_player_downed)
	player_revived.connect(_on_player_revived)


func _on_player_downed() -> void:
	if is_level_finished():
		return
	EventBus.game_over.emit()


func _on_player_revived() -> void:
	if _boss_active:
		set_camera_bounds(boss_arena_bounds, true)
	else:
		set_camera_bounds(level_bounds, true)


func _on_retry_requested() -> void:
	if hud != null:
		hud.dismiss_overlays()
	get_tree().paused = false
	Conductor.set_speed(1.0)
	revive_from_checkpoint()


func _on_restart_requested() -> void:
	get_tree().paused = false
	Conductor.set_speed(1.0)
	get_tree().reload_current_scene()


func _on_menu_requested() -> void:
	get_tree().paused = false
	Conductor.set_speed(1.0)
	get_tree().change_scene_to_file(MAIN_MENU)


func _on_boss_started(target: Node) -> void:
	_boss_active = true
	set_camera_bounds(boss_arena_bounds, true)
	GameState.message.emit("¡KRAMPUS DESPIERTA!")
	var boss_name := "KRAMPUS"
	var maximum := 1.0
	if target.get("definition") != null:
		var definition = target.get("definition")
		boss_name = String(definition.display_name).to_upper()
		maximum = float(target.get("max_hp"))
	EventBus.boss_engaged.emit(boss_name, maximum)


func _on_boss_health_changed(current: float, maximum: float) -> void:
	EventBus.boss_health_changed.emit(current, maximum)


func _on_boss_defeated() -> void:
	if _victory_pending:
		return
	_victory_pending = true
	EventBus.boss_defeated.emit()
	GameState.message.emit("Stage Clear — El puerto es tuyo")
	set_camera_bounds(level_bounds, true)
	finish_level()
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		EventBus.victory.emit()
