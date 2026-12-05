class_name TeleportAttack
extends AttackBase
## Ataque con teletransporte previo (F1-07).
##
## Durante el *windup* el enemigo se mantiene en su posición; al entrar en
## `ACTIVE` salta al destino, se orienta al objetivo y recién entonces activa
## su hitbox. `invulnerable_during_teleport` se delega al atacante si expone
## `set_invulnerable(bool)`.

var _destination := Vector2.ZERO


func _begin_windup() -> void:
	super._begin_windup()
	_destination = _compute_destination()
	var teleport := definition as TeleportAttackDefinition
	if teleport != null and teleport.invulnerable_during_teleport:
		_set_invulnerable(true)


func _begin_active() -> void:
	_apply_teleport()
	_set_invulnerable(false)
	super._begin_active()


func destination() -> Vector2:
	return _destination


func _compute_destination() -> Vector2:
	if attacker == null:
		return Vector2.ZERO
	var teleport := definition as TeleportAttackDefinition
	if teleport == null or target == null:
		return attacker.global_position

	var from := attacker.global_position
	var to := target.global_position
	var toward := to - from
	var direction := toward.normalized() if toward.length_squared() > 0.0001 else Vector2(facing, 0.0)
	var destination_point := to + direction * teleport.teleport_distance
	if not teleport.teleport_behind_target:
		destination_point = to - direction * teleport.teleport_distance

	var offset := destination_point - from
	if offset.length() > teleport.max_offset and teleport.max_offset > 0.0:
		destination_point = from + offset.normalized() * teleport.max_offset
	return destination_point


func _apply_teleport() -> void:
	if attacker == null:
		return
	attacker.global_position = _destination
	if target != null:
		var direction := signf(target.global_position.x - attacker.global_position.x)
		if not is_zero_approx(direction):
			attacker.set("facing", direction)


func _set_invulnerable(value: bool) -> void:
	if attacker != null and attacker.has_method("set_invulnerable"):
		attacker.set_invulnerable(value)
