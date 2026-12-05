extends Node
## Prueba de contenido de Pazuzu (F5-03): dos fases, vendaval, juicio y recompensa.

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"pazuzu")
	_check(definition != null, "existe Pazuzu")
	if definition == null:
		_finish()
		return

	_check(definition.act == 4, "pertenece al Acto IV")
	_check(definition.role == EnemyDefinition.Role.BOSS, "Pazuzu es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 2, "tiene dos fases")
	_check(definition.reward != null and definition.reward.payload == &"fireproof_bracers", "entrega Brazaletes Ignífugos")
	EnemyDatabase.load_catalog(catalog)

	var gale := _find_attack(definition, &"vendaval_fiebre") as ProjectileAttackDefinition
	_check(gale != null, "existe Vendaval de Fiebre y Pestilencia")
	if gale != null:
		_check(gale.projectile != null and gale.projectile.status_effect != null and gale.projectile.status_effect.kind == StatusEffectDefinition.Kind.POISON, "el vendaval aplica POISON")

	var slam := _find_attack(definition, &"juicio_soberano") as SlamAttackDefinition
	_check(slam != null, "existe Juicio del Soberano Alado")
	if slam != null:
		_check(slam.heavy, "el juicio es pesado")
		_check(is_equal_approx(slam.radius, 80.0), "el juicio tiene radio 80")

	await _test_boss()
	EnemyDatabase.clear()
	_finish()


func _test_boss() -> void:
	RewardService.reset()
	GameState.abilities["fireproof_bracers"] = false
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"pazuzu", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a Pazuzu")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 2, "construye dos fases")
	_check(is_equal_approx(boss.max_hp, 850.0), "aplica el HP de la definición")

	boss.hit(450.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 1, "Pazuzu pasa a la segunda fase al 50 %")

	boss.hit(9999.0, -1, true)
	_check(GameState.abilities.fireproof_bracers, "al morir desbloquea Brazaletes Ignífugos")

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
		print("PAZUZU_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
