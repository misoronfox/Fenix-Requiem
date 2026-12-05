extends Node
## Prueba de contenido del minijefe Profeta Sumergido (F4-01).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"profeta_sumergido")
	_check(definition != null, "existe el Profeta Sumergido")
	if definition == null:
		_finish()
		return
	_check(definition.act == 2, "pertenece al Acto II")
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")

	var wave := _find_attack(definition, &"marea_concha") as ProjectileAttackDefinition
	_check(wave != null, "existe Marea de la Concha Abisal")
	if wave != null:
		_check(wave.projectile != null, "la marea define proyectil")
		if wave.projectile != null:
			_check(wave.projectile.status_effect != null and wave.projectile.status_effect.kind == StatusEffectDefinition.Kind.SLOW, "la marea aplica SLOW")
			_check(is_equal_approx(wave.projectile.status_effect.magnitude, 0.3), "el SLOW es de 30 %")
		_check(wave.telegraph != null and wave.telegraph.shape == TelegraphDefinition.Shape.LINE, "la marea se telegrafía en línea")

	var slam := _find_attack(definition, &"azote_tentaculos") as SlamAttackDefinition
	_check(slam != null, "existe Azote de Tentáculos")
	if slam != null:
		_check(slam.heavy, "el azote es pesado")
		_check(is_equal_approx(slam.radius, 65.0), "el azote tiene radio 65")
		_check(slam.telegraph != null and slam.telegraph.shape == TelegraphDefinition.Shape.CIRCLE, "el azote se telegrafía en círculo")
		if wave != null and wave.telegraph != null and slam.telegraph != null:
			_check(wave.telegraph.color != slam.telegraph.color, "los dos ataques se distinguen por color")

	await _test_spawn_and_reward()
	EnemyDatabase.clear()
	_finish()


func _test_spawn_and_reward() -> void:
	RewardService.reset()
	var echoes_before := GameState.echoes
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"profeta_sumergido", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(miniboss.phase_count() == 1, "sintetiza una sola fase")
		_check(not miniboss._can_transition(), "un minijefe no cambia de fase")
		_check(is_equal_approx(miniboss.max_hp, 350.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(GameState.echoes == echoes_before + 50, "al morir otorga echoes una sola vez")

	root.queue_free()
	player.queue_free()
	RewardService.reset()
	await get_tree().process_frame


func _find_attack(definition: EnemyDefinition, id: StringName) -> AttackDefinition:
	for attack in definition.attacks:
		if attack != null and attack.id == id:
			return attack
	return null


func _finish() -> void:
	if errors.is_empty():
		print("PROFETA_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
