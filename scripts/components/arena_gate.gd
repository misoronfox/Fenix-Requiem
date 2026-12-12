extends StaticBody2D
## Compuerta de arena autocontenida.
##
## Se construye en tiempo de ejecución (forma + barras dibujadas) para que el
## diseñador solo tenga que moverla y ajustar `gate_size`. Empieza abierta y sin
## colisión; `close()` la sella durante la pelea y `open()` libera la salida.

const CollisionLayersScript := preload("res://scripts/combat/collision_layers.gd")

@export var gate_size := Vector2(32, 320)
@export var bar_color := Color("#d7263d")
@export var energy_color := Color("#4ff0ff")

var _shape: CollisionShape2D
var _closed := false
var _pulse := 0.0


func _ready() -> void:
	collision_layer = CollisionLayersScript.WORLD
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.name = "GateShape"
	var rect := RectangleShape2D.new()
	rect.size = gate_size
	_shape.shape = rect
	add_child(_shape)
	_shape.disabled = true
	visible = false


func _process(delta: float) -> void:
	if not _closed:
		return
	_pulse += delta
	queue_redraw()


func close() -> void:
	_closed = true
	visible = true
	if _shape != null:
		_shape.set_deferred("disabled", false)
	queue_redraw()


func open() -> void:
	_closed = false
	visible = false
	if _shape != null:
		_shape.set_deferred("disabled", true)


func is_closed() -> bool:
	return _closed


func _draw() -> void:
	if not _closed:
		return
	var half := gate_size * 0.5
	var glow := 0.45 + sin(_pulse * 5.0) * 0.2
	draw_rect(Rect2(-half, gate_size), Color(bar_color, 0.12))
	for x in range(int(-half.x) + 4, int(half.x), 8):
		draw_rect(Rect2(x, -half.y, 2, gate_size.y), Color(bar_color, 0.85))
	for y in range(int(-half.y) + 8, int(half.y), 16):
		draw_rect(Rect2(-half.x, y, gate_size.x, 1), Color(energy_color, glow))
	draw_rect(Rect2(-half.x, -half.y, gate_size.x, 2), energy_color)
	draw_rect(Rect2(-half.x, half.y - 2, gate_size.x, 2), energy_color)
