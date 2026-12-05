extends CharacterBody2D
## Objetivo de prueba con la misma firma de daño que el jugador.

var hp := 100.0
var hits := 0
var last_damage := 0.0


func _ready() -> void:
	collision_layer = CollisionLayers.PLAYER
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 22)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func hit(dmg: float, _from_dir: int, _heavy: bool) -> void:
	hits += 1
	last_damage = dmg
	hp -= dmg
