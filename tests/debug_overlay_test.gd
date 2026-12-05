extends Node
## Prueba de humo del overlay de depuración de enemigos (F1-12).

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_overlay()

	if errors.is_empty():
		print("DEBUG_OVERLAY_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_overlay() -> void:
	var overlay := EnemyDebugOverlay.new()
	add_child(overlay)
	var first := _spawn_enemy(Vector2(10, 10), &"overlay_first")
	var second := _spawn_enemy(Vector2(40, 10), &"overlay_second")

	overlay.select(first)
	_check(overlay.current_text().contains("overlay_first"), "el overlay muestra el ID del objetivo")
	_check(overlay.current_text().contains("HP 30/30"), "el overlay muestra la vida")
	_check(overlay.is_shown(), "el overlay empieza visible")

	overlay.toggle()
	_check(not overlay.is_shown(), "toggle oculta el overlay")
	overlay.toggle()
	_check(overlay.is_shown(), "toggle vuelve a mostrarlo")

	overlay.select(first)
	overlay.cycle_target()
	_check(overlay.target == second, "cycle_target pasa al siguiente enemigo")
	overlay.cycle_target()
	_check(overlay.target == first, "cycle_target vuelve al primero")

	first.queue_free()
	second.queue_free()
	overlay.queue_free()
	await get_tree().process_frame


func _spawn_enemy(at: Vector2, id: StringName) -> MeleeEnemy:
	var definition := EnemyDefinition.new()
	definition.id = id
	definition.display_name = String(id)
	definition.max_hp = 30.0
	definition.gravity_scale = 0.0
	definition.behavior_scene = preload("res://scenes/enemies/melee_enemy.tscn")
	definition.attacks = []
	var enemy := MeleeEnemy.new()
	enemy.definition = definition
	enemy.position = at
	add_child(enemy)
	return enemy


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
