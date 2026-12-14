extends Node
## Pruebas del kit solicitado en el documento de diseno de la Agente Fenix.

var failures: Array[String] = []
var world: Node2D
var player: CharacterBody2D


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	world = Node2D.new()
	add_child(world)
	var floor_body := StaticBody2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(320, 12)
	var floor_collision := CollisionShape2D.new()
	floor_collision.shape = floor_shape
	floor_collision.position = Vector2(0, 18)
	floor_body.add_child(floor_collision)
	world.add_child(floor_body)
	player = load("res://scripts/player.gd").new()
	world.add_child(player)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	_test_rhythmic_rush()
	_test_ember_dash()
	_test_progression_api()
	_test_progression_modifiers()
	_test_reinforced_suit()
	_test_detonation()
	_test_phoenix_rising()
	_test_overload()
	_test_coda_radar()
	_test_design_data()
	_test_idle_dance()
	_test_player_audio()
	_test_dagger_draw_and_sheathe()
	_test_short_attack_audio()
	_test_original_mobility()
	_test_block()

	var exit_code := 0
	if failures.is_empty():
		print("FENIX_DESIGN_TESTS_OK: 16 grupos validados")
	else:
		for failure in failures:
			push_error("FENIX_DESIGN_TEST_FAILED: " + failure)
		exit_code = 1
	Conductor.set_speed(1.0)
	if Conductor.player:
		Conductor.player.stop()
		Conductor.player.stream = null
	if player and player.sfx_player:
		player.sfx_player.stop()
		player.sfx_player.stream = null
		player.weapon_sfx_player.stop()
		player.weapon_sfx_player.stream = null
		player.player_sfx.clear()
	world.queue_free()
	for _frame in 4:
		await get_tree().process_frame
	get_tree().quit(exit_code)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_rhythmic_rush() -> void:
	Conductor.song_position = 0.0
	player.combo_step = 0
	player.combo_window = 0.0
	player._start_rhythmic_attack()
	player._start_rhythmic_attack()
	player._start_rhythmic_attack()
	_expect(player.combo_step == 3, "Arremetida Ritmica debe encadenar tres golpes")
	_expect(player.attack_grade == Conductor.Grade.PERFECT, "el combo debe evaluar el beat musical")


func _test_ember_dash() -> void:
	player._start_ember_dash()
	player._process_ember_dash()
	_expect(player.dash_timer > 0.0, "Emboscada Ignea debe iniciar un avance temporal")
	_expect(absf(player.velocity.x) >= player.DASH_SPEED, "Emboscada Ignea debe impulsar a la protagonista")


func _test_progression_api() -> void:
	var rewards := [
		"detonation", "tactical_headphones", "propulsor_boots",
		"reinforced_suit", "resonant_dagger", "fireproof_bracers",
		"phoenix_overload",
	]
	for reward in rewards:
		GameState.abilities[reward] = false
		_expect(player.unlock_progression_reward(reward), "debe desbloquear la recompensa " + reward)
		_expect(GameState.abilities[reward], "debe guardar la recompensa " + reward)


func _test_progression_modifiers() -> void:
	GameState.combo = 12
	GameState.abilities.tactical_headphones = true
	GameState.abilities.resonant_dagger = true
	GameState.abilities.fireproof_bracers = true
	_expect(player._dynamic_music_speed() > 1.0, "los Audifonos deben acelerar la musica con adrenalina")
	_expect(player._progression_damage_multiplier() > 1.4, "Audifonos y Daga deben aumentar el dano")
	_expect(player._current_detonation_radius() > player.DETONATION_RADIUS, "los Brazaletes deben ampliar Detonacion")


func _test_reinforced_suit() -> void:
	GameState.max_hp = 100
	GameState.hp = 100
	GameState.combo = 12
	GameState.abilities.reinforced_suit = true
	GameState.damage_player(5)
	_expect(GameState.combo == 9, "el Traje Reforzado debe quitar solo un nivel de adrenalina")


func _spawn_durable_enemy(offset: Vector2) -> CharacterBody2D:
	var enemy: CharacterBody2D = load("res://scripts/enemy.gd").new()
	enemy.position = player.position + offset
	enemy.hp = 500.0
	enemy.max_hp = 500.0
	world.add_child(enemy)
	return enemy


func _test_detonation() -> void:
	var enemy := _spawn_durable_enemy(Vector2(24, 0))
	var initial_hp: float = enemy.hp
	player.detonation_charge = player.DETONATION_MAX
	player._start_detonation()
	_expect(enemy.hp < initial_hp, "Detonacion debe danar enemigos cercanos")
	_expect(player.detonation_charge == 0.0, "Detonacion debe consumir su carga")


func _test_phoenix_rising() -> void:
	var enemy := _spawn_durable_enemy(Vector2(180, 0))
	var initial_hp: float = enemy.hp
	player.ultimate_charge = player.ULTIMATE_MAX
	player._start_phoenix_rising()
	_expect(enemy.hp < initial_hp, "Fenix Ascendente debe alcanzar enemigos lejanos en pantalla")
	_expect(player.ultimate_charge == 0.0, "Fenix Ascendente debe consumir su carga")


func _test_overload() -> void:
	GameState.combo = 12
	GameState.abilities.phoenix_overload = true
	player.ultimate_charge = 0.0
	player._gain_combat_charge(1, Conductor.Grade.PERFECT)
	_expect(player.ultimate_charge > 14.0, "Sobrecarga debe acelerar Fenix Ascendente")
	player.residual_sparks.clear()
	player._spawn_residual_spark(player.global_position)
	_expect(player.residual_sparks.size() == 1, "Sobrecarga debe dejar chispas residuales")


func _test_coda_radar() -> void:
	_spawn_durable_enemy(Vector2(50, 0))
	_spawn_durable_enemy(Vector2(70, 0))
	var coda: Node = load("res://scripts/coda.gd").new()
	world.add_child(coda)
	var alerts: Array[String] = []
	coda.tactical_alert.connect(func(text: String): alerts.append(text))
	coda.observe(player, world)
	coda._scan_threats()
	_expect(not alerts.is_empty(), "Coda debe alertar cuando detecta una horda")
	var priorities := get_tree().get_nodes_in_group("coda_priority")
	_expect(not priorities.is_empty(), "Coda debe marcar un objetivo prioritario")


func _test_design_data() -> void:
	var design = load("res://scripts/fenix_design_data.gd")
	_expect(design.ACT_REWARDS.size() == 7, "debe registrar las siete recompensas de progresion")
	_expect(design.MAIN_ANTAGONIST.name == "Randall Flagg", "debe conservar al antagonista del documento")
	_expect(design.ACT_VI_MINIBOSS.name == "Soldado Fenix", "debe conservar el minijefe narrativo del Acto VI")


func _test_idle_dance() -> void:
	player.action_lock = 0.0
	player.velocity = Vector2.ZERO
	player.idle_time = 0.0
	player.is_dancing = false
	player._update_idle_dance(player.DANCE_DELAY + 0.1)
	_expect(player.is_dancing, "la Agente debe bailar despues de tres segundos quieta")


func _test_player_audio() -> void:
	_expect(player.sfx_player != null, "la Agente debe crear su reproductor de efectos")
	_expect(player.weapon_sfx_player != null, "la Agente debe separar el audio del arma")
	_expect(player.player_sfx.size() == 8, "la Agente debe cargar los siete audios entregados y el bloqueo generado")
	_expect(player.player_sfx.bloqueo is AudioStreamWAV, "el bloqueo debe tener un sonido corto propio")
	player._play_weapon_sfx(player.player_sfx.prep_desenfunde)
	_expect(player.weapon_sfx_player.stream == player.player_sfx.prep_desenfunde, "el desenfunde debe usar el audio entregado")
	player.weapon_sfx_player.stop()
	player.weapon_sfx_player.stream = null


func _test_dagger_draw_and_sheathe() -> void:
	player.dagger_drawn = false
	player.combo_window = 0.0
	player.attack_anim = 0.0
	player._start_rhythmic_attack()
	_expect(player.dagger_drawn, "la daga debe desenfundarse al iniciar el combo")
	player.combo_window = 0.0
	player.attack_anim = 0.0
	player._update_timers(0.0, player.DAGGER_SHEATHE_DELAY - 0.1)
	_expect(player.dagger_drawn, "la daga debe seguir visible antes de diez segundos")
	player._update_timers(0.0, 0.2)
	_expect(not player.dagger_drawn, "la daga debe guardarse tras diez segundos sin atacar")


func _test_short_attack_audio() -> void:
	for step in range(1, 4):
		player._play_attack_sfx(step)
		_expect(player.sfx_player.stream == player.player_sfx.ataque_daga_3, "cada golpe debe usar el WAV segmentado")
		_expect(player.combat_sfx_time_left <= 0.42, "el audio de golpe no debe continuar varios segundos")
	player._update_timers(0.0, 0.5)
	_expect(player.combat_sfx_time_left == 0.0, "el fragmento de ataque debe detenerse a tiempo")


func _test_original_mobility() -> void:
	player.velocity = Vector2.ZERO
	player._apply_gravity(0.1)
	_expect(is_equal_approx(player.velocity.y, player.GRAVITY * 0.1), "la movilidad original debe usar gravedad lineal")
	player.velocity.x = 0.0
	player._process_movement(0.1)
	_expect(absf(player.velocity.x) <= player.SPEED, "la movilidad original debe conservar la aceleracion de 900")


func _test_block() -> void:
	GameState.hp = GameState.max_hp
	player.hurt_cd = 0.0
	player.dash_timer = 0.0
	player.ultimate_fx = 0.0
	player.is_dead = false
	player.is_blocking = true
	player.take_damage(25)
	_expect(GameState.hp == GameState.max_hp, "bloquear debe impedir el dano normal")
	_expect(player.sfx_player.stream == player.player_sfx.bloqueo, "un golpe bloqueado debe reproducir el sonido defensivo")
	_expect(player._block_flash > 0.0, "un golpe bloqueado debe mostrar respuesta visual")
	player.is_blocking = false
	player.hurt_cd = 0.0
	_expect(player.collision_mask == CollisionLayers.WORLD, "Fénix debe atravesar cuerpos enemigos sin perder hitboxes de combate")

