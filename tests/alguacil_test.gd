extends Node
## Prueba de contenido del minijefe El Alguacil Pestilente (F4-03).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"alguacil_pestilente")
	_check(definition != null, "existe El Alguacil Pestilente")
	if definition == null:
		_finish()
		return
	_check(definition.act == 4, "pertenece al Acto IV")
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")

	var halberd := _find_attack(definition, &"segada_alabarda") as MeleeArcAttackDefinition
	_check(halberd != null, "existe Segada de la Alabarda Corroída")
	if halberd != null:
		_check(halberd.heavy, "la segada es pesada")
		_check(is_equal_approx(halberd.arc_degrees, 120.0), "la segada cubre 120 grados")
		_check(halberd.telegraph != null and halberd.telegraph.shape == TelegraphDefinition.Shape.ARC, "la segada se telegrafía en arco")

	var thrust := _find_attack(definition, &"estocada_miasma") as LineAttackDefinition
	_check(thrust != null, "existe Estocada de Miasma")
	if thrust != null:
		_check(thrust.status_effect != null and thrust.status_effect.kind == StatusEffectDefinition.Kind.POISON, "la estocada aplica POISON")
		_check(thrust.telegraph != null and thrust.telegraph.shape == TelegraphDefinition.Shape.LINE, "la estocada se telegrafía en línea")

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

	var boss := EnemyFactory.spawn(&"alguacil_pestilente", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(is_equal_approx(miniboss.max_hp, 500.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(GameState.echoes == echoes_before + 80, "al morir otorga echoes una sola vez")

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
		print("ALGUACIL_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
