extends Node
## Prueba de humo de `Hitbox`/`Hurtbox` y capas de combate (F1-03).

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_basic_hit()
	await _test_hit_once()
	await _test_max_targets()
	await _test_hurtbox()
	await _test_team_mask()

	if errors.is_empty():
		print("COMBAT_HITBOX_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_basic_hit() -> void:
	var enemy := _spawn_enemy(Vector2(100, 100))
	var hitbox := _spawn_hitbox(CollisionLayers.Team.PLAYER, Vector2(100, 100), 5.0)
	hitbox.activate(0.2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(enemy.hp == 15.0, "un Hitbox del jugador resta daño al enemigo")
	hitbox.deactivate()
	enemy.queue_free()
	hitbox.queue_free()
	await get_tree().physics_frame


func _test_hit_once() -> void:
	var enemy := _spawn_enemy(Vector2(200, 100))
	var hitbox := _spawn_hitbox(CollisionLayers.Team.PLAYER, Vector2(200, 100), 2.0)
	var hits := {"count": 0}
	hitbox.target_hit.connect(func(_target: Node, _damage: float) -> void: hits["count"] += 1)
	hitbox.activate(0.4)
	for _i in 6:
		await get_tree().physics_frame
	_check(enemy.hp == 18.0, "hit_once_per_target evita daño repetido por frame")
	_check(hits["count"] == 1, "target_hit se emite una sola vez por objetivo")
	hitbox.deactivate()
	enemy.queue_free()
	hitbox.queue_free()
	await get_tree().physics_frame


func _test_max_targets() -> void:
	var a := _spawn_enemy(Vector2(290, 100))
	var b := _spawn_enemy(Vector2(310, 100))
	var hitbox := _spawn_hitbox(CollisionLayers.Team.PLAYER, Vector2(300, 100), 3.0, 40.0)
	hitbox.max_targets = 1
	hitbox.activate(0.2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var damaged := 0
	if a.hp < a.max_hp:
		damaged += 1
	if b.hp < b.max_hp:
		damaged += 1
	_check(damaged == 1, "max_targets limita el número de objetivos golpeados")
	hitbox.deactivate()
	a.queue_free()
	b.queue_free()
	hitbox.queue_free()
	await get_tree().physics_frame


func _test_hurtbox() -> void:
	var enemy := _spawn_enemy(Vector2(400, 100))
	var hurtbox := Hurtbox.new()
	hurtbox.team = CollisionLayers.Team.ENEMY
	hurtbox.position = Vector2(0, -30)
	_add_circle(hurtbox, 20.0)
	enemy.add_child(hurtbox)

	var hitbox := _spawn_hitbox(CollisionLayers.Team.PLAYER, Vector2(400, 70), 4.0, 16.0)
	hitbox.activate(0.2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(enemy.hp == 16.0, "un Hurtbox redirige el golpe una sola vez al cuerpo dueño")
	hitbox.deactivate()
	enemy.queue_free()
	hitbox.queue_free()
	await get_tree().physics_frame


func _test_team_mask() -> void:
	var enemy := _spawn_enemy(Vector2(500, 100))
	var hitbox := _spawn_hitbox(CollisionLayers.Team.ENEMY, Vector2(500, 100), 9.0)
	hitbox.activate(0.2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(enemy.hp == enemy.max_hp, "un Hitbox enemigo no daña a otros enemigos")
	hitbox.deactivate()
	enemy.queue_free()
	hitbox.queue_free()
	await get_tree().physics_frame


func _spawn_enemy(at: Vector2) -> MeleeEnemy:
	var definition := EnemyDefinition.new()
	definition.id = &"dummy"
	definition.display_name = "Objetivo de prueba"
	definition.max_hp = 20.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = PackedScene.new()
	definition.attacks = []
	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	enemy.position = at
	add_child(enemy)
	return enemy


func _spawn_hitbox(team: CollisionLayers.Team, at: Vector2, damage: float, radius := 14.0) -> Hitbox:
	var hitbox := Hitbox.new()
	hitbox.team = team
	hitbox.damage = damage
	hitbox.position = at
	hitbox.set_meta("test_radius", radius)
	_add_circle(hitbox, radius)
	add_child(hitbox)
	return hitbox


func _add_circle(area: Area2D, radius: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collider := CollisionShape2D.new()
	collider.shape = shape
	area.add_child(collider)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
