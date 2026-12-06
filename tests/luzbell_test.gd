extends Node
## Prueba de contenido de LuzBell (F5-04): tres fases, cuatro ataques y progreso narrativo.

var errors: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		push_error("TIMEOUT en luzbell_test")
		get_tree().quit(1)
	)
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"luzbell")
	_check(definition != null, "existe LuzBell")
	if definition == null:
		_finish()
		return

	_check(definition.act == 5, "pertenece al Acto V")
	_check(definition.role == EnemyDefinition.Role.BOSS, "LuzBell es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 3, "tiene tres fases")
	if definition.phases.size() == 3:
		_check(definition.phases[0].attacks.size() == 2, "fase 1 usa 2 ataques")
		_check(definition.phases[1].attacks.size() == 3, "fase 2 usa 3 ataques")
		_check(definition.phases[2].attacks.size() == 4, "fase 3 usa 4 ataques")
	_check(definition.reward != null and definition.reward.kind == RewardDefinition.Kind.LORE, "no dropea phoenix_overload (altar oculto)")
	EnemyDatabase.load_catalog(catalog)

	await _test_boss()
	EnemyDatabase.clear()
	_finish()


func _test_boss() -> void:
	RewardService.reset()
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"luzbell", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a LuzBell")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 3, "construye tres fases")
	_check(is_equal_approx(boss.max_hp, 1000.0), "aplica el HP de la definición")

	boss.hit(400.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 1, "LuzBell pasa a fase 2 bajo 66 %")

	boss.hit(400.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 2, "LuzBell pasa a fase 3 bajo 33 %")

	var reward := boss.definition.reward
	boss.hit(9999.0, -1, true)
	_check(RewardService.has_delivered(reward), "al morir entrega el progreso una sola vez")

	root.queue_free()
	player.queue_free()
	RewardService.reset()
	await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("LUZBELL_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
