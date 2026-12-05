extends Node
## Prueba de contenido de los 4 comunes del Acto III (F3-02).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	var act3 := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 3 and entry.role == EnemyDefinition.Role.COMMON:
			act3 += 1
	_check(act3 == 4, "hay cuatro comunes en el Acto III")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	_test_cria(catalog)
	_test_acolito(catalog)
	_test_centinela(catalog)
	_test_coloso(catalog)
	await _test_spawns()
	EnemyDatabase.clear()
	_finish()


func _test_cria(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"cria_escoria")
	_check(definition != null, "existe la Cría de Escoria")
	if definition == null:
		return
	var combo := definition.attacks[0] as ComboAttackDefinition
	_check(combo != null, "Latigazo + Zarpa es un combo")
	if combo != null:
		_check(combo.steps.size() == 2, "el combo tiene dos pasos")
		_check(AttackFactory.create(combo) is ComboAttack, "AttackFactory resuelve el combo")


func _test_acolito(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"acolito_brecha")
	_check(definition != null, "existe el Acólito de la Brecha")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el Acólito usa RangedEnemy")
	var attack := definition.attacks[0] as ProjectileAttackDefinition
	_check(attack != null, "Orbe de la Brecha es un proyectil")
	if attack != null:
		_check(attack.projectile != null and attack.projectile.speed >= 140.0, "el orbe es rápido")
		_check(attack.projectile.status_effect != null and attack.projectile.status_effect.kind == StatusEffectDefinition.Kind.BURN, "el orbe aplica BURN")


func _test_centinela(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"centinela_cenizas")
	_check(definition != null, "existe el Centinela de Cenizas")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/flying_enemy.tscn"), "el Centinela usa FlyingEnemy")
	_check(definition.hover_height > 0.0, "el Centinela vuela")
	var attack := definition.attacks[0] as DashAttackDefinition
	_check(attack != null and attack.diagonal, "la Picada Incandescente es un dash diagonal")


func _test_coloso(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"coloso_basalto")
	_check(definition != null, "existe el Coloso de Basalto")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "el Coloso usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "el Coloso es heavy")
	var attack := definition.attacks[0] as SlamAttackDefinition
	_check(attack != null, "Mazazo Magmático es un sismo")
	if attack != null:
		_check(attack.radius >= 48.0, "el mazazo cubre un área amplia")
		_check(attack.heavy, "el mazazo es pesado")


func _test_spawns() -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [&"cria_escoria", &"acolito_brecha", &"centinela_cenizas", &"coloso_basalto"]
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2.ZERO)
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
	var coloso := EnemyFactory.spawn(&"coloso_basalto", root, Vector2(100, 0))
	_check(coloso != null and coloso.is_in_group("heavy_enemies"), "el Coloso entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("ACT3_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
