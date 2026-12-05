extends Node
## Prueba de contenido del minijefe Capataz de las Cadenas (F2-02).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(catalog.enemies.size() == 5, "el catálogo contiene los 4 comunes y el Capataz")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"capataz_cadenas")
	_check(definition != null, "existe el Capataz de las Cadenas")
	if definition == null:
		_finish()
		return
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "el Capataz es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")
	_check(definition.reward != null and definition.reward.payload == &"detonation", "entrega Detonación Fénix")

	var lash := _find_attack(definition, &"azote_eslabones") as LineAttackDefinition
	_check(lash != null, "existe Azote de Eslabones")
	if lash != null:
		_check(lash.telegraph.shape == TelegraphDefinition.Shape.LINE, "el azote se telegrafía en línea")
		_check(lash.pull_force > 0.0, "el azote define fuerza de arrastre")
		_check(lash.status_effect != null and lash.status_effect.kind == StatusEffectDefinition.Kind.PULL, "el azote aplica PULL")

	var slam := _find_attack(definition, &"golpe_grillete") as MeleeArcAttackDefinition
	_check(slam != null, "existe Golpe de Grillete")
	if slam != null:
		_check(slam.heavy, "el golpe de grillete es pesado")
		_check(slam.damage > 14.0, "el golpe de grillete pega más que el azote")
		_check(slam.telegraph.arc_degrees >= 120.0, "el golpe cubre un arco amplio")

	await _test_spawn_and_reward(definition)
	EnemyDatabase.clear()
	_finish()


func _test_spawn_and_reward(definition: EnemyDefinition) -> void:
	RewardService.reset()
	GameState.abilities["detonation"] = false
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"capataz_cadenas", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(miniboss.phase_count() == 1, "sintetiza una sola fase")
		_check(not miniboss._can_transition(), "un minijefe no cambia de fase")
		_check(is_equal_approx(miniboss.max_hp, 160.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(GameState.abilities.detonation, "al morir desbloquea Detonación Fénix")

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
		print("CAPATAZ_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
