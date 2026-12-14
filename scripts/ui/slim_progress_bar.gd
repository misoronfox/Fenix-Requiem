class_name SlimProgressBar
extends Control
## Barra dibujada a mano para evitar la altura minima que el tema de Godot
## impone a ProgressBar incluso cuando no muestra porcentaje.

var max_value := 100.0:
	set(new_value):
		max_value = maxf(new_value, 0.001)
		queue_redraw()
var value := 100.0:
	set(new_value):
		value = new_value
		queue_redraw()
var fill_color := Color("#d7263d"):
	set(new_color):
		fill_color = new_color
		queue_redraw()
var background_color := Color("#0b0a12")
var border_color := Color("#302638")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	draw_rect(Rect2(Vector2.ZERO, size), border_color, false, 1.0)
	var ratio := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
	var inner_size := Vector2(maxf(size.x - 2.0, 0.0), maxf(size.y - 2.0, 0.0))
	if ratio > 0.0 and inner_size.y > 0.0:
		draw_rect(Rect2(Vector2.ONE, Vector2(inner_size.x * ratio, inner_size.y)), fill_color)
