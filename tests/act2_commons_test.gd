extends Node
## Prueba de contenido de los 4 comunes del Acto II (F3-01).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	var act2 := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 2 and entry.role == EnemyDefinition.Role.COMMON:
			act2 += 1
	_check(act2 == 4, "hay cuatro comunes en el Acto II")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	_test_mini_cthulhu(catalog)
	_test_acechador(catalog)
	_test_oraculo(catalog)
	_test_leviatan(catalog)
	await _test_spawns()
	EnemyDatabase.clear()
	_finish()


func _test_mini_cthulhu(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"mini_cthulhu")
	_check(definition != null, "existe el Mini Cthulhu")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el Mini Cthulhu usa RangedEnemy")
	var attack := _attack(definition) as ProjectileAttackDefinition
	_check(attack != null, "Burbuja Abisal es un ataque de proyectil")
	if attack != null:
		_check(attack.projectile != null and attack.projectile.motion == ProjectileDefinition.Motion.SINE, "la burbuja tiene vaivén senoidal")
		_check(attack.projectile.status_effect == null, "la burbuja básica no aplica estado")


func _test_acechador(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"acechador_fosas")
	_check(definition != null, "existe el Acechador de las Fosas")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/charger_enemy.tscn"), "el Acechador usa ChargerEnemy")
	var attack := _attack(definition) as DashAttackDefinition
	_check(attack != null, "Zarpazo de las Profundidades es un dash")
	if attack != null:
		_check(attack.dash_distance >= 80.0, "el zarpazo cubre distancia")
		_check(attack.knockback >= 150.0, "el zarpazo empuja")


func _test_oraculo(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"oraculo_abismo")
	_check(definition != null, "existe el Oráculo del Abismo")
	if definition == null:
		return
	var attack := _attack(definition) as ProjectileAttackDefinition
	_check(attack != null, "Pulso Coralino es un proyectil")
	if attack != null:
		_check(attack.projectile != null and attack.projectile.status_effect != null, "el pulso aplica estado")
		if attack.projectile.status_effect != null:
			_check(attack.projectile.status_effect.kind == StatusEffectDefinition.Kind.DISORIENT, "el pulso desorienta")


func _test_leviatan(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"leviatan_fango")
	_check(definition != null, "existe el Leviatán de Fango")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "el Leviatán usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "el Leviatán es heavy")
	var attack := _attack(definition) as SlamAttackDefinition
	_check(attack != null, "Fauces del Pantano es un sismo")
	if attack != null:
		_check(attack.radius >= 40.0, "el mordisco cubre un área amplia")
		_check(attack.heavy, "el mordisco es pesado")
		_check(attack.knockback >= 200.0, "el mordisco empuja con fuerza")


func _test_spawns() -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [&"mini_cthulhu", &"acechador_fosas", &"oraculo_abismo", &"leviatan_fango"]
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2.ZERO)
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
	var leviatan := EnemyFactory.spawn(&"leviatan_fango", root, Vector2(100, 0))
	_check(leviatan != null and leviatan.is_in_group("heavy_enemies"), "el Leviatán entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _attack(definition: EnemyDefinition) -> AttackDefinition:
	return definition.attacks[0] if not definition.attacks.is_empty() else null


func _finish() -> void:
	if errors.is_empty():
		print("ACT2_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
