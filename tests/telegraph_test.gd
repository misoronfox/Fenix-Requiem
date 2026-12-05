extends Node
## Prueba de humo de `Telegraph` (F1-04): geometría, orientación y ciclo de vida.

var errors: PackedStringArray = []


func _ready() -> void:
	await _test_rect_and_line()
	await _test_sector()
	await _test_lifecycle()

	if errors.is_empty():
		print("TELEGRAPH_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_rect_and_line() -> void:
	var rect_def := _definition(TelegraphDefinition.Shape.RECT, Vector2(40, 20))
	var telegraph := Telegraph.new()
	telegraph.definition = rect_def
	add_child(telegraph)
	_check(telegraph.shape_rect() == Rect2(-20, -10, 40, 20), "RECT se centra en el offset")

	var line_def := _definition(TelegraphDefinition.Shape.LINE, Vector2(30, 8))
	line_def.offset = Vector2(10, 0)
	telegraph.definition = line_def
	telegraph.facing = -1.0
	_check(telegraph.shape_rect() == Rect2(-20, -4, 30, 8), "LINE con facing -1 se extiende a la izquierda")
	telegraph.facing = 1.0
	_check(telegraph.shape_rect() == Rect2(10, -4, 30, 8), "LINE con facing +1 sale del offset")
	telegraph.queue_free()
	await get_tree().process_frame


func _test_sector() -> void:
	var def := _definition(TelegraphDefinition.Shape.ARC, Vector2(40, 20))
	def.arc_degrees = 90.0
	var telegraph := Telegraph.new()
	telegraph.definition = def
	add_child(telegraph)

	var points := telegraph.sector_points()
	_check(points.size() == 22, "el sector incluye centro y 21 puntos de arco")
	_check(points[0] == Vector2.ZERO, "el primer punto es el centro")
	var max_x := -INF
	var max_y := -INF
	for point in points.slice(1):
		max_x = maxf(max_x, point.x)
		max_y = maxf(max_y, point.y)
	_check(is_equal_approx(max_x, 40.0), "el radio horizontal coincide con size.x")
	_check(max_y <= 28.3, "la apertura de 90° no supera el radio")

	telegraph.facing = -1.0
	var mirrored := telegraph.sector_points()
	var mirrored_ok := true
	for point in mirrored.slice(1):
		if point.x > 0.001:
			mirrored_ok = false
			break
	_check(mirrored_ok, "facing -1 refleja el sector hacia la izquierda")
	telegraph.queue_free()
	await get_tree().process_frame


func _test_lifecycle() -> void:
	var def := _definition(TelegraphDefinition.Shape.CIRCLE, Vector2(24, 24))
	def.pulses_with_beat = false
	var telegraph := Telegraph.new()
	telegraph.position = Vector2(5, 5)
	add_child(telegraph)

	_check(not telegraph.is_active(), "empieza inactivo")
	_check(not telegraph.visible, "empieza oculto")
	telegraph.play(def, 0.05)
	_check(telegraph.is_active(), "play activa el aviso")
	_check(telegraph.visible, "play muestra el aviso")
	_check(telegraph.position == Vector2.ZERO, "follow_attacker recoloca el aviso en el atacante")
	_check(is_equal_approx(telegraph.pulse(), 1.0), "sin pulso de beat, pulse() devuelve 1.0")

	await get_tree().process_frame
	telegraph._process(0.1)
	_check(not telegraph.is_active(), "la duración agota el aviso")
	_check(not telegraph.visible, "al agotarse se oculta")
	telegraph.queue_free()
	await get_tree().process_frame


func _definition(shape: TelegraphDefinition.Shape, size: Vector2) -> TelegraphDefinition:
	var def := TelegraphDefinition.new()
	def.shape = shape
	def.size = size
	def.color = Color("#ff5a3c")
	def.arc_degrees = 90.0
	return def


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
