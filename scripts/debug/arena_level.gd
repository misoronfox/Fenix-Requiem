extends Node2D
## Arena plana y reutilizable para probar enemigos sin depender de un nivel.
##
## No contiene IA ni enemigos: solo suelo, paredes, puntos de aparición y
## decoración que pulsa con el beat. El controlador `enemy_arena.gd` decide qué
## enemigos instanciar. Así la arena sobrevive a la migración de `enemy.gd` al
## sistema data-driven de F1.

const TILE := 16
const ARENA_WIDTH := 960.0
const ARENA_HEIGHT := 320.0
const FLOOR_Y := 288.0
const WALL := 16.0

var pulse := 0.0
var spawn_points: Array[Vector2] = [
	Vector2(360, 278),
	Vector2(520, 278),
	Vector2(680, 278),
]


func _ready() -> void:
	add_to_group("debug_arena")
	_build_collisions()
	Conductor.beat.connect(_on_beat)


func player_spawn() -> Vector2:
	return Vector2(120, FLOOR_Y - 11.0)


func arena_size() -> Vector2:
	return Vector2(ARENA_WIDTH, ARENA_HEIGHT)


func floor_y() -> float:
	return FLOOR_Y


func enemy_spawn_points() -> Array[Vector2]:
	return spawn_points


func _build_collisions() -> void:
	_add_static(Rect2(0, FLOOR_Y, ARENA_WIDTH, ARENA_HEIGHT - FLOOR_Y))
	_add_static(Rect2(0, 0, WALL, ARENA_HEIGHT))
	_add_static(Rect2(ARENA_WIDTH - WALL, 0, WALL, ARENA_HEIGHT))
	_add_static(Rect2(0, 0, ARENA_WIDTH, WALL))


func _add_static(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.position + rect.size * 0.5
	body.add_child(collider)
	add_child(body)


func _on_beat(_beat_index: int) -> void:
	pulse = 1.0


func _physics_process(delta: float) -> void:
	if pulse > 0.0:
		pulse = maxf(pulse - delta * 4.0, 0.0)
		queue_redraw()


func _draw() -> void:
	var size := arena_size()
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b0a12"))
	# Cuadrícula tenue para medir distancias y rangos de ataque.
	for x in range(0, int(ARENA_WIDTH), int(TILE * 4)):
		draw_line(Vector2(x, 0), Vector2(x, FLOOR_Y), Color(1, 1, 1, 0.035), 1.0)
	for y in range(0, int(FLOOR_Y), int(TILE * 4)):
		draw_line(Vector2(0, y), Vector2(ARENA_WIDTH, y), Color(1, 1, 1, 0.035), 1.0)
	# Suelo y borde que late con la música.
	draw_rect(Rect2(0, FLOOR_Y, ARENA_WIDTH, ARENA_HEIGHT - FLOOR_Y), Color("#171525"))
	draw_rect(Rect2(0, FLOOR_Y, ARENA_WIDTH, 2), Color("#4ff0ff", 0.35 + pulse * 0.45))
	# Marcadores de aparición.
	for point in spawn_points:
		var glow := 0.25 + pulse * 0.25
		draw_line(point - Vector2(5, 14), point + Vector2(0, -22), Color("#d7263d", glow), 1.0)
		draw_line(point + Vector2(5, 14), point + Vector2(0, -22), Color("#d7263d", glow), 1.0)
	# Zonas de referencia: distancia corta, media y larga.
	for distance in [80.0, 160.0, 240.0]:
		draw_arc(Vector2(120, FLOOR_Y - 11), distance, PI, TAU, 24, Color(1, 1, 1, 0.04), 1.0)
