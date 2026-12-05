class_name ChargerEnemy
extends EnemyBase
## Arquetipo de embestida: se alinea en horizontal, fija la dirección y elige
## un `DashAttackDefinition`. La dirección queda bloqueada mientras dura el
## ataque; F1-07 implementa el desplazamiento real.

const ACCELERATION := 8.0
const ALIGNMENT_TOLERANCE := 24.0

var _locked_facing := 1.0


func _think(delta: float) -> void:
	var player := get_player()
	if player == null:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * ACCELERATION * delta)
		return

	_notice_player()
	var offset := player.global_position - global_position
	var distance := offset.length()

	if state == State.ATTACK:
		# La carga no gira a mitad de camino.
		facing = _locked_facing
	else:
		if absf(offset.x) > 1.0:
			facing = signf(offset.x)
		_locked_facing = facing

	var target_speed := 0.0
	if distance > preferred_range.x:
		target_speed = facing * chase_speed
	velocity.x = move_toward(velocity.x, target_speed, move_speed * ACCELERATION * delta)

	if absf(offset.y) <= ALIGNMENT_TOLERANCE and distance <= preferred_range.y:
		if _try_pick_attack(distance):
			_locked_facing = facing
