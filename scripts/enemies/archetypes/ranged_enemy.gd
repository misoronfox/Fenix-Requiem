class_name RangedEnemy
extends EnemyBase
## Arquetipo a distancia: mantiene la banda `preferred_range`, hace *strafe*
## alternando cada dos beats y elige ataques de proyectil o de línea cuando
## está en posición.

const ACCELERATION := 8.0
const STRAFE_FACTOR := 0.45


func _think(delta: float) -> void:
	var player := get_player()
	if player == null:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * ACCELERATION * delta)
		return

	_notice_player()
	var offset := player.global_position - global_position
	var distance := offset.length()
	if absf(offset.x) > 1.0:
		facing = signf(offset.x)

	var target_speed := 0.0
	if distance < preferred_range.x:
		target_speed = -facing * move_speed
	elif distance > preferred_range.y:
		target_speed = facing * chase_speed
	else:
		# Strafe determinista por compás: dos beats en un sentido, dos en el otro.
		var strafe := 1.0 if beat_index % 4 < 2 else -1.0
		target_speed = facing * move_speed * STRAFE_FACTOR * strafe

	velocity.x = move_toward(velocity.x, target_speed, move_speed * ACCELERATION * delta)

	if distance <= preferred_range.y and distance >= preferred_range.x:
		_try_pick_attack(distance)
