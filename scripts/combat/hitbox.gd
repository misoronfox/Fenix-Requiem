class_name Hitbox
extends Area2D
## Zona de daño activa durante una ventana corta (F1-03).
##
## Es un `Area2D` en la capa de su equipo y detecta el cuerpo contrario y los
## `Hurtbox` de ese equipo. Aplica daño a cualquier objetivo con
## `hit(dmg, from_dir, heavy)`; si no existe, degrada a `take_damage(amount)`.
##
## Los estados alterados son opcionales: si el objetivo implementa
## `apply_status(effect)` se aplican; si no, solo se hace daño.

signal target_hit(target: Node, damage: float)

@export var team: CollisionLayers.Team = CollisionLayers.Team.PLAYER
@export var damage := 10.0
@export var knockback := 80.0
@export var heavy := false
@export var status_effect: StatusEffectDefinition
@export var max_targets := 0
@export var hit_once_per_target := true
@export var repeat_interval := 0.25
@export var active_time := 0.15
@export var source: Node2D

var _active := false
var _life := 0.0
var _hit_times := {}
var _hit_count := 0


func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = CollisionLayers.hitbox_layer(team)
	collision_mask = CollisionLayers.hitbox_mask(team)
	body_entered.connect(_try_hit)
	area_entered.connect(_try_hit)


## Activa la ventana de daño. `duration` en segundos; negativo usa `active_time`.
func activate(duration: float = -1.0) -> void:
	if duration >= 0.0:
		active_time = duration
	_active = true
	_life = maxf(active_time, 0.01)
	_hit_times.clear()
	_hit_count = 0
	monitoring = true


func deactivate() -> void:
	_active = false
	monitoring = false


func is_active() -> bool:
	return _active


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_sweep()
	_life -= delta
	if _life <= 0.0:
		deactivate()


## Sondeo explícito para detectar objetivos que ya estaban solapados al activar.
func _sweep() -> void:
	for body in get_overlapping_bodies():
		_try_hit(body)
	for area in get_overlapping_areas():
		_try_hit(area)


func _try_hit(node: Node) -> void:
	var target := _resolve_target(node)
	if target == null or target == source:
		return
	var id := target.get_instance_id()
	if not _can_hit(id):
		return
	if max_targets > 0 and _hit_count >= max_targets:
		return
	_hit_times[id] = Time.get_ticks_msec() / 1000.0
	_hit_count += 1
	_apply(node, target)
	target_hit.emit(target, damage)


func _can_hit(id: int) -> bool:
	if not _hit_times.has(id):
		return true
	if hit_once_per_target:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	return now - float(_hit_times[id]) >= repeat_interval


func _resolve_target(node: Node) -> Node:
	if node is Hurtbox:
		return (node as Hurtbox).owner_body_node()
	return node


func _apply(node: Node, target: Node) -> void:
	var from_dir := signf(target.global_position.x - global_position.x)
	if is_zero_approx(from_dir):
		from_dir = 1.0

	if node is Hurtbox:
		(node as Hurtbox).receive(self)
	elif target.has_method("hit"):
		target.hit(damage, from_dir, heavy)
	elif target.has_method("take_damage"):
		target.take_damage(int(round(damage)))

	_apply_status(target)


func _apply_status(target: Node) -> void:
	if status_effect == null:
		return
	if target.has_method("apply_status"):
		target.apply_status(status_effect)
