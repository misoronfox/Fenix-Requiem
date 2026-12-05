extends Node
## Prueba de contenido de los 4 comunes del Acto V (F3-04).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	var act5 := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 5 and entry.role == EnemyDefinition.Role.COMMON:
			act5 += 1
	_check(act5 == 4, "hay cuatro comunes en el Acto V")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	_test_sabueso(catalog)
	_test_torturador(catalog)
	_test_espectro(catalog)
	_test_golem(catalog)
	await _test_spawns()
	EnemyDatabase.clear()
	_finish()


func _test_sabueso(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"sabueso_magma")
	_check(definition != null, "existe el Sabueso de Magma")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/charger_enemy.tscn"), "el Sabueso usa ChargerEnemy")
	var attack := definition.attacks[0] as DashAttackDefinition
	_check(attack != null, "Embestida de Brasas es un dash")
	if attack != null:
		_check(attack.dash_distance >= 100.0, "la embestida cubre distancia")
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.BURN, "la embestida quema")


func _test_torturador(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"torturador_abrazador")
	_check(definition != null, "existe el Torturador Abrazador")
	if definition == null:
		return
	var combo := definition.attacks[0] as ComboAttackDefinition
	_check(combo != null, "Latigazo + Maza es un combo")
	if combo != null:
		_check(combo.steps.size() == 2, "el combo tiene dos pasos")
		var second := combo.steps[1].attack
		_check(second != null and second.heavy, "el remate del combo es pesado")


func _test_espectro(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"espectro_ceniza")
	_check(definition != null, "existe el Espectro de Ceniza")
	if definition == null:
		return
	_check(definition.visual != null and definition.visual.silhouette == &"spectral", "el Espectro usa silueta espectral")
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el Espectro usa RangedEnemy")
	var attack := definition.attacks[0] as LineAttackDefinition
	_check(attack != null, "Lamento de Brasas es una línea")
	if attack != null:
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.BURN, "el lamento quema")


func _test_golem(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"golem_basalto")
	_check(definition != null, "existe el Golem de Basalto")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "el Golem usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "el Golem es heavy")
	var attack := definition.attacks[0] as SlamAttackDefinition
	_check(attack != null, "Puño Sísmico es un sismo")
	if attack != null:
		_check(attack.radius >= 50.0, "el puño cubre un área amplia")
		_check(attack.heavy, "el puño es pesado")
		_check(attack.knockback >= 250.0, "el puño empuja con fuerza")


func _test_spawns() -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [&"sabueso_magma", &"torturador_abrazador", &"espectro_ceniza", &"golem_basalto"]
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2.ZERO)
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
	var golem := EnemyFactory.spawn(&"golem_basalto", root, Vector2(100, 0))
	_check(golem != null and golem.is_in_group("heavy_enemies"), "el Golem entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("ACT5_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
