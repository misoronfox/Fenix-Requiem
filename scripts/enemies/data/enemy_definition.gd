class_name EnemyDefinition
extends Resource
## Ficha de datos de un enemigo.
##
## Un `.tres` por enemigo. `behavior_scene` elige el arquetipo
## (MeleeEnemy, HeavyEnemy, RangedEnemy, FlyingEnemy, ChargerEnemy, BossEnemy);
## `attacks` y `phases` describen el moveset. No se crea un script por enemigo
## salvo que cambie la forma de moverse o decidir.

enum Role { COMMON, MINIBOSS, BOSS }

@export var id: StringName
@export var display_name: String = ""
@export_range(1, 6) var act: int = 1
@export var role: Role = Role.COMMON
@export var behavior_scene: PackedScene

@export_group("Estadísticas")
@export var max_hp: float = 30.0
@export var move_speed: float = 45.0
@export var chase_speed: float = 60.0
@export var gravity_scale: float = 1.0
@export var body_size: Vector2 = Vector2(12, 20)
@export var preferred_range: Vector2 = Vector2(0, 40)
@export var hover_height: float = 0.0
@export var stagger_resistance: float = 0.0
@export var knockback_resistance: float = 0.0
@export var echo_reward: int = 8

@export_group("Combate")
@export var attacks: Array[AttackDefinition] = []
@export var phases: Array[BossPhase] = []
@export var status_immunities: PackedStringArray = []

@export_group("Presentación")
@export var visual: EnemyVisualProfile
@export var reward: RewardDefinition
@export var tags: PackedStringArray = []


func has_tag(tag: StringName) -> bool:
	return tags.has(String(tag))


func is_boss() -> bool:
	return role == Role.BOSS


func is_miniboss() -> bool:
	return role == Role.MINIBOSS


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("EnemyDefinition: id vacío")
	if display_name.is_empty():
		errors.append("%s: display_name vacío" % id)
	if behavior_scene == null:
		errors.append("%s: behavior_scene nulo" % id)
	if max_hp <= 0.0:
		errors.append("%s: max_hp debe ser > 0" % id)
	if move_speed < 0.0 or chase_speed < 0.0:
		errors.append("%s: velocidades negativas" % id)
	if echo_reward < 0:
		errors.append("%s: echo_reward negativo" % id)
	if preferred_range.x > preferred_range.y:
		errors.append("%s: preferred_range invertido" % id)
	if attacks.is_empty() and phases.is_empty():
		errors.append("%s: sin ataques ni fases" % id)
	if role == Role.BOSS and phases.is_empty():
		errors.append("%s: jefe sin fases" % id)
	if role != Role.BOSS and not phases.is_empty():
		errors.append("%s: solo los jefes usan fases" % id)
	for attack in attacks:
		if attack == null:
			errors.append("%s: ataque nulo" % id)
		else:
			errors.append_array(attack.validate())
	for phase_index in phases.size():
		var phase := phases[phase_index]
		if phase == null:
			errors.append("%s: fase %d nula" % [id, phase_index])
		else:
			errors.append_array(phase.validate(phase_index))
	if reward:
		if reward.kind == RewardDefinition.Kind.ABILITY and reward.payload == &"":
			errors.append("%s: recompensa ABILITY sin payload" % id)
		if reward.kind == RewardDefinition.Kind.ECHOES and reward.amount < 0:
			errors.append("%s: recompensa de echoes negativa" % id)
	return errors
