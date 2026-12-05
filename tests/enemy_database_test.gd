extends Node
## Prueba de humo de `EnemyDatabase`, `EnemyFactory` y la leyenda de spawns de
## `level.gd` (F1-09).

var errors: PackedStringArray = []


func _ready() -> void:
	_test_database()
	_test_catalog()
	_test_factory()
	await _test_level_legend()

	EnemyDatabase.clear()
	if errors.is_empty():
		print("ENEMY_DATABASE_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_database() -> void:
	EnemyDatabase.clear()
	var definition := _definition(&"test_melee")
	_check(EnemyDatabase.register(definition), "register acepta una definición válida")
	_check(EnemyDatabase.find(&"test_melee") == definition, "find devuelve la definición registrada")
	_check(EnemyDatabase.has(&"test_melee"), "has confirma el ID")
	_check(EnemyDatabase.count() == 1, "count refleja el índice")
	_check(EnemyDatabase.ids() == PackedStringArray(["test_melee"]), "ids devuelve los IDs ordenados")
	_check(not EnemyDatabase.register(null), "register rechaza definiciones nulas")
	_check(not EnemyDatabase.register(_definition(&"")), "register rechaza IDs vacíos")
	EnemyDatabase.clear()
	_check(EnemyDatabase.count() == 0, "clear vacía el índice")


func _test_catalog() -> void:
	EnemyDatabase.clear()
	var first := _definition(&"catalog_a")
	var second := _definition(&"catalog_b")
	var catalog := EnemyCatalog.new()
	catalog.enemies = [first, second]
	var catalog_errors := EnemyDatabase.load_catalog(catalog)
	_check(catalog_errors.is_empty(), "load_catalog no reporta errores con un catálogo válido")
	_check(EnemyDatabase.count() == 2, "load_catalog registra todas las entradas")
	_check(EnemyDatabase.find(&"catalog_b") == second, "load_catalog indexa por id")
	_check(EnemyDatabase.validate().is_empty(), "validate no encuentra errores en el índice")
	EnemyDatabase.load_catalog(null)
	_check(EnemyDatabase.count() == 0, "load_catalog(nulo) vacía el índice sin romper")


func _test_factory() -> void:
	EnemyDatabase.clear()
	var definition := _definition(&"test_melee")
	EnemyDatabase.register(definition)
	var root := Node2D.new()
	add_child(root)

	var enemy := EnemyFactory.spawn(&"test_melee", root, Vector2(32, 64))
	_check(enemy is MeleeEnemy, "EnemyFactory instancia el behavior_scene")
	if enemy != null:
		_check(enemy.definition == definition, "la definición se asigna antes de _ready")
		_check(enemy.global_position == Vector2(32, 64), "EnemyFactory coloca al enemigo")
		_check(is_equal_approx(enemy.max_hp, 33.0), "EnemyBase aplica max_hp de la definición")
		_check(enemy.is_in_group("enemies"), "el enemigo entra al grupo enemies")

	_check(EnemyFactory.spawn(&"desconocido", root, Vector2.ZERO) == null, "un ID desconocido devuelve null")

	var bad_scene := PackedScene.new()
	var bad_root := Node2D.new()
	bad_root.name = "BadEnemy"
	bad_scene.pack(bad_root)
	bad_root.free()
	var bad_definition := _definition(&"bad_behavior")
	bad_definition.behavior_scene = bad_scene
	_check(EnemyFactory.spawn_definition(bad_definition, root, Vector2.ZERO) == null, "un behavior_scene inválido devuelve null")

	root.queue_free()
	await get_tree().process_frame


func _test_level_legend() -> void:
	EnemyDatabase.clear()
	var level := preload("res://scripts/level.gd").new()
	add_child(level)
	var spawn := level.build(0)
	_check(spawn != Vector2.ZERO, "level.build devuelve el punto de inicio")
	_check(level.enemies_alive == 3, "la etapa 1 conserva sus tres enemigos provisionales")
	_check(level.get_children().any(func(child: Node) -> bool: return child is CharacterBody2D and child.get_script() == preload("res://scripts/enemy.gd")), "sin definiciones registradas se usa el ninja provisional")

	var definition := _definition(&"test_melee")
	EnemyDatabase.register(definition)
	level.enemy_legend = {"E": &"test_melee"}
	var mapped := level._spawn_enemy("E", Vector2(8, 8))
	_check(mapped is MeleeEnemy, "la leyenda del nivel resuelve E a una definición registrada")
	if mapped != null:
		_check(mapped.definition == definition, "el enemigo de leyenda usa la definición correcta")

	level.queue_free()
	await get_tree().process_frame


func _definition(id: StringName) -> EnemyDefinition:
	var definition := EnemyDefinition.new()
	definition.id = id
	definition.display_name = String(id)
	definition.max_hp = 33.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = preload("res://scenes/enemies/melee_enemy.tscn")
	definition.attacks = [_attack()]
	return definition


func _attack() -> MeleeArcAttackDefinition:
	var attack := MeleeArcAttackDefinition.new()
	attack.id = &"test_attack"
	attack.display_name = "Ataque de prueba"
	attack.runner_scene = PackedScene.new()
	attack.telegraph = TelegraphDefinition.new()
	attack.hitbox = HitboxDefinition.new()
	return attack


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
