class_name MeleeEnemy
extends EnemyBase
## Arquetipo cuerpo a cuerpo: persigue hasta `preferred_range`, se detiene y
## elige un ataque de su definición. La ejecución del ataque llega en F1-05.

const ACCELERATION := 8.0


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
	if distance > preferred_range.y:
		target_speed = facing * chase_speed
	elif distance < preferred_range.x:
		target_speed = -facing * move_speed

	velocity.x = move_toward(velocity.x, target_speed, move_speed * ACCELERATION * delta)

	if distance <= preferred_range.y and distance >= preferred_range.x:
		_try_pick_attack(distance)
