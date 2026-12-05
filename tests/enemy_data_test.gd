extends Node
## Prueba de humo del modelo de datos de enemigos (F1-01).
##
## No sustituye al validador del catálogo (F1-12): comprueba que cada recurso se
## puede instanciar, configurar y validar sin errores, y que las reglas básicas
## de IDs, proyectiles y combos funcionan.

var errors: PackedStringArray = []


func _ready() -> void:
	var fixture := _build_fixture()
	_check(fixture.melee.validate().is_empty(), "melee válido no debería tener errores")
	_check(fixture.shot.validate().is_empty(), "proyectil válido no debería tener errores")
	_check(fixture.combo.validate().is_empty(), "combo válido no debería tener errores")
	_check(fixture.dash.validate().is_empty(), "dash válido no debería tener errores")
	_check(fixture.line.validate().is_empty(), "línea válida no debería tener errores")
	_check(fixture.slam.validate().is_empty(), "slam válido no debería tener errores")
	_check(fixture.teleport.validate().is_empty(), "teleport válido no debería tener errores")
	_check(fixture.phase.validate(0).is_empty(), "fase válida no debería tener errores")
	_check(fixture.enemy.validate().is_empty(), "enemigo válido no debería tener errores")
	_check(fixture.catalog.validate().is_empty(), "catálogo válido no debería tener errores")

	var found: EnemyDefinition = fixture.catalog.find(&"test_boss")
	_check(found == fixture.enemy, "find() debe resolver el ID")
	_check(fixture.catalog.ids().has("test_boss"), "ids() debe incluir el ID")

	var broken := MeleeArcAttackDefinition.new()
	_check(not broken.validate().is_empty(), "ataque vacío debería fallar la validación")

	var no_projectile := ProjectileAttackDefinition.new()
	no_projectile.id = &"test_no_projectile"
	no_projectile.display_name = "Sin proyectil"
	no_projectile.runner_scene = PackedScene.new()
	no_projectile.telegraph = TelegraphDefinition.new()
	_check(not no_projectile.validate().is_empty(), "disparo sin proyectil debería fallar")

	var recursive := ComboAttackDefinition.new()
	recursive.id = &"test_recursive"
	recursive.display_name = "Combo recursivo"
	recursive.runner_scene = PackedScene.new()
	recursive.telegraph = TelegraphDefinition.new()
	var recursive_step := AttackStep.new()
	recursive_step.attack = recursive
	recursive.steps = [recursive_step]
	_check(not recursive.validate().is_empty(), "combo recursivo debería fallar")

	var duplicate := EnemyCatalog.new()
	duplicate.enemies = [fixture.enemy, fixture.enemy]
	_check(not duplicate.validate().is_empty(), "IDs duplicados deberían fallar")

	if errors.is_empty():
		print("ENEMY_DATA_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _build_fixture() -> Dictionary:
	var telegraph := TelegraphDefinition.new()
	telegraph.shape = TelegraphDefinition.Shape.ARC
	telegraph.size = Vector2(44, 24)

	var hitbox := HitboxDefinition.new()
	hitbox.shape_kind = HitboxDefinition.ShapeKind.RECT
	hitbox.size = Vector2(40, 20)
	hitbox.offset = Vector2(18, 0)

	var melee := MeleeArcAttackDefinition.new()
	melee.id = &"test_melee"
	melee.display_name = "Prueba cuerpo a cuerpo"
	melee.runner_scene = PackedScene.new()
	melee.telegraph = telegraph
	melee.hitbox = hitbox
	melee.damage = 8.0

	var dash := DashAttackDefinition.new()
	dash.id = &"test_dash"
	dash.display_name = "Prueba embestida"
	dash.runner_scene = PackedScene.new()
	dash.telegraph = telegraph
	dash.hitbox = hitbox
	dash.damage = 10.0
	dash.dash_distance = 120.0
	dash.dash_duration_beats = 0.5

	var line := LineAttackDefinition.new()
	line.id = &"test_line"
	line.display_name = "Prueba línea"
	line.runner_scene = PackedScene.new()
	line.telegraph = telegraph
	line.hitbox = HitboxDefinition.new()
	line.hitbox.size = Vector2(120, 16)
	line.damage = 6.0

	var slam := SlamAttackDefinition.new()
	slam.id = &"test_slam"
	slam.display_name = "Prueba sismo"
	slam.runner_scene = PackedScene.new()
	slam.telegraph = TelegraphDefinition.new()
	slam.telegraph.shape = TelegraphDefinition.Shape.CIRCLE
	slam.hitbox = HitboxDefinition.new()
	slam.hitbox.shape_kind = HitboxDefinition.ShapeKind.CIRCLE
	slam.hitbox.radius = 44.0
	slam.damage = 12.0
	slam.radius = 44.0

	var teleport := TeleportAttackDefinition.new()
	teleport.id = &"test_teleport"
	teleport.display_name = "Prueba teletransporte"
	teleport.runner_scene = PackedScene.new()
	teleport.telegraph = telegraph
	teleport.hitbox = hitbox
	teleport.damage = 7.0

	var projectile := ProjectileDefinition.new()
	projectile.id = &"test_orb"
	projectile.speed = 100.0
	projectile.lifetime = 4.0
	projectile.damage = 5.0

	var shot := ProjectileAttackDefinition.new()
	shot.id = &"test_shot"
	shot.display_name = "Prueba proyectil"
	shot.runner_scene = PackedScene.new()
	shot.telegraph = telegraph
	shot.projectile = projectile
	shot.projectile_count = 3
	shot.spread_degrees = 20.0

	var combo_step := AttackStep.new()
	combo_step.attack = melee
	combo_step.delay_beats = 0.25
	var combo := ComboAttackDefinition.new()
	combo.id = &"test_combo"
	combo.display_name = "Prueba combo"
	combo.runner_scene = PackedScene.new()
	combo.telegraph = telegraph
	combo.steps = [combo_step]

	var phase := BossPhase.new()
	phase.display_name = "Fase de prueba"
	phase.hp_threshold = 0.5
	phase.attacks = [melee, shot]

	var reward := RewardDefinition.new()
	reward.id = &"test_reward"
	reward.kind = RewardDefinition.Kind.ABILITY
	reward.payload = &"tactical_headphones"
	reward.message = "Recompensa de prueba"

	var enemy := EnemyDefinition.new()
	enemy.id = &"test_boss"
	enemy.display_name = "Jefe de prueba"
	enemy.role = EnemyDefinition.Role.BOSS
	enemy.behavior_scene = PackedScene.new()
	enemy.max_hp = 100.0
	enemy.attacks = [melee]
	enemy.phases = [phase]
	enemy.reward = reward

	var catalog := EnemyCatalog.new()
	catalog.enemies = [enemy]

	return {
		"telegraph": telegraph,
		"hitbox": hitbox,
		"melee": melee,
		"dash": dash,
		"line": line,
		"slam": slam,
		"teleport": teleport,
		"projectile": projectile,
		"shot": shot,
		"combo": combo,
		"phase": phase,
		"enemy": enemy,
		"catalog": catalog,
	}


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
