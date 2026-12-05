class_name ComboAttack
extends AttackBase
## Secuencia de `AttackStep` encadenados (F1-07).
##
## No tiene hitbox propio: crea un runner hijo por cada paso y lo avanza de
## forma manual (`set_process(false)`), de modo que el combo controla el ritmo.
## Cada paso respeta su `delay_beats` y su `repeat`; los ataques hijos conservan
## su propia telegrafía y ventana activa.

var _step_index := 0
var _repeat_left := 0
var _delay_left := 0.0
var _current: AttackBase


func execute(owner: Node2D, attack_target: Node2D) -> bool:
	if definition == null or phase != Phase.IDLE:
		return false
	attacker = owner
	target = attack_target
	facing = _resolve_facing()
	phase = Phase.ACTIVE
	_step_index = 0
	_prepare_step()
	return true


func advance(delta: float) -> void:
	if phase != Phase.ACTIVE:
		return
	if _current != null:
		if is_instance_valid(_current):
			_current.advance(delta)
		return
	var steps := _steps()
	if _step_index >= steps.size():
		_finish_combo()
		return
	_delay_left -= delta
	if _delay_left > 0.0:
		return
	_start_repeat()


func cancel() -> void:
	if phase == Phase.DONE or phase == Phase.IDLE:
		return
	phase = Phase.DONE
	if _current != null and is_instance_valid(_current):
		var child := _current
		_current = null
		child.cancel()
	finished.emit(self)
	queue_free()


func _steps() -> Array[AttackStep]:
	var combo := definition as ComboAttackDefinition
	if combo == null:
		var empty: Array[AttackStep] = []
		return empty
	return combo.steps


func _prepare_step() -> void:
	var steps := _steps()
	if _step_index >= steps.size():
		_delay_left = 0.0
		return
	var step := steps[_step_index]
	_repeat_left = maxi(step.repeat, 1) if step != null else 0
	_delay_left = _beats_to_seconds(step.delay_beats) if step != null else 0.0


func _start_repeat() -> void:
	var steps := _steps()
	var step := steps[_step_index] if _step_index < steps.size() else null
	if step == null or step.attack == null:
		_advance_step()
		return
	var runner := AttackFactory.create(step.attack)
	if runner == null:
		_advance_step()
		return
	runner.definition = step.attack
	add_child(runner)
	runner.set_process(false)
	runner.finished.connect(_on_child_finished)
	if not runner.execute(attacker, target):
		runner.queue_free()
		_advance_step()
		return
	_current = runner
	_repeat_left -= 1


func _on_child_finished(child: AttackBase) -> void:
	if _current == child:
		_current = null
	if phase != Phase.ACTIVE:
		return
	if _repeat_left > 0:
		_delay_left = 0.0
		return
	_advance_step()


func _advance_step() -> void:
	_current = null
	_step_index += 1
	_prepare_step()
	if _step_index >= _steps().size():
		_finish_combo()


func _finish_combo() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	finished.emit(self)
	queue_free()


func _beats_to_seconds(beats: float) -> float:
	return maxf(beats, 0.0) * Conductor.sec_per_beat
