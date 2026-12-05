extends Node
## Prueba de la arena del Acto I (F2-04): rondas, composición y final.

var errors: PackedStringArray = []


func _ready() -> void:
	var arena_scene := preload("res://scenes/debug/act1_arena.tscn")
	var arena = arena_scene.instantiate()
	add_child(arena)
	await get_tree().process_frame
	arena.wave_delay = 0.0

	_check(EnemyDatabase.has(&"krampus") and EnemyDatabase.has(&"diablillo_cenizas"), "la arena carga el catálogo del Acto I")
	_check(arena.wave_index == 0, "empieza en la ronda 1")
	_check(_enemies_alive() == 4, "la ronda 1 tiene cuatro comunes")
	_check(_has_enemy(&"diablillo_cenizas"), "la ronda 1 incluye diablillos")
	_check(_has_enemy(&"flagelante_escarcha"), "la ronda 1 incluye al flagelante")
	_check(_has_enemy(&"verdugo_torre"), "la ronda 1 incluye al verdugo")

	_kill_all_enemies()
	await _wait_frames(10)
	_check(arena.wave_index == 1, "al limpiar la ronda 1 empieza la ronda 2")
	_check(_has_enemy(&"capataz_cadenas"), "la ronda 2 es el Capataz")

	_kill_all_enemies()
	await _wait_frames(10)
	_check(arena.wave_index == 2, "al limpiar la ronda 2 empieza la ronda 3")
	_check(_has_enemy(&"krampus"), "la ronda 3 es Krampus")
	_check(_has_group("bosses"), "Krampus entra al grupo bosses")

	_kill_all_enemies()
	await _wait_frames(10)
	_check(arena.finished, "al limpiar la ronda 3 la arena termina")

	arena.queue_free()
	await get_tree().process_frame
	_finish()


func _kill_all_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is EnemyBase:
			(enemy as EnemyBase).hit(99999.0, -1, true)


func _enemies_alive() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func _has_enemy(id: StringName) -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is EnemyBase and (enemy as EnemyBase).definition != null and (enemy as EnemyBase).definition.id == id:
			return true
	return false


func _has_group(group: String) -> bool:
	return not get_tree().get_nodes_in_group(group).is_empty()


func _wait_frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _finish() -> void:
	if errors.is_empty():
		print("ACT1_ARENA_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
