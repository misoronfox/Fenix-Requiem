extends Node
## Prueba de contenido de los 4 comunes del Acto I (F2-01).

var errors: PackedStringArray = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo del Acto I se carga")
	if catalog == null:
		_finish()
		return

	_check(catalog.enemies.size() >= 4, "el catálogo contiene al menos los cuatro comunes")
	var commons := 0
	for entry in catalog.enemies:
		if entry != null and entry.act == 1 and entry.role == EnemyDefinition.Role.COMMON:
			commons += 1
	_check(commons == 4, "hay exactamente cuatro comunes en el Acto I")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)
	_check(EnemyDatabase.has(&"diablillo_cenizas") and EnemyDatabase.has(&"verdugo_torre"), "EnemyDatabase indexa los comunes")

	_test_diablillo(catalog)
	_test_espectro(catalog)
	_test_flagelante(catalog)
	_test_verdugo(catalog)
	await _test_spawns(catalog)
	EnemyDatabase.clear()
	_finish()


func _test_diablillo(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"diablillo_cenizas")
	_check(definition != null, "existe el Diablillo de Cenizas")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/charger_enemy.tscn"), "el diablillo usa ChargerEnemy")
	_check(definition.attacks.size() == 1, "el diablillo tiene un ataque")
	if definition.attacks.size() == 1:
		var attack := definition.attacks[0] as DashAttackDefinition
		_check(attack != null and attack.id == &"varetazo_abedul", "el ataque es Varetazo de Abedul")
		_check(attack.telegraph.shape == TelegraphDefinition.Shape.ARC, "el varetazo se telegrafía en arco")
		_check(attack.dash_distance <= 50.0, "el varetazo es una embestida corta")


func _test_espectro(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"espectro_opulencia")
	_check(definition != null, "existe el Espectro de la Opulencia")
	if definition == null:
		return
	_check(definition.max_hp > 26.0, "el espectro aguanta más que el diablillo")
	_check(definition.attacks.size() == 1, "el espectro tiene un ataque")
	if definition.attacks.size() == 1:
		var attack := definition.attacks[0] as MeleeArcAttackDefinition
		_check(attack != null and attack.id == &"segada_cadenas", "el ataque es Segada de Cadenas")
		_check(attack.range_max > 26.0, "la segada tiene más alcance que el varetazo")
		_check(attack.knockback > 100.0, "la segada empuja al objetivo")


func _test_flagelante(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"flagelante_escarcha")
	_check(definition != null, "existe el Flagelante de Escarcha")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/ranged_enemy.tscn"), "el flagelante usa RangedEnemy")
	_check(definition.preferred_range.x >= 48.0, "el flagelante mantiene la media distancia")
	if not definition.attacks.is_empty():
		var attack := definition.attacks[0] as LineAttackDefinition
		_check(attack != null and attack.id == &"latigazo_glacial", "el ataque es Latigazo Glacial")
		_check(attack.telegraph.shape == TelegraphDefinition.Shape.LINE, "el latigazo se telegrafía en línea")
		_check(attack.status_effect != null and attack.status_effect.kind == StatusEffectDefinition.Kind.SLOW, "el latigazo aplica SLOW")
		_check(attack.range_min <= definition.preferred_range.y and attack.range_max >= definition.preferred_range.x, "el ataque cubre la banda preferida")


func _test_verdugo(catalog: EnemyCatalog) -> void:
	var definition := catalog.find(&"verdugo_torre")
	_check(definition != null, "existe el Verdugo de la Torre")
	if definition == null:
		return
	_check(definition.behavior_scene == preload("res://scenes/enemies/heavy_enemy.tscn"), "el verdugo usa HeavyEnemy")
	_check(definition.has_tag(&"heavy"), "el verdugo está marcado como heavy")
	_check(definition.max_hp >= 78.0, "el verdugo es el común más resistente")
	_check(definition.stagger_resistance >= 0.5, "el verdugo tiene superarmadura ligera")
	if not definition.attacks.is_empty():
		var attack := definition.attacks[0] as MeleeArcAttackDefinition
		_check(attack != null and attack.id == &"tajo_ejecucion", "el ataque es Tajo de Ejecución")
		_check(attack.heavy, "el tajo cuenta como golpe pesado")


func _test_spawns(catalog: EnemyCatalog) -> void:
	var root := Node2D.new()
	add_child(root)
	var ids: Array[StringName] = [
		&"diablillo_cenizas",
		&"espectro_opulencia",
		&"flagelante_escarcha",
		&"verdugo_torre",
	]
	var index := 0
	for id in ids:
		var enemy := EnemyFactory.spawn(id, root, Vector2(index * 64, 0))
		_check(enemy != null, "EnemyFactory crea %s" % id)
		if enemy != null:
			_check(_archetype_ok(enemy, id), "%s usa el arquetipo esperado" % id)
			_check(enemy.is_in_group("enemies"), "%s entra al grupo enemies" % id)
		index += 1
	var verdugo := EnemyFactory.spawn(&"verdugo_torre", root, Vector2(300, 0))
	_check(verdugo != null and verdugo.is_in_group("heavy_enemies"), "el verdugo entra al grupo heavy_enemies")
	root.queue_free()
	await get_tree().process_frame


func _archetype_ok(enemy: EnemyBase, id: StringName) -> bool:
	match id:
		&"diablillo_cenizas":
			return enemy is ChargerEnemy
		&"espectro_opulencia":
			return enemy is MeleeEnemy and not enemy is HeavyEnemy
		&"flagelante_escarcha":
			return enemy is RangedEnemy
		&"verdugo_torre":
			return enemy is HeavyEnemy
	return false


func _finish() -> void:
	if errors.is_empty():
		print("ACT1_COMMONS_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
