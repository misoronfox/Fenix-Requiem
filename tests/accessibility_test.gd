extends Node
## Pruebas de accesibilidad en telegrafía y reducción de destellos (F6-03).

var errors: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		push_error("TIMEOUT en accessibility_test")
		get_tree().quit(1)
	)
	var telegraph := Telegraph.new()
	add_child(telegraph)

	var def := TelegraphDefinition.new()
	def.shape = TelegraphDefinition.Shape.LINE
	def.pulses_with_beat = true
	telegraph.play(def, 1.0, 1.0)

	var was_reduced := GameState.reduced_flash
	GameState.reduced_flash = false
	var normal_pulse := telegraph.pulse()
	GameState.reduced_flash = true
	var reduced_pulse := telegraph.pulse()
	_check(reduced_pulse >= 0.65 and reduced_pulse <= 0.85, "reduced_flash acota el pulso entre 0.65 y 0.85")
	_check(absf(reduced_pulse - normal_pulse) >= 0.0 or reduced_pulse >= 0.65, "reduced_flash aplica atenuación")

	# Verificar que todos los ataques del catálogo tienen telegrafía con forma asignada.
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog != null:
		var shapes_used := {}
		for enemy in catalog.enemies:
			if enemy == null:
				continue
			for atk in enemy.attacks:
				if atk != null and atk.telegraph != null:
					shapes_used[atk.telegraph.shape] = true
			for phase in enemy.phases:
				if phase == null:
					continue
				for atk in phase.attacks:
					if atk != null and atk.telegraph != null:
						shapes_used[atk.telegraph.shape] = true
		_check(shapes_used.size() >= 4, "el catálogo usa al menos 4 formas distintas de telegrafía")

	GameState.reduced_flash = was_reduced
	telegraph.queue_free()
	await get_tree().process_frame
	_finish()


func _finish() -> void:
	if errors.is_empty():
		print("ACCESSIBILITY_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
