extends Node
## Prueba de humo de `AttackBase`, `MeleeArcAttack`, `SlamAttack` y
## `LineAttack` (F1-05). Fuerza las transiciones con `advance()` para no
## depender del tiempo real.

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_melee_arc()
	await _test_slam()
	await _test_line()
	await _test_interrupt()

	if errors.is_empty():
		print("ATTACK_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_melee_arc() -> void:
	var attack := _attack(MeleeArcAttackDefinition.new(), &"test_melee")
	var enemy := _spawn_enemy(Vector2(0, 0))
	enemy.definition.attacks = [attack]
	var probe := _spawn_probe(Vector2(30, 0))

	_check(enemy.try_start_attack(attack), "el arco arranca con EnemyBase")
	_check(enemy.state == EnemyBase.State.ATTACK, "atacar cambia el estado a ATTACK")
	var runner := enemy.attack_runner()
	_check(runner is MeleeArcAttack, "el runner por defecto del arco es MeleeArcAttack")
	runner.advance(0.01)
	_check(runner.phase == AttackBase.Phase.ACTIVE, "windup 0 entra directo en ACTIVE")

	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(probe.hits == 1, "el arco golpea una vez al objetivo delante")
	_check(is_equal_approx(probe.last_damage, 10.0), "el daño viene de la definición")

	runner.advance(10.0)
	runner.advance(10.0)
	_check(enemy.state == EnemyBase.State.CHASE, "al terminar vuelve a CHASE")
	_check(enemy.pick_attack(30.0) == null, "el ataque entra en cooldown")
	enemy.tick_cooldowns(10.0)
	_check(enemy.pick_attack(30.0) == attack, "el cooldown termina y el ataque vuelve a estar disponible")

	_cleanup(enemy, probe)
	await get_tree().process_frame


func _test_slam() -> void:
	var slam := SlamAttackDefinition.new()
	slam.id = &"test_slam"
	slam.display_name = "Sismo"
	slam.radius = 30.0
	_configure(slam)
	var enemy := _spawn_enemy(Vector2(600, 200))
	enemy.definition.attacks = [slam]
	var probe := _spawn_probe(Vector2(600, 170))
	probe.position = Vector2(600, 170)

	_check(enemy.try_start_attack(slam), "el sismo arranca")
	var runner := enemy.attack_runner()
	_check(runner is SlamAttack, "el runner por defecto del sismo es SlamAttack")
	runner.advance(0.01)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(probe.hits == 1, "el sismo alcanza un objetivo por encima del centro")

	runner.advance(10.0)
	runner.advance(10.0)
	_cleanup(enemy, probe)
	await get_tree().process_frame


func _test_line() -> void:
	var line := LineAttackDefinition.new()
	line.id = &"test_line"
	line.display_name = "Línea"
	line.hitbox = HitboxDefinition.new()
	line.hitbox.size = Vector2(80, 16)
	_configure(line)
	var enemy := _spawn_enemy(Vector2(900, 300))
	enemy.facing = 1.0
	enemy.definition.attacks = [line]
	var front := _spawn_probe(Vector2(970, 300))
	var back := _spawn_probe(Vector2(830, 300))

	_check(enemy.try_start_attack(line), "la línea arranca")
	var runner := enemy.attack_runner()
	_check(runner is LineAttack, "el runner por defecto de la línea es LineAttack")
	runner.advance(0.01)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(front.hits == 1, "la línea golpea delante del atacante")
	_check(back.hits == 0, "la línea no golpea detrás del atacante")

	runner.advance(10.0)
	runner.advance(10.0)
	_cleanup(enemy, front, back)
	await get_tree().process_frame


func _test_interrupt() -> void:
	var attack := _attack(MeleeArcAttackDefinition.new(), &"test_interrupt")
	var enemy := _spawn_enemy(Vector2(1200, 300))
	enemy.definition.attacks = [attack]
	_check(enemy.try_start_attack(attack), "el ataque arranca para la prueba de interrupción")
	enemy.enter_stagger()
	_check(enemy.state == EnemyBase.State.STAGGER, "el aturdimiento interrumpe el ataque")
	_check(enemy.attack_runner() == null, "el runner se cancela al aturdir")
	_cleanup(enemy)
	await get_tree().process_frame


func _attack(base: AttackDefinition, id: StringName) -> AttackDefinition:
	base.id = id
	base.display_name = String(id)
	base.telegraph = TelegraphDefinition.new()
	base.hitbox = HitboxDefinition.new()
	base.hitbox.size = Vector2(40, 20)
	base.hitbox.offset = Vector2(20, 0)
	base.damage = 10.0
	base.windup_beats = 0.0
	base.active_beats = 0.5
	base.recover_beats = 0.0
	base.cooldown_beats = 2.0
	return base


func _configure(base: AttackDefinition) -> void:
	base.display_name = String(base.id)
	base.telegraph = TelegraphDefinition.new()
	base.damage = 10.0
	base.windup_beats = 0.0
	base.active_beats = 0.5
	base.recover_beats = 0.0
	base.cooldown_beats = 2.0
	if base.hitbox == null:
		base.hitbox = HitboxDefinition.new()


func _spawn_enemy(at: Vector2) -> MeleeEnemy:
	var definition := EnemyDefinition.new()
	definition.id = &"test_attacker"
	definition.display_name = "Atacante"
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


func _cleanup(a: Node, b: Node = null, c: Node = null) -> void:
	for node in [a, b, c]:
		if node != null and is_instance_valid(node):
			node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
