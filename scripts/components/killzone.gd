extends Area2D
## Zona de muerte reutilizable. Detecta al jugador y lo elimina.
##
## Es autocontenida: cualquier mapa puede instanciarla, escalarla y moverla. Si
## el cuerpo detectado implementa `kill()` se usa esa vía (ignora invulnerabilidad
## temporal); si no, se llama a `take_damage(9999)`.

signal player_entered(body: Node)

@export var kill_player := true

const CollisionLayersScript := preload("res://scripts/combat/collision_layers.gd")


func _ready() -> void:
	collision_layer = 0
	collision_mask = CollisionLayersScript.PLAYER | CollisionLayersScript.ENEMY
	monitoring = true
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	# Los enemigos que caen a un foso se retiran sin otorgar recompensas.
	if body.is_in_group("enemies"):
		body.queue_free()
		return
	if not body.is_in_group("player"):
		return
	player_entered.emit(body)
	if not kill_player:
		return
	if body.has_method("kill"):
		body.kill()
	elif body.has_method("take_damage"):
		body.take_damage(9999)
