class_name DashAttack
extends AttackBase
## Embestida o picada con desplazamiento (F1-07).
##
## La dirección se fija al empezar el *windup* y no se corrige durante el
## desplazamiento. La ventana activa dura `dash_duration_beats` y recorre
## `dash_distance` a velocidad constante. Con `stop_on_wall`, el cuerpo se
## detiene antes de atravesar una pared.

var _travelled := 0.0
var _dash_direction := Vector2.RIGHT
var _blocked := false


func _begin_windup() -> void:
	_travelled = 0.0
	_blocked = false
	super._begin_windup()


func _begin_active() -> void:
	# Usa la última dirección seguida durante el windup y después la bloquea.
	var dash := definition as DashAttackDefinition
	if dash != null and dash.diagonal:
		_dash_direction = Vector2(facing, -1.0).normalized()
	else:
		_dash_direction = Vector2(facing, 0.0)
	super._begin_active()


## La ventana activa del dash la marca `dash_duration_beats`, no `active_beats`.
func active_seconds() -> float:
	var dash := definition as DashAttackDefinition
	if dash == null:
		return super.active_seconds()
	return maxf(maxf(dash.dash_duration_beats, 0.0) * Conductor.sec_per_beat, 0.02)


func advance(delta: float) -> void:
	if phase == Phase.ACTIVE and not _blocked:
		_dash_step(delta)
	super.advance(delta)


func dash_direction() -> Vector2:
	return _dash_direction


func travelled() -> float:
	return _travelled


func is_blocked() -> bool:
	return _blocked


func _dash_step(delta: float) -> void:
	var dash := definition as DashAttackDefinition
	if dash == null or attacker == null:
		return
	var duration := active_seconds()
	if duration <= 0.0:
		return
	var step_length := minf(dash.dash_distance / duration * delta, dash.dash_distance - _travelled)
	if step_length <= 0.0:
		return
	var motion := _dash_direction * step_length
	if dash.stop_on_wall and attacker is CharacterBody2D:
		if (attacker as CharacterBody2D).test_move(attacker.global_transform, motion):
			_blocked = true
			return
	attacker.global_position += motion
	_travelled += step_length
