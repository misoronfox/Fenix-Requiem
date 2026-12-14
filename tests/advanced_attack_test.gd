extends Node
## Prueba de humo de `DashAttack`, `ComboAttack`, `TeleportAttack` y
## `AttackFactory` (F1-07).

var errors: PackedStringArray = []


func _ready() -> void:
	_test_factory()
	await _test_dash()
	await _test_dash_tracks_during_windup()
	await _test_dash_wall()
	await _test_combo()
	await _test_teleport()

	if errors.is_empty():
		print("ADVANCED_ATTACK_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_factory() -> void:
	_check(AttackFactory.create(DashAttackDefinition.new()) is DashAttack, "AttackFactory resuelve DashAttack")
	_check(AttackFactory.create(ComboAttackDefinition.new()) is ComboAttack, "AttackFactory resuelve ComboAttack")
	_check(AttackFactory.create(TeleportAttackDefinition.new()) is TeleportAttack, "AttackFactory resuelve TeleportAttack")
	_check(AttackFactory.create(null) == null, "AttackFactory tolera definiciones nulas")


func _test_dash() -> void:
	var dash := _dash_definition(120.0, true)
	var enemy := _spawn_enemy(Vector2(0, 0))
	enemy.definition.attacks = [dash]
	enemy.facing = 1.0

	_check(enemy.try_start_attack(dash), "el dash arranca con EnemyBase")
	var runner := enemy.attack_runner()
	_check(runner is DashAttack, "el runner por defecto del dash es DashAttack")
	if not runner is DashAttack:
		_cleanup(enemy)
		return

	var dash_runner := runner as DashAttack
	dash_runner.advance(0.01)
	_check(dash_runner.phase == AttackBase.Phase.ACTIVE, "windup 0 entra directo en ACTIVE")
	var duration := dash_runner.active_seconds()
	dash_runner.advance(duration * 0.5)
	_check(
		absf(enemy.global_position.x - 60.0) < 6.0,
		"el dash recorre la mitad de la distancia en la mitad del tiempo (x=%.1f)" % enemy.global_position.x
	)
	dash_runner.advance(duration * 0.5 + 0.01)
	_check(
		absf(enemy.global_position.x - 120.0) < 6.0,
		"el dash completa dash_distance (x=%.1f)" % enemy.global_position.x
	)
	_check(not dash_runner.is_blocked(), "sin paredes el dash no se bloquea")
	dash_runner.advance(10.0)
	_cleanup(enemy)
	await get_tree().process_frame


func _test_dash_wall() -> void:
	var dash := _dash_definition(120.0, true)
	var wall := _spawn_wall(Vector2(60, 0), Vector2(10, 80))
	var enemy := _spawn_enemy(Vector2(0, 0))
	enemy.definition.attacks = [dash]
	enemy.facing = 1.0

	_check(enemy.try_start_attack(dash), "el dash con pared arranca")
	var runner := enemy.attack_runner() as DashAttack
	if runner == null:
		_check(false, "el dash con pared tiene runner")
		_cleanup(enemy, wall)
		return
	runner.advance(0.01)
	runner.advance(runner.active_seconds() + 0.01)
	_check(runner.is_blocked(), "stop_on_wall detiene el dash")
	_check(enemy.global_position.x < 60.0, "el cuerpo no atraviesa la pared (x=%.1f)" % enemy.global_position.x)

	_cleanup(enemy, wall)
	await get_tree().process_frame


func _test_dash_tracks_during_windup() -> void:
	var dash := _dash_definition(120.0, true)
	dash.windup_beats = 1.0
	var enemy := _spawn_enemy(Vector2.ZERO)
	var target := _spawn_probe(Vector2(60, 0))
	target.add_to_group("player")
	enemy.definition.attacks = [dash]
	_check(enemy.try_start_attack(dash), "el dash con seguimiento arranca")
	var runner := enemy.attack_runner() as DashAttack
	target.global_position.x = -60.0
	runner.advance(runner.windup_seconds() + 0.01)
	_check(runner.facing < 0.0, "el enemigo sigue mirando al objetivo durante el aviso")
	_check(runner.dash_direction().x < 0.0, "el dash sale hacia la última posición seguida")
	target.global_position.x = 60.0
	runner.advance(0.01)
	_check(runner.dash_direction().x < 0.0, "el dash no gira después de lanzarse")
	_cleanup(enemy, target)
	await get_tree().process_frame


func _test_combo() -> void:
	var first := _melee_definition(&"combo_first", 5.0)
	var second := _melee_definition(&"combo_second", 6.0)
	var combo := ComboAttackDefinition.new()
	combo.id = &"test_combo"
	combo.display_name = "Combo"
	combo.telegraph = TelegraphDefinition.new()
	combo.windup_beats = 0.0
	combo.active_beats = 0.0
	combo.recover_beats = 0.0
	combo.cooldown_beats = 2.0
	combo.steps = [
		_step(first, 0.0, 1),
		_step(second, 0.0, 1),
	]

	var enemy := _spawn_enemy(Vector2(0, 0))
	enemy.definition.attacks = [combo]
	enemy.facing = 1.0
	var probe := _spawn_probe(Vector2(40, 0))

	_check(enemy.try_start_attack(combo), "el combo arranca con EnemyBase")
	var runner := enemy.attack_runner()
	_check(runner is ComboAttack, "el runner por defecto del combo es ComboAttack")
	if not runner is ComboAttack:
		_cleanup(enemy, probe)
		return

	for _i in 400:
		runner.advance(1.0 / 60.0)
		await get_tree().physics_frame
		if enemy.current_attack == null:
			break

	_check(probe.hits == 2, "el combo ejecuta los dos pasos (hits=%d)" % probe.hits)
	_check(enemy.state == EnemyBase.State.CHASE, "al terminar el combo el enemigo vuelve a CHASE")

	_cleanup(enemy, probe)
	await get_tree().process_frame


func _test_teleport() -> void:
	var teleport := TeleportAttackDefinition.new()
	teleport.id = &"test_teleport"
	teleport.display_name = "Teletransporte"
	teleport.telegraph = TelegraphDefinition.new()
	teleport.hitbox = _hitbox()
	teleport.damage = 8.0
	teleport.windup_beats = 0.5
	teleport.active_beats = 0.5
	teleport.recover_beats = 0.0
	teleport.cooldown_beats = 2.0
	teleport.teleport_behind_target = true
	teleport.teleport_distance = 32.0
	teleport.max_offset = 300.0

	var enemy := _spawn_enemy(Vector2(0, 0))
	enemy.definition.attacks = [teleport]
	enemy.facing = 1.0
	var probe := _spawn_probe(Vector2(60, 0))
	probe.add_to_group("player")

	_check(enemy.try_start_attack(teleport), "el teletransporte arranca")
	var runner := enemy.attack_runner()
	_check(runner is TeleportAttack, "el runner por defecto es TeleportAttack")
	if not runner is TeleportAttack:
		_cleanup(enemy, probe)
		return

	var teleport_runner := runner as TeleportAttack
	_check(
		absf(teleport_runner.destination().x - 92.0) < 1.0,
		"el destino queda detrás del objetivo (x=%.1f)" % teleport_runner.destination().x
	)
	runner.advance(teleport.windup_beats * Conductor.sec_per_beat + 0.01)
	_check(
		absf(enemy.global_position.x - 92.0) < 1.0,
		"el enemigo reaparece en el destino (x=%.1f)" % enemy.global_position.x
	)
	_check(is_equal_approx(enemy.facing, -1.0), "tras el salto mira al objetivo")

	probe.remove_from_group("player")
	_cleanup(enemy, probe)
	await get_tree().process_frame


func _dash_definition(distance: float, stop_on_wall: bool) -> DashAttackDefinition:
	var dash := DashAttackDefinition.new()
	dash.id = &"test_dash"
	dash.display_name = "Embestida"
	dash.telegraph = TelegraphDefinition.new()
	dash.hitbox = _hitbox()
	dash.damage = 7.0
	dash.windup_beats = 0.0
	dash.active_beats = 0.5
	dash.recover_beats = 0.0
	dash.cooldown_beats = 2.0
	dash.dash_distance = distance
	dash.dash_duration_beats = 0.5
	dash.stop_on_wall = stop_on_wall
	return dash


func _melee_definition(id: StringName, damage: float) -> MeleeArcAttackDefinition:
	var melee := MeleeArcAttackDefinition.new()
	melee.id = id
	melee.display_name = String(id)
	melee.telegraph = TelegraphDefinition.new()
	melee.hitbox = _hitbox()
	melee.damage = damage
	melee.windup_beats = 0.0
	melee.active_beats = 0.5
	melee.recover_beats = 0.0
	melee.cooldown_beats = 0.0
	return melee


func _hitbox() -> HitboxDefinition:
	var hitbox := HitboxDefinition.new()
	hitbox.size = Vector2(40, 20)
	hitbox.offset = Vector2(20, 0)
	return hitbox


func _step(attack: AttackDefinition, delay: float, repeat: int) -> AttackStep:
	var step := AttackStep.new()
	step.attack = attack
	step.delay_beats = delay
	step.repeat = repeat
	return step


func _spawn_enemy(at: Vector2) -> MeleeEnemy:
	var definition := EnemyDefinition.new()
	definition.id = &"test_advanced"
	definition.display_name = "Avanzado"
	definition.max_hp = 20.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = PackedScene.new()
	definition.attacks = []
	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	enemy.facing = 1.0
	enemy.position = at
	add_child(enemy)
	return enemy


func _spawn_probe(at: Vector2) -> Node2D:
	var probe := preload("res://tests/attack_probe.gd").new()
	probe.position = at
	add_child(probe)
	return probe


func _spawn_wall(at: Vector2, size: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.position = at
	wall.collision_layer = CollisionLayers.WORLD
	wall.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	wall.add_child(collider)
	add_child(wall)
	return wall


func _cleanup(a: Node, b: Node = null, c: Node = null) -> void:
	for node in [a, b, c]:
		if node != null and is_instance_valid(node):
			node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
