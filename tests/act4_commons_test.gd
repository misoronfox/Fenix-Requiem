extends Node
## Prueba de contenido de los 4 comunes del Acto IV (F3-03).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	var act4 := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 4 and entry.role == EnemyDefinition.Role.COMMON:
			act4 += 1
	_check(act4 == 4, "hay cuatro comunes en el Acto IV")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	_test_zangano(catalog)
	_test_escupe(catalog)
	_test_asesino(catalog)
	_test_portador(catalog)
	await _test_spawns()
	EnemyDatabase.clear()
	_finish()


func _test_zangano(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"zangano_plaga")
	_check(definition != null, "existe el Zángano de la Plaga")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/flying_enemy.tscn"), "el Zángano usa FlyingEnemy")
	_check(definition.hover_height > 0.0, "el Zángano vuela")
	var attack := definition.attacks[0] as DashAttackDefinition
	_check(attack != null and attack.diagonal, "Aguijón Purulento es un dash diagonal")
	if attack != null:
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.POISON, "el aguijón envenena")


func _test_escupe(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"escupe_esporas")
	_check(definition != null, "existe el Escupe-Esporas")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el Escupe-Esporas usa RangedEnemy")
	var attack := definition.attacks[0] as ProjectileAttackDefinition
	_check(attack != null, "Descarga Fúngica es un proyectil")
	if attack != null:
		_check(attack.projectile != null and attack.projectile.status_effect != null, "las esporas aplican estado")
		if attack.projectile.status_effect != null:
			_check(attack.projectile.status_effect.kind == StatusEffectDefinition.Kind.SLOW, "las esporas ralentizan")


func _test_asesino(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"asesino_niebla")
	_check(definition != null, "existe el Asesino de la Niebla")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/melee_enemy.tscn"), "el Asesino usa MeleeEnemy")
	var attack := definition.attacks[0] as MeleeArcAttackDefinition
	_check(attack != null, "Estocada Tóxica es un arco")
	if attack != null:
		_check(attack.windup_beats <= 0.5, "la estocada es rápida")
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.POISON, "la estocada envenena")


func _test_portador(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"portador_inmundicia")
	_check(definition != null, "existe el Portador de Inmundicia")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "el Portador usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "el Portador es heavy")
	var attack := definition.attacks[0] as MeleeArcAttackDefinition
	_check(attack != null, "el Balanceo es un arco")
	if attack != null:
		_check(attack.heavy, "el balanceo es pesado")
		_check(attack.telegraph.arc_degrees >= 150.0, "el balanceo cubre un arco amplio")
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.POISON, "el gas envenena")


func _test_spawns() -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [&"zangano_plaga", &"escupe_esporas", &"asesino_niebla", &"portador_inmundicia"]
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2.ZERO)
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
	var portador := EnemyFactory.spawn(&"portador_inmundicia", root, Vector2(100, 0))
	_check(portador != null and portador.is_in_group("heavy_enemies"), "el Portador entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("ACT4_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
