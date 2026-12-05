extends Node
## Prueba de contenido del minijefe El Carcelero de los Condenados (F4-04).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"carcelero_condenados")
	_check(definition != null, "existe El Carcelero de los Condenados")
	if definition == null:
		_finish()
		return
	_check(definition.act == 5, "pertenece al Acto V")
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")

	var reaper := _find_attack(definition, &"tajo_segadora") as MeleeArcAttackDefinition
	_check(reaper != null, "existe Tajo de la Segadora Infernal")
	if reaper != null:
		_check(reaper.heavy, "el tajo es pesado")
		_check(is_equal_approx(reaper.arc_degrees, 120.0), "el tajo cubre 120 grados")
		_check(reaper.telegraph != null and reaper.telegraph.shape == TelegraphDefinition.Shape.ARC, "el tajo se telegrafía en arco")

	var souls := _find_attack(definition, &"liberacion_almas") as ProjectileAttackDefinition
	_check(souls != null, "existe Liberación de las Almas")
	if souls != null:
		_check(souls.projectile_count >= 3, "dispara al menos 3 almas en abanico")
		_check(souls.spread_degrees > 0.0, "el abanico tiene dispersión")
		_check(souls.projectile != null and souls.projectile.status_effect != null and souls.projectile.status_effect.kind == StatusEffectDefinition.Kind.DISORIENT, "las almas aplican DISORIENT")
		_check(souls.telegraph != null and souls.telegraph.shape == TelegraphDefinition.Shape.CONE, "el abanico se telegrafía en cono")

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

	var boss := EnemyFactory.spawn(&"carcelero_condenados", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(is_equal_approx(miniboss.max_hp, 600.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(GameState.echoes == echoes_before + 100, "al morir otorga echoes una sola vez")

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
		print("CARCELERO_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
