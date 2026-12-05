extends Node
## Prueba de contenido de Tifón (F5-02): dos fases, aliento, combo y recompensa.

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"tifon")
	_check(definition != null, "existe Tifón")
	if definition == null:
		_finish()
		return

	_check(definition.act == 3, "pertenece al Acto III")
	_check(definition.role == EnemyDefinition.Role.BOSS, "Tifón es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 2, "tiene dos fases")
	_check(definition.reward != null and definition.reward.payload == &"resonant_dagger", "entrega Daga Resonante")
	EnemyDatabase.load_catalog(catalog)

	var breath := _find_attack(definition, &"aliento_brecha") as LineAttackDefinition
	_check(breath != null, "existe Aliento de la Brecha Volcánica")
	if breath != null:
		_check(breath.status_effect != null and breath.status_effect.kind == StatusEffectDefinition.Kind.BURN, "el aliento aplica BURN")
		_check(breath.range_max >= 260.0, "el aliento tiene alcance largo")

	var combo := _find_attack(definition, &"cataclismo_titan") as ComboAttackDefinition
	_check(combo != null, "existe Cataclismo del Titán")
	if combo != null:
		_check(combo.steps.size() == 2, "el combo tiene zarpa y cola")

	await _test_boss()
	EnemyDatabase.clear()
	_finish()


func _test_boss() -> void:
	RewardService.reset()
	GameState.abilities["resonant_dagger"] = false
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"tifon", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a Tifón")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 2, "construye dos fases")
	_check(is_equal_approx(boss.max_hp, 900.0), "aplica el HP de la definición")

	boss.hit(500.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 1, "Tifón pasa a la segunda fase al 50 %")

	boss.hit(9999.0, -1, true)
	_check(GameState.abilities.resonant_dagger, "al morir desbloquea Daga Resonante")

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
		print("TIFON_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
