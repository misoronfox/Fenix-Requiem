extends Node
## Prueba de humo de `Projectile`, `ProjectileAttack` y `ProjectilePool` (F1-06).

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_linear_hit()
	await _test_pierce()
	await _test_wall()
	await _test_lifetime()
	await _test_projectile_attack()
	await _test_pool_reuse()

	ProjectilePool.clear()
	if errors.is_empty():
		print("PROJECTILE_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_linear_hit() -> void:
	ProjectilePool.clear()
	var probe := _spawn_probe(Vector2(80, 0))
	var projectile := _spawn_projectile(Vector2(0, 0), _definition(300.0, 3.0), CollisionLayers.Team.ENEMY, Vector2.RIGHT)

	await _wait_for(projectile)
	_check(probe.hits == 1, "el proyectil lineal golpea una vez al objetivo")
	_check(is_equal_approx(probe.last_damage, 7.0), "el daño viene de ProjectileDefinition")
	_check(_stopped(projectile), "el proyectil se apaga tras el impacto")
	_cleanup(probe)
	await get_tree().process_frame


func _test_pierce() -> void:
	ProjectilePool.clear()
	var first := _spawn_probe(Vector2(60, 0))
	var second := _spawn_probe(Vector2(140, 0))
	var pierce_def := _definition(300.0, 3.0)
	pierce_def.max_pierces = 1
	var projectile := _spawn_projectile(Vector2(0, 0), pierce_def, CollisionLayers.Team.ENEMY, Vector2.RIGHT)

	await _wait_for(projectile)
	_check(first.hits == 1, "el proyectil perforante golpea al primer objetivo")
	_check(second.hits == 1, "max_pierces permite golpear un segundo objetivo")
	_check(_stopped(projectile), "tras agotar las perforaciones el proyectil expira")

	_cleanup(first, second)
	await get_tree().process_frame


func _test_wall() -> void:
	ProjectilePool.clear()
	var wall := _spawn_wall(Vector2(60, 0), Vector2(10, 80))
	var probe := _spawn_probe(Vector2(120, 0))
	var projectile := _spawn_projectile(Vector2(0, 0), _definition(300.0, 3.0), CollisionLayers.Team.ENEMY, Vector2.RIGHT)

	await _wait_for(projectile)
	_check(_stopped(projectile), "el proyectil muere al chocar con una pared")
	_check(probe.hits == 0, "la pared impide que el proyectil llegue al objetivo")

	_cleanup(wall, probe)
	await get_tree().process_frame


func _test_lifetime() -> void:
	ProjectilePool.clear()
	var short_def := _definition(60.0, 0.05)
	var projectile := _spawn_projectile(Vector2(0, 0), short_def, CollisionLayers.Team.ENEMY, Vector2.RIGHT)

	await _wait_for(projectile, 30)
	_check(_stopped(projectile), "lifetime agota el proyectil aunque no choque")

	await get_tree().process_frame


func _test_projectile_attack() -> void:
	ProjectilePool.clear()
	var attack := ProjectileAttackDefinition.new()
	attack.id = &"test_spread"
	attack.display_name = "Dispersión"
	attack.aim = AttackDefinition.Aim.FACING
	attack.telegraph = TelegraphDefinition.new()
	attack.projectile = _definition(120.0, 2.0)
	attack.projectile_count = 3
	attack.spread_degrees = 80.0
	attack.spawn_offset = Vector2.ZERO
	attack.windup_beats = 0.0
	attack.active_beats = 0.5
	attack.recover_beats = 0.0
	attack.cooldown_beats = 2.0

	var enemy := _spawn_enemy(Vector2(0, 400))
	enemy.definition.attacks = [attack]
	enemy.facing = 1.0

	var fired := {"projectiles": []}
	_check(enemy.try_start_attack(attack), "el ataque de proyectiles arranca")
	var runner := enemy.attack_runner()
	_check(runner is ProjectileAttack, "el runner por defecto es ProjectileAttack")
	if runner is ProjectileAttack:
		(runner as ProjectileAttack).projectiles_fired.connect(
			func(projectiles: Array) -> void: fired["projectiles"] = projectiles
		)
		runner.advance(0.01)

	await get_tree().physics_frame
	var launched: Array = fired["projectiles"]
	_check(launched.size() == 3, "projectile_count dispara tres proyectiles")
	if launched.size() == 3:
		var angles := []
		for projectile in launched:
			angles.append(snappedf((projectile as Projectile).direction.angle(), 0.01))
		_check(angles[0] < angles[1] and angles[1] < angles[2], "la dispersión EVEN ordena los ángulos")
		_check(
			(launched[0] as Projectile).collision_mask & CollisionLayers.PLAYER != 0,
			"un proyectil enemigo enmascara la capa del jugador"
		)
		_check(
			(launched[0] as Projectile).collision_mask & CollisionLayers.ENEMY == 0,
			"un proyectil enemigo no enmascara a otros enemigos"
		)

	_cleanup(enemy)
	await get_tree().process_frame


func _test_pool_reuse() -> void:
	ProjectilePool.clear()
	var first := ProjectilePool.acquire(null, self)
	_check(first != null, "el pool crea un proyectil cuando está vacío")
	if first == null:
		return
	ProjectilePool.release(first)
	_check(ProjectilePool.stored_count() == 1, "release guarda el proyectil en el pool")
	var second := ProjectilePool.acquire(null, self)
	_check(second == first, "acquire reutiliza la misma instancia")
	ProjectilePool.release(second)
	ProjectilePool.clear()
	_check(ProjectilePool.stored_count() == 0, "clear vacía el pool")


func _definition(speed: float, lifetime: float) -> ProjectileDefinition:
	var def := ProjectileDefinition.new()
	def.id = &"test_projectile"
	def.speed = speed
	def.lifetime = lifetime
	def.damage = 7.0
	def.radius = 6.0
	def.color = Color("#ff8844")
	def.despawn_on_wall = true
	return def


func _spawn_projectile(at: Vector2, def: ProjectileDefinition, team: CollisionLayers.Team, dir: Vector2) -> Projectile:
	var projectile := Projectile.new()
	projectile.pool_key = "test_projectiles"
	projectile.position = at
	projectile.configure(def, team, dir, null)
	add_child(projectile)
	return projectile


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


func _spawn_enemy(at: Vector2) -> MeleeEnemy:
	var definition := EnemyDefinition.new()
	definition.id = &"test_shooter"
	definition.display_name = "Tirador"
	definition.max_hp = 20.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = PackedScene.new()
	definition.attacks = []
	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	enemy.position = at
	add_child(enemy)
	return enemy


func _stopped(projectile: Projectile) -> bool:
	return not is_instance_valid(projectile) or not projectile.active


func _wait_for(projectile: Projectile, max_frames := 120) -> void:
	var ref := [projectile]
	await _wait_until(
		func() -> bool:
			return not is_instance_valid(ref[0]) or not (ref[0] as Projectile).active,
		max_frames
	)


func _wait_until(condition: Callable, max_frames := 120) -> void:
	for _i in max_frames:
		if condition.call():
			return
		await get_tree().physics_frame


func _cleanup(a: Node, b: Node = null, c: Node = null) -> void:
	for node in [a, b, c]:
		if node != null and is_instance_valid(node):
			node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
