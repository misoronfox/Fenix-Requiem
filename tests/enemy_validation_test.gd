extends Node
## Prueba de humo de `EnemyValidator` (F1-12).

var errors: PackedStringArray = []


func _ready() -> void:
	_test_valid_definitions()
	_test_duplicate_and_empty_ids()
	_test_behavior_scene()
	_test_phase_order()
	_test_rewards()

	if errors.is_empty():
		print("ENEMY_VALIDATION_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_valid_definitions() -> void:
	var common := _definition(&"valid_common")
	var boss := _definition(&"valid_boss")
	boss.role = EnemyDefinition.Role.BOSS
	boss.attacks = []
	boss.phases = [_phase("Fase 1", 1.0), _phase("Fase 2", 0.5)]
	_check(EnemyValidator.validate_definitions([common]).is_empty(), "una definición común válida no reporta errores")
	_check(EnemyValidator.validate_definitions([boss]).is_empty(), "un jefe con fases ordenadas no reporta errores")


func _test_duplicate_and_empty_ids() -> void:
	var first := _definition(&"duplicate")
	var second := _definition(&"duplicate")
	var duplicate_errors := EnemyValidator.validate_definitions([first, second])
	_check(_contains(duplicate_errors, "id duplicado"), "el validador detecta IDs duplicados")

	var empty := _definition(&"")
	var empty_errors := EnemyValidator.validate_definitions([empty])
	_check(_contains(empty_errors, "sin id"), "el validador detecta IDs vacíos")


func _test_behavior_scene() -> void:
	var definition := _definition(&"bad_scene")
	var scene := PackedScene.new()
	var root := Node2D.new()
	root.name = "BadEnemy"
	scene.pack(root)
	root.free()
	definition.behavior_scene = scene
	var scene_errors := EnemyValidator.validate_definition(definition)
	_check(_contains(scene_errors, "behavior_scene"), "el validador comprueba que behavior_scene extienda EnemyBase")


func _test_phase_order() -> void:
	var definition := _definition(&"unordered_boss")
	definition.role = EnemyDefinition.Role.BOSS
	definition.attacks = []
	definition.phases = [_phase("Baja", 0.4), _phase("Alta", 0.8)]
	var phase_errors := EnemyValidator.validate_definition(definition)
	_check(_contains(phase_errors, "fases desordenadas"), "el validador exige fases de mayor a menor")


func _test_rewards() -> void:
	var unknown := RewardDefinition.new()
	unknown.kind = RewardDefinition.Kind.ABILITY
	unknown.payload = &"no_existe"
	_check(_contains(EnemyValidator.validate_reward(unknown), "payload desconocido"), "rechaza payloads de habilidad desconocidos")

	var empty := RewardDefinition.new()
	empty.kind = RewardDefinition.Kind.LORE
	_check(_contains(EnemyValidator.validate_reward(empty), "LORE sin mensaje"), "rechaza lore sin mensaje")

	var valid := RewardDefinition.new()
	valid.kind = RewardDefinition.Kind.ABILITY
	valid.payload = &"detonation"
	_check(EnemyValidator.validate_reward(valid).is_empty(), "acepta un payload canónico")


func _definition(id: StringName) -> EnemyDefinition:
	var definition := EnemyDefinition.new()
	definition.id = id
	definition.display_name = String(id)
	definition.max_hp = 30.0
	definition.behavior_scene = preload("res://scenes/enemies/melee_enemy.tscn")
	definition.attacks = [_attack()]
	var reward := RewardDefinition.new()
	reward.kind = RewardDefinition.Kind.ECHOES
	reward.amount = 5
	reward.one_shot = false
	definition.reward = reward
	return definition


func _attack() -> MeleeArcAttackDefinition:
	var attack := MeleeArcAttackDefinition.new()
	attack.id = &"validator_attack"
	attack.display_name = "Ataque"
	attack.runner_scene = PackedScene.new()
	attack.telegraph = TelegraphDefinition.new()
	attack.hitbox = HitboxDefinition.new()
	return attack


func _phase(label: String, threshold: float) -> BossPhase:
	var phase := BossPhase.new()
	phase.display_name = label
	phase.hp_threshold = threshold
	phase.attacks = [_attack()]
	return phase


func _contains(list: PackedStringArray, fragment: String) -> bool:
	for item in list:
		if item.contains(fragment):
			return true
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
