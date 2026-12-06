extends Node
## Prueba de contenido de Randall Flagg (F5-05): 3 fases, teletransporte, asedio y reloj musical.

var errors: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		push_error("TIMEOUT en randall_test")
		get_tree().quit(1)
	)
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(catalog.enemies.size() == 36, "el catálogo alcanza los 36 enemigos")
	_check(EnemyValidator.validate_definitions(catalog.enemies).is_empty(), "el catálogo pasa el validador")
	var definition := catalog.find(&"randall_flagg")
	_check(definition != null, "existe Randall Flagg")
	if definition == null:
		_finish()
		return

	_check(definition.act == 6, "pertenece al Acto VI")
	_check(definition.role == EnemyDefinition.Role.BOSS, "Randall Flagg es jefe")
	_check(definition.behavior_scene == preload("res://scenes/enemies/boss_enemy.tscn"), "usa BossEnemy")
	_check(definition.phases.size() == 3, "tiene tres fases")
	if definition.phases.size() == 3:
		_check(definition.phases[0].attacks.size() == 1, "fase 1 usa Tránsito y Portal")
		_check(definition.phases[1].attacks.size() == 2, "fase 2 añade Golpe del Bastón")
		_check(definition.phases[2].attacks.size() == 3, "fase 3 añade Terror Nocturno")
	EnemyDatabase.load_catalog(catalog)

	await _test_boss()
	_test_music_cut_keeps_clock()
	EnemyDatabase.clear()
	_finish()


func _test_boss() -> void:
	RewardService.reset()
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var boss := EnemyFactory.spawn(&"randall_flagg", root, Vector2(100, 0)) as BossEnemy
	_check(boss != null, "EnemyFactory crea a Randall Flagg")
	if boss == null:
		root.queue_free()
		player.queue_free()
		return

	_check(boss.is_in_group("bosses"), "entra al grupo bosses")
	_check(boss.phase_count() == 3, "construye tres fases")
	_check(is_equal_approx(boss.max_hp, 1400.0), "aplica el HP de la definición")

	boss.hit(550.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 1, "Randall pasa a fase 2 bajo 66 %")

	boss.hit(550.0, -1, true)
	boss._think(3.0)
	_check(boss.phase_index == 2, "Randall pasa a fase 3 bajo 33 %")

	var reward := boss.definition.reward
	boss.hit(9999.0, -1, true)
	_check(RewardService.has_delivered(reward), "al morir dispara el final una sola vez")

	root.queue_free()
	player.queue_free()
	RewardService.reset()
	await get_tree().process_frame


func _test_music_cut_keeps_clock() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	var was_muted := AudioServer.is_bus_mute(bus_idx)
	AudioServer.set_bus_mute(bus_idx, true)
	var before_beat := Conductor.beat_index
	var before_pos := Conductor.song_position
	Conductor._process(Conductor.sec_per_beat * 1.1)
	_check(Conductor.song_position > before_pos, "song_position avanza durante el corte de música")
	_check(Conductor.beat_index > before_beat, "beat_index avanza durante el corte de música")
	AudioServer.set_bus_mute(bus_idx, was_muted)


func _finish() -> void:
	if errors.is_empty():
		print("RANDALL_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
