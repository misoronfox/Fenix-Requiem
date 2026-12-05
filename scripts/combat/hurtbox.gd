class_name Hurtbox
extends Area2D
## Zona de recepción de daño de tamaño personalizado (F1-03).
##
## El `Hurtbox` no escucha: es `monitorable` para que el `Hitbox` enemigo lo
## detecte y redirige el golpe al cuerpo dueño. Sirve para jefes con áreas
## grandes o para partes concretas (cabeza, núcleo).
##
## Si el cuerpo no declara `hit()`, degrada a `take_damage(amount)`, igual que
## `Hitbox`.

signal hurt(hitbox: Hitbox)

@export var team: CollisionLayers.Team = CollisionLayers.Team.ENEMY
@export var damage_multiplier := 1.0
@export var owner_body: NodePath

var _owner: Node


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_layer = CollisionLayers.body_layer(team)
	collision_mask = 0
	_owner = get_node_or_null(owner_body) if not owner_body.is_empty() else get_parent()


func owner_body_node() -> Node:
	return _owner


func receive(hitbox: Hitbox) -> void:
	if hitbox == null or _owner == null:
		return
	var damage := hitbox.damage * damage_multiplier
	var from_dir := signf(_owner.global_position.x - hitbox.global_position.x)
	if is_zero_approx(from_dir):
		from_dir = 1.0

	if _owner.has_method("hit"):
		_owner.hit(damage, from_dir, hitbox.heavy)
	elif _owner.has_method("take_damage"):
		_owner.take_damage(int(round(damage)))

	if hitbox.status_effect != null and _owner.has_method("apply_status"):
		_owner.apply_status(hitbox.status_effect)

	hurt.emit(hitbox)
