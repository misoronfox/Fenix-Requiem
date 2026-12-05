extends Node
## Prueba de contenido de Cthulhu (F5-01): dos fases, ataques y recompensa.

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"cthulhu")
	_check(definition != null, "existe Cthulhu")
	if definition == null:
		_finish()
		return

	_check(definition.act == 2, "pertenece al Acto II")
	_check(definition.role == EnemyDefinition.Role.BOSS, "Cthulhu es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 2, "tiene dos fases")
	if definition.phases.size() == 2:
		_check(definition.phases[0].hp_threshold > definition.phases[1].hp_threshold, "las fases están ordenadas")
		_check(definition.phases[1].damage_multiplier > 1.0, "la segunda fase escala el daño")
	_check(definition.reward != null and definition.reward.payload == &"propulsor_boots", "entrega Botas con Propulsores")
	EnemyDatabase.load_catalog(catalog)

	var vortex := _find_attack(definition, &"singularidad_abismo") as ProjectileAttackDefinition
	_check(vortex != null, "existe Singularidad del Abismo")
	if vortex != null:
		_check(vortex.projectile != null, "la singularidad define proyectil")
		if vortex.projectile != null:
			_check(is_equal_approx(vortex.projectile.radius, 20.0), "el vórtice tiene radio 20")
			_check(vortex.projectile.status_effect != null and vortex.projectile.status_effect.kind == StatusEffectDefinition.Kind.PULL, "el vórtice aplica PULL")

	var slam := _find_attack(definition, &"aplastamiento_antiguo") as SlamAttackDefinition
	_check(slam != null, "existe Aplastamiento del Antiguo")
	if slam != null:
		_check(slam.heavy, "el aplastamiento es pesado")
		_check(is_equal_approx(slam.radius, 70.0), "el aplastamiento tiene radio 70")

	await _test_boss()
	EnemyDatabase.clear()
	_finish()


func _test_boss() -> void:
	RewardService.reset()
	GameState.abilities["propulsor_boots"] = false
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"cthulhu", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a Cthulhu")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 2, "BossEnemy construye dos fases")
	_check(is_equal_approx(boss.max_hp, 750.0), "aplica el HP de la definición")

	var started := {"count": 0}
	boss.phase_transition_started.connect(func(_i: int, _p: BossPhase) -> void: started["count"] += 1)
	boss.hit(400.0, -1, true)
	_check(started["count"] == 1, "cruzar el 50 % inicia la transición")
	_check(boss.invulnerable, "la transición es invulnerable")
	boss._think(3.0)
	_check(boss.phase_index == 1, "Cthulhu pasa a la segunda fase")
	_check(not boss.invulnerable, "al terminar vuelve a ser vulnerable")

	boss.hit(9999.0, -1, true)
	_check(GameState.abilities.propulsor_boots, "al morir desbloquea Botas con Propulsores")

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
		print("CTHULHU_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
