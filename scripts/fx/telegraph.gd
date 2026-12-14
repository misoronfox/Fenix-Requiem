class_name Telegraph
extends Node2D
## Aviso visual previo a un ataque, dibujado desde `TelegraphDefinition`
## (F1-04).
##
## Se coloca como hijo del atacante para heredar su transformación. Cada forma
## respeta `offset`, `size` y `facing`:
## - `ARC` / `CONE`: `size.x` es el radio y `arc_degrees` la apertura.
## - `CIRCLE`: `size.x` es el radio.
## - `RECT`: `size` es ancho × alto, centrado en `offset`.
## - `LINE`: `size` es largo × grosor, extendido hacia `facing` desde `offset`.
##
## El pulso sale de `Conductor.beat_phase()` y no altera el reloj.

var definition: TelegraphDefinition
var facing := 1.0

var _active := false
var _remaining := 0.0


func _ready() -> void:
	z_index = 5
	visible = false
	add_to_group("telegraphs")


## Muestra la definición. `duration <= 0` deja el aviso hasta `stop()`.
func play(def: TelegraphDefinition, duration := -1.0, from_facing := 0.0) -> void:
	definition = def
	facing = signf(from_facing) if not is_zero_approx(from_facing) else facing
	_active = def != null
	_remaining = duration
	visible = _active
	if _active and def.follow_attacker:
		position = Vector2.ZERO
	queue_redraw()


func stop() -> void:
	_active = false
	_remaining = 0.0
	visible = false


## Reorienta el aviso durante la preparación sin reiniciar su duración.
func set_facing(new_facing: float) -> void:
	if is_zero_approx(new_facing):
		return
	facing = signf(new_facing)
	queue_redraw()


func is_active() -> bool:
	return _active


func _process(delta: float) -> void:
	if not _active:
		return
	if _remaining > 0.0:
		_remaining -= delta / maxf(Engine.time_scale, 0.01)
		if _remaining <= 0.0:
			stop()
			return
	queue_redraw()


## Factor 0..1 que late con la música. 1.0 si el aviso no pulsa.
## Con `GameState.reduced_flash` activo atenúa la variación para reducir destellos.
func pulse() -> float:
	if definition == null or not definition.pulses_with_beat:
		return 1.0
	var raw := 1.0 - Conductor.beat_phase()
	if GameState != null and GameState.reduced_flash:
		return lerpf(0.65, 0.85, raw)
	return raw


## Rectángulo orientado de `RECT` y `LINE`.
func shape_rect() -> Rect2:
	if definition == null:
		return Rect2()
	var size := definition.size
	var origin := definition.offset - size * 0.5
	if definition.shape == TelegraphDefinition.Shape.LINE:
		var start_x := definition.offset.x if facing >= 0.0 else definition.offset.x - size.x
		origin = Vector2(start_x, definition.offset.y - size.y * 0.5)
	return Rect2(origin, size)


## Puntos del sector de `ARC`/`CONE`, incluido el centro.
func sector_points(segments := 20) -> PackedVector2Array:
	var points := PackedVector2Array()
	if definition == null:
		return points
	var radius := definition.size.x
	var half := deg_to_rad(definition.arc_degrees) * 0.5
	points.append(definition.offset)
	for index in segments + 1:
		var angle := lerpf(-half, half, float(index) / float(segments))
		var direction := Vector2(cos(angle), sin(angle)) * radius
		direction.x *= signf(facing)
		points.append(definition.offset + direction)
	return points


func _draw() -> void:
	if definition == null:
		return
	var p := pulse()
	var flash_scale := 0.65 if (GameState != null and GameState.reduced_flash) else 1.0
	var fill := Color(definition.color, definition.fill_alpha * (0.4 + 0.6 * p) * flash_scale)
	var outline := Color(definition.color, definition.outline_alpha * (0.55 + 0.45 * p))

	match definition.shape:
		TelegraphDefinition.Shape.ARC:
			_draw_sector(fill, outline, false)
		TelegraphDefinition.Shape.CONE:
			_draw_sector(fill, outline, true)
		TelegraphDefinition.Shape.CIRCLE:
			var center := definition.offset
			var radius := definition.size.x
			draw_circle(center, radius, fill)
			draw_arc(center, radius, 0.0, TAU, 32, outline, 1.5)
			draw_arc(center, radius * 0.5, 0.0, TAU, 24, Color(outline, outline.a * 0.6), 1.0)
		TelegraphDefinition.Shape.RECT:
			var rect := shape_rect()
			draw_rect(rect, fill)
			draw_rect(rect, outline, false, 1.5)
		TelegraphDefinition.Shape.LINE:
			var rect := shape_rect()
			draw_rect(rect, fill)
			draw_rect(rect, outline, false, 1.0)
			var tip_x := rect.end.x if facing >= 0.0 else rect.position.x
			var mid_y := rect.position.y + rect.size.y * 0.5
			var dir := 1.0 if facing >= 0.0 else -1.0
			var head := 6.0
			draw_line(Vector2(tip_x, mid_y), Vector2(tip_x - dir * head, mid_y - head * 0.6), outline, 1.5)
			draw_line(Vector2(tip_x, mid_y), Vector2(tip_x - dir * head, mid_y + head * 0.6), outline, 1.5)


func _draw_sector(fill: Color, outline: Color, strong_edges: bool) -> void:
	var points := sector_points()
	if points.size() < 3:
		return
	draw_colored_polygon(points, fill)
	var radius := definition.size.x
	var center := definition.offset
	var half := deg_to_rad(definition.arc_degrees) * 0.5
	var edge := outline
	if not strong_edges:
		edge.a *= 0.5
	# Arco exterior.
	var arc_start := 0.0 if facing > 0.0 else PI
	draw_arc(center, radius, arc_start - half, arc_start + half, 24, outline, 1.0)
	if strong_edges:
		var left := Vector2(cos(-half), sin(-half)) * radius * Vector2(facing, 1.0)
		var right := Vector2(cos(half), sin(half)) * radius * Vector2(facing, 1.0)
		draw_line(center, center + left, edge, 1.0)
		draw_line(center, center + right, edge, 1.0)
