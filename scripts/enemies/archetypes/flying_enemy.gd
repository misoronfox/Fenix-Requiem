class_name FlyingEnemy
extends EnemyBase
## Arquetipo volador: mantiene `hover_height` sobre su altura de aparición,
## se posiciona en horizontal y elige entre picada o ataque a distancia según
## lo que declare su definición.

const ACCELERATION := 6.0
const VERTICAL_ACCELERATION := 240.0
const MAX_VERTICAL_SPEED := 70.0

var _hover_origin := 0.0


func _on_ready() -> void:
	_hover_origin = global_position.y


func _think(delta: float) -> void:
	var player := get_player()
	if player == null:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * ACCELERATION * delta)
		_hover(delta)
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
	_hover(delta)

	if distance <= preferred_range.y and distance >= preferred_range.x:
		_try_pick_attack(distance)


func _hover(delta: float) -> void:
	var height := definition.hover_height if definition else 0.0
	var target_y := _hover_origin - height
	var desired := clampf((target_y - global_position.y) * 3.0, -MAX_VERTICAL_SPEED, MAX_VERTICAL_SPEED)
	velocity.y = move_toward(velocity.y, desired, VERTICAL_ACCELERATION * delta)
