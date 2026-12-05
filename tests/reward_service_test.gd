extends Node
## Prueba de humo de `RewardService` y su integración con `EnemyBase` (F1-11).

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_echoes()
	await _test_one_shot_ability()
	await _test_lore_and_upgrade()
	await _test_missing_player()
	await _test_enemy_integration()

	RewardService.reset()
	if errors.is_empty():
		print("REWARD_SERVICE_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_echoes() -> void:
	RewardService.reset()
	GameState.echoes = 0
	var reward := _reward(RewardDefinition.Kind.ECHOES, 25)
	reward.one_shot = false
	_check(RewardService.grant(reward), "un echo reward se entrega")
	_check(GameState.echoes == 25, "add_echoes suma el importe")
	_check(RewardService.grant(reward), "un reward no one-shot se puede repetir")
	_check(GameState.echoes == 50, "la segunda entrega vuelve a sumar")


func _test_one_shot_ability() -> void:
	RewardService.reset()
	GameState.abilities["detonation"] = false
	var player := _spawn_player()
	var reward := _reward(RewardDefinition.Kind.ABILITY, 0, &"detonation")
	reward.one_shot = true

	_check(RewardService.grant(reward, player), "la habilidad se desbloquea")
	_check(GameState.abilities.detonation, "unlock_progression_reward activa la habilidad")
	_check(not RewardService.grant(reward, player), "una recompensa one-shot no se repite")
	_check(RewardService.has_delivered(reward), "has_delivered refleja el registro")
	_check(RewardService.delivered_count() == 1, "delivered_count cuenta la recompensa")

	_cleanup(player)
	await get_tree().process_frame


func _test_lore_and_upgrade() -> void:
	RewardService.reset()
	var player := _spawn_player()
	var messages := {"text": ""}
	GameState.message.connect(func(text: String) -> void: messages["text"] = text)

	var lore := _reward(RewardDefinition.Kind.LORE, 0, &"", "El Fénix recuerda.")
	_check(RewardService.grant(lore, player), "el lore se entrega")
	_check(messages["text"] == "El Fénix recuerda.", "el lore emite GameState.message")

	GameState.abilities["reinforced_suit"] = false
	var upgrade := _reward(RewardDefinition.Kind.UPGRADE, 0, &"reinforced_suit")
	_check(RewardService.grant(upgrade, player), "una mejora se entrega")
	_check(GameState.abilities.reinforced_suit, "la mejora usa unlock_progression_reward")

	_cleanup(player)
	await get_tree().process_frame


func _test_missing_player() -> void:
	RewardService.reset()
	var reward := _reward(RewardDefinition.Kind.ABILITY, 0, &"propulsor_boots")
	reward.one_shot = false
	_check(not RewardService.grant(reward, null), "sin jugador una habilidad no se entrega")
	_check(not RewardService.has_delivered(reward), "una entrega fallida no se marca como hecha")


func _test_enemy_integration() -> void:
	RewardService.reset()
	GameState.echoes = 0
	var definition := EnemyDefinition.new()
	definition.id = &"test_reward_enemy"
	definition.display_name = "Enemigo de prueba"
	definition.max_hp = 10.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = preload("res://scenes/enemies/melee_enemy.tscn")
	definition.attacks = []
	definition.reward = _reward(RewardDefinition.Kind.ECHOES, 7)
	definition.reward.one_shot = false

	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	add_child(enemy)
	var granted := {"count": 0}
	enemy.reward_granted.connect(func(_reward_def: RewardDefinition) -> void: granted["count"] += 1)

	enemy.hit(999.0, -1, true)
	_check(GameState.echoes == 7, "al morir el enemigo entrega su recompensa")
	_check(granted["count"] == 1, "reward_granted se emite una vez")

	await get_tree().process_frame


func _reward(kind: RewardDefinition.Kind, amount: int, payload: StringName = &"", message := "") -> RewardDefinition:
	var reward := RewardDefinition.new()
	reward.kind = kind
	reward.amount = amount
	reward.payload = payload
	reward.message = message
	reward.one_shot = true
	return reward


func _spawn_player() -> Node:
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	return player


func _cleanup(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
