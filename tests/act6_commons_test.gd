extends Node
## Prueba de contenido de los 4 comunes del Acto VI (F3-05).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	var act6 := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 6 and entry.role == EnemyDefinition.Role.COMMON:
			act6 += 1
	_check(act6 == 4, "hay cuatro comunes en el Acto VI")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	_test_sombra(catalog)
	_test_tropa(catalog)
	_test_tejedor(catalog)
	_test_mole(catalog)
	await _test_spawns()
	EnemyDatabase.clear()
	_finish()


func _test_sombra(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"sombra_pesadilla")
	_check(definition != null, "existe la Sombra de Pesadilla")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/charger_enemy.tscn"), "la Sombra usa ChargerEnemy")
	_check(definition.visual != null and definition.visual.silhouette == &"spectral", "la Sombra usa silueta espectral")
	var attack := definition.attacks[0] as DashAttackDefinition
	_check(attack != null and attack.id == &"zarpazo_umbrio", "el ataque es Zarpazo Umbrío")
	if attack != null:
		_check(attack.dash_distance <= 80.0, "el zarpazo es una embestida corta")


func _test_tropa(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"espectro_tropa")
	_check(definition != null, "existe el Espectro de la Tropa")
	if definition == null:
		return
	_check(definition.max_hp > 70.0, "el Espectro de la Tropa es resistente")
	var attack := definition.attacks[0] as MeleeArcAttackDefinition
	_check(attack != null and attack.id == &"tajo_espada_sombria", "el ataque es Tajo de Espada Sombría")
	if attack != null:
		_check(attack.knockback >= 150.0, "el tajo empuja")


func _test_tejedor(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"tejedor_ilusiones")
	_check(definition != null, "existe el Tejedor de Ilusiones")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el Tejedor usa RangedEnemy")
	var attack := definition.attacks[0] as ProjectileAttackDefinition
	_check(attack != null, "Esfera de Pesadilla es un proyectil")
	if attack != null:
		_check(attack.projectile != null and attack.projectile.speed >= 120.0, "la esfera es rápida")
		_check(attack.projectile.status_effect != null and attack.projectile.status_effect.kind == StatusEffectDefinition.Kind.DISORIENT, "la esfera desorienta")


func _test_mole(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"mole_ceniza_ruina")
	_check(definition != null, "existe la Mole de Ceniza y Ruina")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "la Mole usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "la Mole es heavy")
	var attack := definition.attacks[0] as SlamAttackDefinition
	_check(attack != null, "el Golpe Ruinoso es un sismo")
	if attack != null:
		_check(attack.radius >= 54.0, "el golpe cubre un área amplia")
		_check(attack.heavy, "el golpe es pesado")
		_check(attack.knockback >= 280.0, "el golpe empuja con fuerza")


func _test_spawns() -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [&"sombra_pesadilla", &"espectro_tropa", &"tejedor_ilusiones", &"mole_ceniza_ruina"]
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2.ZERO)
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
	var mole := EnemyFactory.spawn(&"mole_ceniza_ruina", root, Vector2(100, 0))
	_check(mole != null and mole.is_in_group("heavy_enemies"), "la Mole entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("ACT6_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
