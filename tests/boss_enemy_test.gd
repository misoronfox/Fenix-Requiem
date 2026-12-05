extends Node
## Prueba de humo de `BossEnemy` y `MinibossEnemy` (F1-10): fases, transición,
## invulnerabilidad, límite de repeticiones, multiplicadores e intro.

var errors: PackedStringArray = []


func _ready() -> void:
	_test_initial_phase()
	_test_transition()
	_test_repeat_limit()
	_test_intro()
	_test_miniboss()
	await _test_boss_scene()

	if errors.is_empty():
		print("BOSS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_initial_phase() -> void:
	var high := _phase("Fase alta", 1.0, [_attack(&"high_attack", 5.0)])
	var low := _phase("Fase baja", 0.5, [_attack(&"low_attack", 8.0)])
	var definition := _boss_definition([low, high])
	var boss := _spawn_boss(definition)
	_check(boss.phase_index == 0, "las fases se ordenan de mayor a menor umbral")
	_check(boss.current_phase == high, "la fase inicial es la de mayor umbral")
	_check(boss.phase_label() == "Fase alta", "phase_label devuelve el nombre de la fase")
	_check(boss.attacks_in_range(50.0).has(high.attacks[0]), "la fase activa aporta sus ataques")
	_check(not boss.attacks_in_range(50.0).has(low.attacks[0]), "los ataques de otra fase no se ofrecen")
	_cleanup(boss)
	await get_tree().process_frame


func _test_transition() -> void:
	var high := _phase("Fase 1", 1.0, [_attack(&"phase1_attack", 5.0)])
	high.transition_beats = 0.5
	var low := _phase("Fase 2", 0.5, [_attack(&"phase2_attack", 9.0)])
	low.damage_multiplier = 2.0
	var definition := _boss_definition([high, low])
	var boss := _spawn_boss(definition)

	var started := {"count": 0}
	var finished := {"count": 0}
	boss.phase_transition_started.connect(func(_i: int, _p: BossPhase) -> void: started["count"] += 1)
	boss.phase_transition_finished.connect(func(_i: int, _p: BossPhase) -> void: finished["count"] += 1)

	boss.hit(60.0, -1, true)
	_check(boss.hp <= 50.0, "el golpe baja la vida por debajo del umbral")
	_check(started["count"] == 1, "cruzar el umbral inicia la transición")
	_check(boss.invulnerable, "la transición es invulnerable")

	var hp_before := boss.hp
	boss.hit(10.0, -1, true)
	_check(is_equal_approx(boss.hp, hp_before), "durante la transición no entra daño")

	boss._think(1.0)
	_check(finished["count"] == 1, "la transición termina tras los beats configurados")
	_check(boss.phase_index == 1, "el jefe avanza a la fase siguiente")
	_check(boss.current_phase == low, "la fase activa es la nueva")
	_check(not boss.invulnerable, "al terminar la transición vuelve a ser vulnerable")

	_check(boss.try_start_attack(low.attacks[0]), "la nueva fase puede atacar")
	var runner := boss.attack_runner()
	if runner != null:
		_check(is_equal_approx(runner.damage_multiplier, 2.0), "el runner hereda damage_multiplier de la fase")
		runner.cancel()
	_cleanup(boss)
	await get_tree().process_frame


func _test_repeat_limit() -> void:
	var first := _attack(&"repeat_a", 4.0)
	var second := _attack(&"repeat_b", 4.0)
	var phase := _phase("Repeticiones", 1.0, [first, second])
	phase.max_repeats = 1
	phase.cooldown_multiplier = 0.0
	var definition := _boss_definition([phase])
	var boss := _spawn_boss(definition)

	_check(boss.try_start_attack(first), "el primer ataque arranca")
	_finish_runner(boss)
	_check(boss.pick_attack(50.0) == second, "max_repeats impide repetir el mismo ataque")

	_check(boss.try_start_attack(second), "el segundo ataque arranca")
	_finish_runner(boss)
	_check(boss.pick_attack(50.0) == first, "al cambiar de ataque se reinicia el contador de repeticiones")

	_cleanup(boss)
	await get_tree().process_frame


func _test_intro() -> void:
	var definition := _boss_definition([_phase("Única", 1.0, [_attack(&"intro_attack", 3.0)])])
	var boss := _spawn_boss(definition)
	var finished := {"count": 0}
	boss.intro_finished.connect(func() -> void: finished["count"] += 1)

	boss.begin_intro(0.5)
	_check(boss.invulnerable, "la intro es invulnerable")
	_check(boss._in_intro, "la intro queda activa")
	boss._think(1.0)
	_check(finished["count"] == 1, "la intro termina y emite intro_finished")
	_check(not boss.invulnerable, "al terminar la intro el jefe es vulnerable")

	_cleanup(boss)
	await get_tree().process_frame


func _test_miniboss() -> void:
	var definition := _boss_definition([], EnemyDefinition.Role.MINIBOSS)
	definition.attacks = [_attack(&"miniboss_attack", 6.0)]
	var boss := MinibossEnemy.new()
	boss.definition = definition
	add_child(boss)

	_check(boss.phase_count() == 1, "el minijefe sintetiza una fase con definition.attacks")
	_check(boss.is_in_group("minibosses"), "el minijefe entra al grupo minibosses")
	var hp_before := boss.hp
	boss.hit(10.0, -1, true)
	_check(boss.phase_index == 0, "un minijefe no cambia de fase")
	_check(boss.hp < hp_before, "el minijefe recibe daño normal")

	_cleanup(boss)
	await get_tree().process_frame


func _test_boss_scene() -> void:
	EnemyDatabase.clear()
	var definition := _boss_definition([_phase("Escena", 1.0, [_attack(&"scene_attack", 3.0)])])
	definition.behavior_scene = preload("res://scenes/enemies/boss_enemy.tscn")
	EnemyDatabase.register(definition)
	var root := Node2D.new()
	add_child(root)
	var boss := EnemyFactory.spawn(definition.id, root, Vector2(10, 20))
	_check(boss is BossEnemy, "EnemyFactory instancia el boss_enemy.tscn")
	if boss != null:
		_check(boss.is_in_group("bosses"), "un jefe entra al grupo bosses")
	root.queue_free()
	EnemyDatabase.clear()
	await get_tree().process_frame


func _boss_definition(phases: Array, role := EnemyDefinition.Role.BOSS) -> EnemyDefinition:
	var definition := EnemyDefinition.new()
	definition.id = &"test_boss" if role == EnemyDefinition.Role.BOSS else &"test_miniboss"
	definition.display_name = "Jefe de prueba"
	definition.role = role
	definition.max_hp = 100.0
	definition.move_speed = 40.0
	definition.chase_speed = 60.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = preload("res://scenes/enemies/boss_enemy.tscn")
	var typed: Array[BossPhase] = []
	for phase in phases:
		typed.append(phase)
	definition.phases = typed
	return definition


func _phase(label: String, threshold: float, attacks: Array) -> BossPhase:
	var phase := BossPhase.new()
	phase.display_name = label
	phase.hp_threshold = threshold
	var typed: Array[AttackDefinition] = []
	for attack in attacks:
		typed.append(attack)
	phase.attacks = typed
	phase.transition_beats = 0.0
	phase.max_repeats = 2
	return phase


func _attack(id: StringName, damage: float) -> MeleeArcAttackDefinition:
	var attack := MeleeArcAttackDefinition.new()
	attack.id = id
	attack.display_name = String(id)
	attack.telegraph = TelegraphDefinition.new()
	attack.hitbox = HitboxDefinition.new()
	attack.damage = damage
	attack.range_min = 0.0
	attack.range_max = 200.0
	attack.windup_beats = 0.0
	attack.active_beats = 0.1
	attack.recover_beats = 0.0
	attack.cooldown_beats = 0.0
	attack.weight = 1.0
	return attack


func _spawn_boss(definition: EnemyDefinition) -> BossEnemy:
	var boss := BossEnemy.new()
	boss.definition = definition
	boss.position = Vector2(0, 0)
	add_child(boss)
	return boss


func _finish_runner(boss: BossEnemy) -> void:
	var runner := boss.attack_runner()
	if runner == null:
		return
	runner.advance(0.01)
	runner.advance(10.0)
	runner.advance(10.0)


func _cleanup(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
