extends Node

var failures := 0


func _ready() -> void:
	_validate_jump_profiles()
	_validate_stage_layout()
	_validate_boots_icon()
	if failures == 0:
		print("LOCAL55_VALIDATION_OK")
	else:
		push_error("LOCAL55_VALIDATION_FAILED: %d" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _validate_jump_profiles() -> void:
	var player = load("res://assets/player.tscn").instantiate()
	add_child(player)
	var previous_double_jump = GameState.abilities.double_jump
	GameState.abilities.double_jump = false
	player.coyote_timer = 0.1
	player.jump_buffer_timer = 0.12
	player._consume_jump_buffer()
	_check(is_equal_approx(player.velocity.y, -285.0), "salto base bajo")
	GameState.abilities.double_jump = true
	player.velocity = Vector2.ZERO
	player.coyote_timer = 0.1
	player.jump_buffer_timer = 0.12
	player._consume_jump_buffer()
	_check(is_equal_approx(player.velocity.y, -330.0), "salto normal con botas")
	player.velocity = Vector2.ZERO
	player.coyote_timer = 0.0
	player.jumps_left = 1
	player.jump_buffer_timer = 0.12
	player._consume_jump_buffer()
	_check(is_equal_approx(player.velocity.y, -310.0), "segundo salto con botas")
	player.is_dancing = true
	player._update_animation(0.016)
	var sprite := player.get_node("Sprite") as AnimatedSprite2D
	_check(sprite.animation == &"idle", "baile disponible en la nueva Agente Fénix")
	GameState.abilities.double_jump = previous_double_jump
	player.free()


func _validate_stage_layout() -> void:
	var stage = load("res://scenes/levels/stage_1.tscn").instantiate()
	add_child(stage)
	var expected := {
		"Diablillo0": Vector2(960, 613),
		"Espectro1": Vector2(1470, 581),
		"Flagelante2": Vector2(1530, 581),
		"Diablillo3": Vector2(1980, 613),
		"Verdugo4": Vector2(2290, 613),
		"Espectro5": Vector2(2600, 500),
		"Capataz6": Vector2(2940, 613),
	}
	for enemy_name in expected:
		var enemy := stage.get_node("Enemies/" + enemy_name) as Node2D
		_check(enemy.position == expected[enemy_name], "posición de " + enemy_name)
	var gate := stage.get_node("BossArena/Gate") as Node2D
	_check(gate.position == Vector2(3248, 464), "barrera del jefe alineada")
	var player := stage.get_node("Entities/Player") as Node2D
	var enemy = stage.get_node("Enemies/Diablillo0")
	player.global_position = enemy.global_position + Vector2(80, 0)
	enemy._face_player()
	_check(enemy.facing > 0.0, "enemigo mira a la derecha")
	player.global_position = enemy.global_position - Vector2(80, 0)
	enemy._face_player()
	_check(enemy.facing < 0.0, "enemigo mira a la izquierda")
	stage.queue_free()


func _validate_boots_icon() -> void:
	var icon := load("res://assets/icons/tactical_boots.png") as Texture2D
	_check(icon != null, "ícono de botas cargado")
	if icon != null:
		_check(icon.get_size() == Vector2(32, 32), "ícono de botas 32x32")


func _check(condition: bool, label: String) -> void:
	if condition:
		return
	failures += 1
	push_error("FALLO: " + label)
