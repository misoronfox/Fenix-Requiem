extends Node
## Prueba de contenido de Krampus (F2-03): dos fases, ataques y recompensa.

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(catalog.enemies.size() >= 6, "el catálogo incluye a Krampus")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"krampus")
	_check(definition != null, "existe Krampus")
	if definition == null:
		_finish()
		return

	_check(definition.role == EnemyDefinition.Role.BOSS, "Krampus es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 2, "tiene dos fases")
	if definition.phases.size() == 2:
		_check(definition.phases[0].hp_threshold > definition.phases[1].hp_threshold, "las fases están ordenadas")
		_check(definition.phases[0].attacks.size() == 2, "la primera fase tiene dos ataques")
		_check(definition.phases[1].damage_multiplier > 1.0, "la segunda fase pega más")
	_check(definition.reward != null and definition.reward.payload == &"tactical_headphones", "entrega Audífonos Tácticos")
	EnemyDatabase.load_catalog(catalog)

	var claw := _find_attack(definition, &"zarpazo_krampen")
	_check(claw is DashAttackDefinition, "Zarpazo del Krampen es un dash")
	if claw is DashAttackDefinition:
		_check((claw as DashAttackDefinition).diagonal, "el zarpazo salta en diagonal")
		_check((claw as DashAttackDefinition).dash_distance >= 100.0, "el zarpazo cubre distancia")
		_check(claw.heavy, "el zarpazo es pesado")

	var sentence := _find_attack(definition, &"sentencia_estrella_alba")
	_check(sentence is LineAttackDefinition, "Sentencia de la Estrella del Alba es lineal")
	if sentence is LineAttackDefinition:
		_check((sentence as LineAttackDefinition).range_max >= 180.0, "la sentencia tiene alcance largo")

	await _test_boss(definition)
	EnemyDatabase.clear()
	_finish()


func _test_boss(definition: EnemyDefinition) -> void:
	RewardService.reset()
	GameState.abilities["tactical_headphones"] = false
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"krampus", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a Krampus")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 2, "BossEnemy construye dos fases")
	_check(boss.phase_index == 0, "empieza en la primera fase")
	_check(is_equal_approx(boss.max_hp, 320.0), "aplica el HP de la definición")

	var started := {"count": 0}
	boss.phase_transition_started.connect(func(_i: int, _p: BossPhase) -> void: started["count"] += 1)
	boss.hit(200.0, -1, true)
	_check(started["count"] == 1, "cruzar el 50% inicia la transición")
	_check(boss.invulnerable, "la transición es invulnerable")
	boss._think(3.0)
	_check(boss.phase_index == 1, "Krampus pasa a la segunda fase")
	_check(not boss.invulnerable, "al terminar vuelve a ser vulnerable")
	_check(is_equal_approx(boss.current_phase.damage_multiplier, 1.25), "la fase 2 escala el daño")

	var attack := boss.current_phase.attacks[0] if not boss.current_phase.attacks.is_empty() else null
	if attack != null and boss.try_start_attack(attack):
		var runner := boss.attack_runner()
		_check(runner != null and is_equal_approx(runner.damage_multiplier, 1.25), "el runner usa el multiplicador de fase")
		if runner != null:
			runner.cancel()

	boss.hit(9999.0, -1, true)
	_check(GameState.abilities.tactical_headphones, "al morir desbloquea los Audífonos Tácticos")

	root.queue_free()
	player.queue_free()
	RewardService.reset()
	await get_tree().process_frame


func _find_attack(definition: EnemyDefinition, id: StringName) -> AttackDefinition:
	for phase in definition.phases:
		for attack in phase.attacks:
			if attack != null and attack.id == id:
				return attack
	return null


func _finish() -> void:
	if errors.is_empty():
		print("KRAMPUS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
