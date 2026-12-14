extends Node
## Validación de Etapa 2: Stage 1, jefe, HUD y menús.
##
## Uso:
##   godot --headless --path . res://tests/stage1_gui_test.tscn

const STAGE_1 := "res://scenes/levels/stage_1.tscn"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

var errors: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	await _check_menu()
	await _check_stage()
	await _check_left_boundary()
	await _check_pause_and_game_over()
	await _check_boss_fight()
	_finish()


func _check_menu() -> void:
	_check(ProjectSettings.get_setting("application/run/main_scene") == MAIN_MENU, "el menú principal debe ser la escena principal")
	var scene := load(MAIN_MENU) as PackedScene
	_check(scene != null, "no se pudo cargar main_menu.tscn")
	if scene == null:
		return
	var menu := scene.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var buttons := _buttons_in(menu)
	var texts: Array[String] = []
	for button in buttons:
		texts.append(button.text)
	_check(texts.has("JUGAR"), "el menú debe tener el botón JUGAR")
	_check(texts.has("SALIR"), "el menú debe tener el botón SALIR")
	_check(buttons.size() >= 2, "el menú debe tener al menos dos botones")
	for button in buttons:
		_check(button.focus_mode == Control.FOCUS_ALL, "el botón %s debe aceptar foco" % button.text)
		if button.text == "JUGAR":
			_check(button.has_focus(), "el botón JUGAR debe tener el foco inicial")
	menu.queue_free()


func _check_stage() -> void:
	_check(ProjectSettings.get_setting("display/window/stretch/scale_mode") == "fractional", "el juego debe escalar sin marco negro")
	_check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "la imagen debe cubrir toda la ventana")
	var scene := load(STAGE_1) as PackedScene
	_check(scene != null, "no se pudo cargar stage_1.tscn")
	if scene == null:
		return
	var level := scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	var ground := level.get_node_or_null("TileMaps/Ground") as TileMapLayer
	_check(ground != null, "Stage 1 sin TileMaps/Ground")
	if ground != null:
		_check(ground.get_used_cells().size() > 400, "el suelo del Stage 1 no está poblado")
		_check(ground.tile_set != null, "el suelo no tiene TileSet")
	var decoration := level.get_node_or_null("TileMaps/Decoration") as TileMapLayer
	_check(decoration != null and not decoration.collision_enabled, "Decoration debe existir y no tener colisión")
	_check(level.get_node_or_null("Environment/Killzone") != null, "falta la Killzone de los fosos")
	var player := level.get_node_or_null("Entities/Player") as CharacterBody2D
	_check(player != null, "falta la jugadora")
	if player != null:
		_check(player.is_on_floor(), "la jugadora debe aparecer sobre el suelo")
	_check(level.get_node_or_null("Entities/SpawnPoint") != null, "falta el SpawnPoint")
	var pickups := level.get_node_or_null("Entities/Pickups")
	_check(pickups != null and pickups.get_child_count() >= 5, "faltan pickups en Stage 1")
	if pickups != null:
		for pickup in pickups.get_children():
			_check(pickup.get("_sfx_player") != null, "%s debe tener sonido de recolección" % pickup.name)
			if pickup.get("_sfx_player") != null:
				_check(pickup.get("_sfx_player").stream != null, "%s debe cargar su efecto de sonido" % pickup.name)
	var checkpoints := level.get_node_or_null("Checkpoints")
	_check(checkpoints != null and checkpoints.get_child_count() >= 3, "faltan checkpoints clave")
	if checkpoints != null:
		var expected_checkpoint_y := {"MidCheckpoint": 592.0, "BossCheckpoint": 624.0, "ArenaCheckpoint": 624.0}
		for checkpoint in checkpoints.get_children():
			_check(is_equal_approx(checkpoint.global_position.y, expected_checkpoint_y.get(checkpoint.name, checkpoint.global_position.y)), "%s debe quedar apoyado en el suelo" % checkpoint.name)
			_check(checkpoint.get("_sfx_player") != null and checkpoint.get("_sfx_player").stream != null, "%s debe tener sonido de activación" % checkpoint.name)
	var enemies := level.get_node_or_null("Enemies")
	_check(enemies != null and enemies.get_child_count() >= 7, "faltan enemigos intermedios")
	var camera := level.get_node_or_null("Entities/Player/Camera2D") as Camera2D
	_check(camera != null, "falta Camera2D")
	if camera != null:
		_check(camera.limit_left == 0 and camera.limit_top == 0, "límites de cámara iniciales incorrectos")
		_check(camera.limit_right == 4480 and camera.limit_bottom == 704, "límites de cámara no cubren el nivel")
		_check(camera.position_smoothing_enabled, "la cámara no tiene suavizado")
		_check(camera.limit_enabled, "la cámara debe respetar los límites del escenario")
		_check(camera.top_level, "la cámara debe ser independiente del salto de la jugadora")
		_check(not camera.drag_vertical_enabled, "la cámara vertical no debe arrastrarse durante el salto")
		_check(level.lock_camera_vertical, "Stage 1 debe bloquear el seguimiento vertical durante el salto")
		_check(is_equal_approx(level.camera_vertical_position, 521.0), "la cámara debe pegar el borde inferior del piso a la ventana")
		var original_camera_y: float = camera.global_position.y
		var original_camera_x: float = camera.global_position.x
		var original_player_y: float = player.global_position.y
		var original_player_x: float = player.global_position.x
		player.global_position.y -= 120.0
		player.global_position.x += 80.0
		level._process(0.0)
		_check(is_equal_approx(camera.global_position.y, original_camera_y), "la cámara no debe subir con la jugadora")
		_check(is_equal_approx(camera.global_position.x, original_camera_x + 80.0), "la cámara debe seguir lateralmente a la jugadora")
		player.global_position.y = original_player_y
		player.global_position.x = original_player_x
		level._process(0.0)

	for parallax_path in ["Environment/Sky", "Environment/Far", "Environment/Mid"]:
		var parallax := level.get_node_or_null(parallax_path) as Parallax2D
		_check(parallax != null and parallax.repeat_times >= 10, "%s debe repetir el fondo sin cortes" % parallax_path)

	var hud := level.get_node_or_null("UI/GameHUD")
	_check(hud != null, "falta el HUD en UI/GameHUD")
	if hud != null:
		_check(hud.get("_boss_panel") != null, "el HUD no construyó la barra de jefe")
		if hud.get("_boss_panel") != null:
			_check(not hud.get("_boss_panel").visible, "la barra del jefe debe iniciar oculta")
		_check(hud.get("_hp_bar") != null, "el HUD no construyó la barra de vida")
		if hud.get("_hp_bar") != null:
			_check(hud.get("_hp_bar").size.x <= 100.0, "la barra de vida debe ser compacta")
			_check(hud.get("_hp_bar").size.y <= 6.0, "la barra de vida debe ser delgada")
		_check(hud.get("_rhythm_bar") != null, "el HUD debe recuperar la barra inferior de ritmo")
		if hud.get("_rhythm_bar") != null:
			_check(hud.get("_rhythm_bar").anchor_top == 0.0, "la barra de ritmo debe estar arriba")
		_check(hud.get("_boss_panel").offset_top >= 20.0, "la vida del jefe debe quedar bajo la barra de ritmo")
		_check(hud.get("_pause_panel") != null, "el HUD no construyó el menú de pausa")
		_check(hud.get("_game_over_panel") != null, "el HUD no construyó Game Over")
		_check(hud.get("_victory_panel") != null, "el HUD no construyó Victoria")

	var boss := level.get_node_or_null("Enemies/Boss") as BossEnemy
	_check(boss != null, "falta el jefe en la arena")
	if boss != null:
		_check(boss is BossEnemy, "el jefe debe usar BossEnemy")
		_check(boss.phase_count() == 2, "Krampus debe tener dos fases")
		_check(boss.visible == false, "el jefe debe empezar oculto")
		_check(boss.process_mode == Node.PROCESS_MODE_DISABLED, "el jefe debe empezar inactivo")
		for index in boss.phases.size():
			_check(boss.phases[index].attacks.size() >= 2, "cada fase del jefe debe tener al menos dos ataques")
		var sprite = boss.get_node_or_null("Sprite")
		_check(sprite != null, "el jefe debe tener sprite animado")
		if sprite != null:
			for anim in [&"idle", &"caminar", &"ataque", &"danio", &"muerte"]:
				_check(sprite.has_anim(anim), "el jefe debe tener la animación %s" % anim)
	_check(level.get_node_or_null("BossArena/Gate") != null, "falta la compuerta de arena")
	_check(level.get_node_or_null("BossArena/BossTrigger") != null, "falta el BossTrigger")

	_check(CollisionLayers.PLAYER_BODY_MASK == CollisionLayers.WORLD, "la jugadora no debe chocar físicamente con enemigos")
	_check(CollisionLayers.ENEMY_BODY_MASK == CollisionLayers.WORLD, "los enemigos no deben apilarse ni pararse sobre Fénix")
	var enemy_2 := level.get_node_or_null("Enemies/Espectro1") as CharacterBody2D
	var enemy_3 := level.get_node_or_null("Enemies/Flagelante2") as CharacterBody2D
	_check(enemy_2 != null and enemy_3 != null, "faltan los enemigos 2 y 3")
	if enemy_2 != null and enemy_3 != null:
		_check(enemy_2.global_position.distance_to(enemy_3.global_position) <= 80.0, "solo los enemigos 2 y 3 deben aparecer juntos")
		var column_2 := ground.local_to_map(ground.to_local(enemy_2.global_position)).x
		var column_3 := ground.local_to_map(ground.to_local(enemy_3.global_position)).x
		var enemy_2_clear := ground.get_cell_source_id(Vector2i(column_2, 35)) == -1 and ground.get_cell_source_id(Vector2i(column_2, 36)) == -1
		var enemy_3_clear := ground.get_cell_source_id(Vector2i(column_3, 35)) == -1 and ground.get_cell_source_id(Vector2i(column_3, 36)) == -1
		_check(enemy_2_clear and enemy_3_clear, "los enemigos 2 y 3 deben estar en suelo plano, no dentro de muros")
	var enemy_order := ["Diablillo0", "Espectro1", "Flagelante2", "Diablillo3", "Verdugo4", "Espectro5", "Capataz6"]
	for index in enemy_order.size() - 1:
		if index == 1:
			continue
		var first := enemies.get_node_or_null(enemy_order[index]) as Node2D
		var second := enemies.get_node_or_null(enemy_order[index + 1]) as Node2D
		_check(first != null and second != null and absf(second.global_position.x - first.global_position.x) >= 280.0, "los enemigos %d y %d deben estar bien separados" % [index + 1, index + 2])

	level.queue_free()
	await get_tree().process_frame


func _check_left_boundary() -> void:
	var level := load(STAGE_1).instantiate() as Node2D
	add_child(level)
	await get_tree().physics_frame
	var player: Variant = level.get_node("Entities/Player")
	player.global_position = Vector2(-96, 700)
	for _frame in 3:
		await get_tree().physics_frame
	_check(player.is_dead, "caer fuera del inicio debe matar a la jugadora")
	get_tree().paused = false
	level.queue_free()
	await get_tree().process_frame


func _check_pause_and_game_over() -> void:
	var level := load(STAGE_1).instantiate() as Node2D
	add_child(level)
	await get_tree().physics_frame
	var hud: Variant = level.get_node("UI/GameHUD")
	var player: Variant = level.get_node("Entities/Player")

	hud.toggle_pause()
	_check(get_tree().paused, "la pausa debe detener el árbol")
	_check(hud.get("_pause_panel").visible, "el panel de pausa debe mostrarse")
	_check(hud.get("_resume_button").has_focus(), "el botón Reanudar debe tener foco al pausar")
	hud.toggle_pause()
	_check(not get_tree().paused, "reanudar debe despausar el árbol")
	_check(not hud.get("_pause_panel").visible, "el panel de pausa debe ocultarse")

	player.kill()
	await get_tree().process_frame
	_check(get_tree().paused, "Game Over debe pausar el árbol")
	_check(hud.get("_game_over_panel").visible, "debe mostrarse la pantalla de Game Over")
	hud.retry_requested.emit()
	await get_tree().process_frame
	_check(not get_tree().paused, "reintentar debe despausar")
	_check(not player.is_dead, "reintentar debe revivir a la jugadora")
	_check(GameState.hp == GameState.max_hp, "reintentar debe restaurar la vida")
	_check(not hud.get("_game_over_panel").visible, "Game Over debe ocultarse al reintentar")

	level.queue_free()
	await get_tree().process_frame


func _check_boss_fight() -> void:
	var level := load(STAGE_1).instantiate() as Node2D
	add_child(level)
	await get_tree().physics_frame
	var hud: Variant = level.get_node("UI/GameHUD")
	var trigger: Variant = level.get_node("BossArena/BossTrigger")
	var gate: Variant = level.get_node("BossArena/Gate")
	var boss = level.get_node("Enemies/Boss") as BossEnemy
	var player: Variant = level.get_node("Entities/Player")
	var camera := level.get_node("Entities/Player/Camera2D") as Camera2D

	var engaged: bool = trigger.engage()
	_check(engaged, "BossTrigger debe activarse una vez")
	_check(not trigger.engage(), "BossTrigger no debe reactivarse")
	await get_tree().process_frame
	_check(gate.is_closed(), "la compuerta debe cerrarse durante la pelea")
	_check(boss.visible, "el jefe debe mostrarse al entrar")
	_check(boss.process_mode == Node.PROCESS_MODE_INHERIT, "el jefe debe activarse")
	_check(camera.limit_left == 3200, "la cámara debe ajustarse a la arena")
	_check(hud.get("_boss_panel").visible, "la barra del jefe debe aparecer")
	_check(hud.get("_boss_name").text == "KRAMPUS", "la barra debe mostrar el nombre del jefe")
	_check(Conductor.player.stream != null and Conductor.player.stream.get_length() > 30.0, "la pelea debe reproducir la música de Krampus")
	_check(Conductor.player.stream is AudioStreamWAV and Conductor.player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "la música de Krampus debe repetirse sin cortes")

	# La intro es invulnerable; esperamos a que termine antes de dañar.
	# BossEnemy tiene pruebas temporales propias; aquí cerramos la intro para
	# validar la integración del Stage sin consumir el límite global de frames.
	if boss._in_intro:
		boss._finish_intro()
	_check(not boss._in_intro, "la intro del jefe debe terminar")
	_check(not boss.invulnerable, "el jefe debe ser vulnerable al acabar la intro")
	boss.hp = boss.max_hp * 0.4
	boss.hit(0.1, 1, false)
	if boss._transitioning:
		boss._finish_transition()
	var transitioned: bool = boss.phase_index == 1
	_check(transitioned, "el jefe debe entrar en fase de furia al 50%")
	_check(absf(hud.get("_boss_bar").value - boss.hp) < 0.01, "la barra del jefe debe reflejar el daño")
	_check(not hud.get("_victory_panel").visible, "la victoria no debe ocurrir antes de morir el jefe")

	# Morir durante la pelea y reintentar debe iniciar un encuentro completamente
	# nuevo, no conservar la vida ni la fase anterior.
	player.kill()
	await get_tree().process_frame
	_check(get_tree().paused, "morir ante el jefe debe mostrar Game Over")
	hud.retry_requested.emit()
	await get_tree().process_frame
	_check(not get_tree().paused, "reintentar el jefe debe despausar")
	_check(is_equal_approx(boss.hp, boss.max_hp), "reintentar debe restaurar toda la vida del jefe")
	_check(boss.phase_index == 0, "reintentar debe devolver al jefe a su primera fase")
	_check(trigger.is_engaged(), "reintentar debe reactivar la pelea del jefe")
	_check(gate.is_closed(), "reintentar debe volver a cerrar la compuerta")
	_check(absf(hud.get("_boss_bar").value - boss.max_hp) < 0.01, "el HUD debe restaurar la barra completa del jefe")
	# La intro ya fue validada arriba; la cerramos directamente para mantener la
	# suite completa bajo el límite global de 300 frames.
	if boss._in_intro:
		boss._finish_intro()

	boss.invulnerable = false
	boss.hp = 1.0
	boss.hit(10.0, 1, true)
	await get_tree().create_timer(1.6, true, false, true).timeout
	_check(get_tree().paused, "la victoria debe pausar el árbol")
	_check(hud.get("_victory_panel").visible, "debe mostrarse Stage Clear")
	_check(gate._closed == false, "la compuerta debe abrirse al morir el jefe")
	hud.dismiss_overlays()
	get_tree().paused = false
	level.queue_free()
	await get_tree().process_frame


func _buttons_in(root: Node) -> Array[Button]:
	var result: Array[Button] = []
	for child in root.get_children():
		if child is Button:
			result.append(child)
		result.append_array(_buttons_in(child))
	return result


func _finish() -> void:
	get_tree().paused = false
	if errors.is_empty():
		print("STAGE1_GUI_OK")
		get_tree().quit(0)
		return
	for error in errors:
		push_error("STAGE1_GUI_FAILED: " + error)
	print("STAGE1_GUI_FAILED: %d errores" % errors.size())
	get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
