extends Node
## Prueba de contenido del minijefe Eco del Fénix Caído (F4-05).

var errors: PackedStringArray = []
var _lore_messages: Array[String] = []


func _ready() -> void:
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	EnemyDatabase.load_catalog(catalog)

	var definition := catalog.find(&"eco_fenix_caido")
	_check(definition != null, "existe Eco del Fénix Caído")
	if definition == null:
		_finish()
		return
	_check(definition.act == 6, "pertenece al Acto VI")
	_check(definition.role == EnemyDefinition.Role.MINIBOSS, "es minijefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/miniboss_enemy.tscn"), "usa MinibossEnemy")
	_check(definition.attacks.size() == 2, "tiene dos ataques")
	_check(definition.reward != null and definition.reward.kind == RewardDefinition.Kind.LORE, "entrega recompensa narrativa LORE")

	var blade := _find_attack(definition, &"tajo_hoja_abisal") as MeleeArcAttackDefinition
	_check(blade != null, "existe Tajo de la Hoja Abisal Ardiente")
	if blade != null:
		_check(blade.heavy, "el tajo es pesado")
		_check(is_equal_approx(blade.arc_degrees, 110.0), "el tajo cubre 110 grados")

	var dash := _find_attack(definition, &"embate_ceniza") as DashAttackDefinition
	_check(dash != null, "existe Embate de Ceniza y Ascuas")
	if dash != null:
		_check(is_equal_approx(dash.dash_distance, 220.0), "el embate recorre 220 px")
		_check(dash.status_effect != null and dash.status_effect.kind == StatusEffectDefinition.Kind.BURN, "el embate aplica BURN")

	await _test_spawn_and_lore()
	EnemyDatabase.clear()
	_finish()


func _test_spawn_and_lore() -> void:
	RewardService.reset()
	_lore_messages.clear()
	GameState.message.connect(_on_game_message)
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"eco_fenix_caido", root, Vector2(100, 0))
	_check(boss is MinibossEnemy, "EnemyFactory crea un MinibossEnemy")
	if boss is MinibossEnemy:
		var miniboss := boss as MinibossEnemy
		_check(miniboss.is_in_group("minibosses"), "entra al grupo minibosses")
		_check(is_equal_approx(miniboss.max_hp, 700.0), "aplica el HP de la definición")

	if boss != null:
		boss.hit(9999.0, -1, true)
		_check(_lore_messages.size() == 1, "al morir emite el cierre narrativo una sola vez")

	GameState.message.disconnect(_on_game_message)
	root.queue_free()
	player.queue_free()
	RewardService.reset()
	await get_tree().process_frame


func _on_game_message(text: String) -> void:
	_lore_messages.append(text)


func _find_attack(definition: EnemyDefinition, id: StringName) -> AttackDefinition:
	for attack in definition.attacks:
		if attack != null and attack.id == id:
			return attack
	return null


func _finish() -> void:
	if errors.is_empty():
		print("ECO_FENIX_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
