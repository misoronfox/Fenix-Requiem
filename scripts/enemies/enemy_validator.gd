class_name EnemyValidator
extends RefCounted
## Validación de catálogos y definiciones de enemigos (F1-12).
##
## Complementa `EnemyDefinition.validate()` con comprobaciones que necesitan
## cargar la escena de comportamiento, ordenar fases o conocer los IDs canónicos
## de recompensa. Se usa desde `tests/validate_enemies.gd` y desde las pruebas.

const ABILITY_IDS := [
	&"double_jump",
	&"detonation",
	&"tactical_headphones",
	&"propulsor_boots",
	&"reinforced_suit",
	&"resonant_dagger",
	&"fireproof_bracers",
	&"phoenix_overload",
]


static func validate_definitions(definitions: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	var seen_ids := {}
	for definition in definitions:
		if definition == null:
			errors.append("EnemyValidator: definición nula en el catálogo")
			continue
		if not definition is EnemyDefinition:
			errors.append("EnemyValidator: entrada que no es EnemyDefinition")
			continue
		var typed := definition as EnemyDefinition
		if typed.id == &"":
			errors.append("EnemyValidator: definición sin id")
		elif seen_ids.has(typed.id):
			errors.append("EnemyValidator: id duplicado '%s'" % typed.id)
		seen_ids[typed.id] = true
		errors.append_array(validate_definition(typed))
	return errors


static func validate_definition(definition: EnemyDefinition) -> PackedStringArray:
	var errors := PackedStringArray()
	if definition == null:
		errors.append("EnemyValidator: definición nula")
		return errors

	errors.append_array(definition.validate())
	errors.append_array(_validate_behavior_scene(definition))
	errors.append_array(_validate_phase_order(definition))
	errors.append_array(validate_reward(definition.reward))
	return errors


static func validate_reward(reward: RewardDefinition) -> PackedStringArray:
	var errors := PackedStringArray()
	if reward == null:
		return errors
	match reward.kind:
		RewardDefinition.Kind.ECHOES:
			if reward.amount < 0:
				errors.append("RewardService: recompensa ECHOES negativa")
		RewardDefinition.Kind.ABILITY, RewardDefinition.Kind.UPGRADE:
			if reward.payload == &"":
				errors.append("RewardService: recompensa de habilidad sin payload")
			elif not ABILITY_IDS.has(reward.payload):
				errors.append("RewardService: payload desconocido '%s'" % reward.payload)
		RewardDefinition.Kind.LORE:
			if reward.message.is_empty():
				errors.append("RewardService: recompensa LORE sin mensaje")
	return errors


static func _validate_behavior_scene(definition: EnemyDefinition) -> PackedStringArray:
	var errors := PackedStringArray()
	if definition.behavior_scene == null:
		return errors  # EnemyDefinition.validate() ya lo reporta.
	var node := definition.behavior_scene.instantiate()
	if node == null:
		errors.append("%s: behavior_scene no se pudo instanciar" % definition.id)
		return errors
	if not node is EnemyBase:
		errors.append("%s: behavior_scene no extiende EnemyBase" % definition.id)
	node.free()
	return errors


static func _validate_phase_order(definition: EnemyDefinition) -> PackedStringArray:
	var errors := PackedStringArray()
	var previous := 1.01
	for index in definition.phases.size():
		var phase := definition.phases[index]
		if phase == null:
			continue
		if phase.hp_threshold > previous + 0.0001:
			errors.append("%s: fases desordenadas en el índice %d (%.2f > %.2f)" % [
				definition.id, index, phase.hp_threshold, previous
			])
		previous = phase.hp_threshold
	return errors
