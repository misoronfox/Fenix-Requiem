extends Area2D
## Disparador de la arena del jefe.
##
## Al cruzar al jugador: cierra la compuerta, activa al jefe, ajusta la cámara
## (el nivel escucha `boss_started`) y comienza la intro. Reenvía la vida del
## jefe y avisa cuando muere para abrir la salida.

signal boss_started(boss: Node)
signal boss_health_changed(current: float, maximum: float)
signal boss_defeated

const CollisionLayersScript := preload("res://scripts/combat/collision_layers.gd")

@export var boss_path: NodePath
@export var gate_path: NodePath
@export var intro_beats := 2.0

var _engaged := false
var _boss: Node = null
var _gate: Node = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = CollisionLayersScript.PLAYER
	monitoring = true
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func engage() -> bool:
	if _engaged:
		return false
	_boss = get_node_or_null(boss_path)
	if _boss == null:
		push_warning("BossTrigger: no se encontró el jefe en %s" % boss_path)
		return false
	_engaged = true
	_gate = get_node_or_null(gate_path)
	if _gate != null and _gate.has_method("close"):
		_gate.close()

	_boss.visible = true
	_boss.process_mode = Node.PROCESS_MODE_INHERIT
	if _boss.has_signal("health_changed") and not _boss.health_changed.is_connected(_on_boss_health):
		_boss.health_changed.connect(_on_boss_health)
	if _boss.has_signal("died") and not _boss.died.is_connected(_on_boss_died):
		_boss.died.connect(_on_boss_died)
	if _boss.has_method("begin_intro"):
		_boss.begin_intro(intro_beats)

	boss_started.emit(_boss)
	_on_boss_health(_boss.hp, _boss.max_hp)
	return true


func is_engaged() -> bool:
	return _engaged


func get_boss() -> Node:
	return _boss


## Limpia arena, vida, fases y ataques para que Reintentar sea una pelea nueva.
func reset_encounter() -> bool:
	if _boss == null:
		_boss = get_node_or_null(boss_path)
	if _boss == null or not is_instance_valid(_boss):
		return false
	if _boss.has_signal("health_changed") and _boss.health_changed.is_connected(_on_boss_health):
		_boss.health_changed.disconnect(_on_boss_health)
	if _boss.has_signal("died") and _boss.died.is_connected(_on_boss_died):
		_boss.died.disconnect(_on_boss_died)
	if _boss.has_method("reset_for_retry"):
		_boss.reset_for_retry()
	_gate = get_node_or_null(gate_path)
	if _gate != null and _gate.has_method("open"):
		_gate.open()
	_engaged = false
	return true


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	engage()


func _on_boss_health(current: float, maximum: float) -> void:
	boss_health_changed.emit(current, maximum)


func _on_boss_died(_enemy: Node) -> void:
	if _gate != null and _gate.has_method("open"):
		_gate.open()
	boss_defeated.emit()
