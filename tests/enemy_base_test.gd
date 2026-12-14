extends Node
## Prueba de humo de `EnemyBase` y los arquetipos (F1-02).
##
## Comprueba HP, señales, knockback, aturdimiento, muerte, recompensas de
## echoes, grupos de Coda y selección de ataques por rango. No prueba ataques
## reales: eso llega con F1-05.

var errors: PackedStringArray = []


func _ready() -> void:
	var definition := _build_definition()

	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	add_child(enemy)

	_check(enemy.hp == 10.0, "hp inicial debe venir de la definición")
	_check(enemy.max_hp == 10.0, "max_hp debe venir de la definición")
	_check(enemy.is_in_group("enemies"), "todo enemigo entra en 'enemies'")
	_check(enemy.is_in_group("bosses"), "un rol BOSS entra en 'bosses'")
	_check(enemy.facing == -1.0, "facing inicial por defecto")

	var counts := {"damaged": 0, "health": 0, "died": 0}
	enemy.damaged.connect(func(_amount: float, _remaining: float) -> void: counts["damaged"] += 1)
	enemy.health_changed.connect(func(_current: float, _maximum: float) -> void: counts["health"] += 1)

	enemy.hit(4.0, 1, false)
	_check(enemy.hp == 6.0, "un golpe ligero de 4 deja 6 de vida")
	_check(enemy.flash > 0.0, "el golpe activa el flash")
	_check(enemy.knock > 0.0, "el golpe aplica knockback en la dirección recibida")
	_check(counts["damaged"] == 1, "damaged se emite una vez")
	_check(counts["health"] == 1, "health_changed se emite una vez")
	_check(not enemy.is_dead(), "con vida restante no muere")

	enemy.died.connect(func(_who: EnemyBase) -> void: counts["died"] += 1)
	var echoes_before: int = GameState.echoes
	enemy.hit(6.0, -1, true)
	_check(enemy.is_dead(), "llegar a 0 marca al enemigo como muerto")
	_check(enemy.hp == 0.0, "la vida no baja de 0")
	_check(counts["died"] == 1, "died se emite exactamente una vez")
	_check(GameState.echoes == echoes_before + 3, "la muerte entrega los echoes de la definición")

	# Superarmadura: un pesado resiste golpes ligeros pero no pesados.
	var tank := HeavyEnemy.new()
	tank.definition = _build_definition(1.0)
	add_child(tank)
	tank.hit(1.0, 1, false)
	_check(tank.state != EnemyBase.State.STAGGER, "stagger_resistance 1.0 ignora golpes ligeros")
	tank.hit(1.0, 1, true)
	_check(tank.state == EnemyBase.State.STAGGER, "un golpe pesado sí aturde al pesado")

	# Selección por rango y peso.
	var distance_target := MeleeEnemy.new()
	distance_target.definition = _build_definition(0.0, true)
	add_child(distance_target)
	var near := distance_target.attacks_in_range(20.0)
	var far := distance_target.attacks_in_range(150.0)
	_check(near.size() == 1 and near[0].id == &"near", "a corta distancia solo el ataque corto")
	_check(far.size() == 1 and far[0].id == &"far", "a larga distancia solo el ataque largo")
	_check(distance_target.pick_attack(150.0) == far[0], "pick_attack respeta el rango")

	# La mirada sigue a la jugadora incluso fuera del ciclo normal de decisión.
	var player_target := Node2D.new()
	player_target.add_to_group("player")
	player_target.global_position = Vector2(80, 0)
	add_child(player_target)
	distance_target.global_position = Vector2.ZERO
	distance_target.state = EnemyBase.State.ATTACK
	distance_target._face_player()
	_check(distance_target.facing == 1.0, "el enemigo debe mirar a la derecha si Fénix cruza detrás")
	player_target.global_position.x = -80.0
	distance_target._face_player()
	_check(distance_target.facing == -1.0, "el enemigo debe girar de inmediato hacia Fénix")

	# Los cinco arquetipos instancian sin errores.
	var archetypes: Array[EnemyBase] = [
		MeleeEnemy.new(),
		HeavyEnemy.new(),
		RangedEnemy.new(),
		FlyingEnemy.new(),
		ChargerEnemy.new(),
	]
	for archetype in archetypes:
		archetype.definition = _build_definition()
		add_child(archetype)
		_check(archetype.is_inside_tree(), "%s instancia en el árbol" % archetype.get_class())
		archetype.queue_free()

	if errors.is_empty():
		print("ENEMY_BASE_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _build_definition(stagger_resistance := 0.0, with_attacks := false) -> EnemyDefinition:
	var definition := EnemyDefinition.new()
	definition.id = &"test_enemy"
	definition.display_name = "Enemigo de prueba"
	definition.role = EnemyDefinition.Role.BOSS
	definition.max_hp = 10.0
	definition.echo_reward = 3
	definition.stagger_resistance = stagger_resistance
	definition.behavior_scene = PackedScene.new()
	definition.attacks = []
	if with_attacks:
		definition.attacks = [_build_attack(&"near", 0.0, 40.0), _build_attack(&"far", 100.0, 200.0)]
	return definition


func _build_attack(id: StringName, min_range: float, max_range: float) -> AttackDefinition:
	var attack := MeleeArcAttackDefinition.new()
	attack.id = id
	attack.display_name = String(id)
	attack.runner_scene = PackedScene.new()
	attack.range_min = min_range
	attack.range_max = max_range
	attack.telegraph = TelegraphDefinition.new()
	attack.hitbox = HitboxDefinition.new()
	return attack


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
