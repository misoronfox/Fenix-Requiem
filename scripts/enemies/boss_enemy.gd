class_name BossEnemy
extends EnemyBase
## Jefe con fases data-driven (F1-10).
##
## Cada `BossPhase` tiene su propio moveset, multiplicadores y umbral de HP.
## El jefe elige ataques de la fase activa, evita repetir el mismo más de
## `max_repeats` veces seguidas y hace transiciones invulnerables entre fases.
##
## No contiene la lógica de cada ataque: solo la secuencia y los modificadores.

signal phase_changed(index: int, phase: BossPhase)
signal phase_transition_started(index: int, phase: BossPhase)
signal phase_transition_finished(index: int, phase: BossPhase)
signal intro_started
signal intro_finished

var phases: Array[BossPhase] = []
var phase_index := 0
var current_phase: BossPhase = null
var invulnerable := false

var _transitioning := false
var _transition_timer := 0.0
var _transition_target := -1
var _in_intro := false
var _intro_timer := 0.0
var _last_attack: AttackDefinition = null
var _repeat_count := 0


func _on_ready() -> void:
	_build_phases()
	if phases.is_empty():
		push_warning("%s: jefe sin fases" % name)
		return
	_apply_phase(0)


func _on_damaged(_amount: float, _heavy: bool) -> void:
	if is_dead() or _transitioning or _in_intro:
		return
	if not _can_transition():
		return
	var target := _phase_for_ratio(hp / maxf(max_hp, 0.001))
	if target > phase_index:
		_begin_transition(target)


func _think(delta: float) -> void:
	if _in_intro:
		_intro_timer -= delta
		if _intro_timer <= 0.0:
			_finish_intro()
		return
	if _transitioning:
		_transition_timer -= delta
		if _transition_timer <= 0.0:
			_finish_transition()
		return
	_think_phase(delta)


func _think_phase(delta: float) -> void:
	if current_phase == null:
		return
	var player := get_player()
	if player == null:
		return
	_notice_player()
	var distance := global_position.distance_to(player.global_position)
	var direction := signf(player.global_position.x - global_position.x)
	if not is_zero_approx(direction):
		facing = direction
	if distance > preferred_range.y:
		velocity.x = direction * chase_speed
	elif distance < preferred_range.x:
		velocity.x = -direction * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 8.0 * delta)
		_try_pick_attack(distance)


# --- Fases -------------------------------------------------------------------


func _build_phases() -> void:
	phases.clear()
	if definition != null and not definition.phases.is_empty():
		for phase in definition.phases:
			if phase != null:
				phases.append(phase)
	if phases.is_empty():
		var synthetic := BossPhase.new()
		synthetic.display_name = definition.display_name if definition != null else str(name)
		synthetic.hp_threshold = 1.0
		if definition != null:
			synthetic.attacks = definition.attacks.duplicate()
		phases.append(synthetic)
	phases.sort_custom(func(a: BossPhase, b: BossPhase) -> bool: return a.hp_threshold > b.hp_threshold)


func _apply_phase(index: int) -> void:
	if index < 0 or index >= phases.size():
		return
	phase_index = index
	current_phase = phases[index]
	if definition != null:
		move_speed = definition.move_speed * current_phase.move_speed_multiplier
		chase_speed = definition.chase_speed * current_phase.move_speed_multiplier
	_last_attack = null
	_repeat_count = 0
	phase_changed.emit(index, current_phase)


func _phase_for_ratio(ratio: float) -> int:
	var target := 0
	for index in phases.size():
		if ratio <= phases[index].hp_threshold:
			target = index
	return target


func _begin_transition(index: int) -> void:
	if index < 0 or index >= phases.size() or current_phase == null:
		return
	_transitioning = true
	_transition_target = index
	_transition_timer = maxf(current_phase.transition_beats, 0.0) * Conductor.sec_per_beat
	invulnerable = phases[index].invulnerable_during_transition
	interrupt_attack()
	state = State.IDLE
	velocity.x = 0.0
	phase_transition_started.emit(index, phases[index])
	if _transition_timer <= 0.0:
		_finish_transition()


func _finish_transition() -> void:
	if not _transitioning:
		return
	var target := _transition_target
	_transitioning = false
	_transition_target = -1
	invulnerable = false
	_apply_phase(target)
	state = State.CHASE
	phase_transition_finished.emit(phase_index, current_phase)


## Los minijefes no cambian de fase.
func _can_transition() -> bool:
	return true


func begin_intro(beats := 2.0) -> void:
	if is_dead():
		return
	_in_intro = true
	invulnerable = true
	_intro_timer = maxf(beats, 0.0) * Conductor.sec_per_beat
	interrupt_attack()
	state = State.IDLE
	velocity.x = 0.0
	intro_started.emit()
	if _intro_timer <= 0.0:
		_finish_intro()


func _finish_intro() -> void:
	_in_intro = false
	invulnerable = false
	state = State.CHASE
	intro_finished.emit()


func phase_count() -> int:
	return phases.size()


func phase_label() -> String:
	return current_phase.display_name if current_phase != null else ""


func reset_for_retry() -> void:
	super.reset_for_retry()
	invulnerable = false
	_transitioning = false
	_transition_timer = 0.0
	_transition_target = -1
	_in_intro = false
	_intro_timer = 0.0
	_last_attack = null
	_repeat_count = 0
	if not phases.is_empty():
		_apply_phase(0)


# --- Ataques de la fase ------------------------------------------------------


func attacks_in_range(distance: float) -> Array[AttackDefinition]:
	var result: Array[AttackDefinition] = []
	if current_phase == null or _transitioning or _in_intro:
		return result
	var max_repeats := maxi(current_phase.max_repeats, 1)
	for attack in current_phase.attacks:
		if attack == null or not attack.is_in_range(distance):
			continue
		if attack == _last_attack and _repeat_count >= max_repeats:
			continue
		result.append(attack)
	return result


func try_start_attack(attack: AttackDefinition) -> bool:
	if not super.try_start_attack(attack):
		return false
	if attack == _last_attack:
		_repeat_count += 1
	else:
		_last_attack = attack
		_repeat_count = 1
	return true


func mark_attack_used(attack: AttackDefinition) -> void:
	if attack == null:
		return
	var multiplier := current_phase.cooldown_multiplier if current_phase != null else 1.0
	_cooldowns[_attack_key(attack)] = maxf(attack.cooldown_beats, 0.0) * Conductor.sec_per_beat * multiplier


func _configure_runner(runner: AttackBase) -> void:
	if runner != null and current_phase != null:
		runner.damage_multiplier = current_phase.damage_multiplier


func can_be_staggered(heavy: bool) -> bool:
	if _transitioning or _in_intro or invulnerable:
		return false
	return super.can_be_staggered(heavy)


func hit(dmg: float, from_dir: int, heavy: bool) -> void:
	if invulnerable:
		return
	super.hit(dmg, from_dir, heavy)
