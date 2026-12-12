extends Area2D
## Punto de control reutilizable. Al tocarlo avisa al nivel con su posición
## global para que el respawn ocurra ahí. No depende de ninguna escena concreta.

signal activated(respawn_position: Vector2)

@export var one_shot := true

const CollisionLayersScript := preload("res://scripts/combat/collision_layers.gd")

var _used := false
var _pulse := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = CollisionLayersScript.PLAYER
	monitoring = true
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _used or not body.is_in_group("player"):
		return
	_used = one_shot
	var respawn := global_position + Vector2(0, -11)
	activated.emit(respawn)
	GameState.message.emit("Punto de control activado")
	queue_redraw()


func _draw() -> void:
	var pole := Color("#3a2a20")
	var flag := Color("#ffd23f") if _used else Color("#b93328")
	var wave := sin(_pulse * 4.0) * 1.5
	draw_rect(Rect2(-1.5, -26, 3, 26), pole)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1.5, -26),
		Vector2(16, -23 + wave),
		Vector2(1.5, -16),
	]), flag)
	draw_circle(Vector2(0, 0), 2.5, flag)
