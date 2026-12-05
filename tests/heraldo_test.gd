extends Node
## Prueba de contenido del minijefe Heraldo de la Abominación (F4-02).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"heraldo_abominacion")
	_check(definition != null, "existe el Heraldo de la Abominación")
	if definition == null:
		_finish()
		return
	_check(definition.act == 3, "pertenece al Acto III")
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")

	var cleave := _find_attack(definition, &"tajo_carnicero") as MeleeArcAttackDefinition
	_check(cleave != null, "existe Tajo de Carnicero Ardiente")
	if cleave != null:
		_check(cleave.heavy, "el tajo es pesado")
		_check(is_equal_approx(cleave.arc_degrees, 100.0), "el tajo cubre 100 grados")
		_check(cleave.telegraph != null and cleave.telegraph.shape == TelegraphDefinition.Shape.ARC, "el tajo se telegrafía en arco")

	var dash := _find_attack(definition, &"embestida_brecha") as DashAttackDefinition
	_check(dash != null, "existe Embestida de la Brecha")
	if dash != null:
		_check(is_equal_approx(dash.dash_distance, 200.0), "la embestida recorre 200 px")
		_check(dash.stop_on_wall, "la embestida se detiene contra paredes")
		_check(dash.telegraph != null and dash.telegraph.shape == TelegraphDefinition.Shape.LINE, "la embestida marca línea de carga")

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

	var boss := EnemyFactory.spawn(&"heraldo_abominacion", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(is_equal_approx(miniboss.max_hp, 450.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(GameState.echoes == echoes_before + 65, "al morir otorga echoes una sola vez")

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
		print("HERALDO_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
