extends Area2D
## Pickup genérico reutilizable.
##
## Tipos:
## - `echoes`: suma monedas del submundo a `GameState`.
## - `double_jump`: desbloquea el doble salto de la jugadora.
##
## Cada instancia se autogestiona: detecta al jugador, aplica el efecto y se
## libera. No referencia ninguna escena de nivel.

signal collected(kind: String)

@export_enum("echoes", "double_jump") var kind := "echoes"
@export var amount := 10

const CollisionLayersScript := preload("res://scripts/combat/collision_layers.gd")

var _time := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = CollisionLayersScript.PLAYER
	monitoring = true
	_time = randf() * TAU
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	match kind:
		"double_jump":
			GameState.abilities.double_jump = true
			GameState.message.emit("Doble salto desbloqueado")
		_:
			GameState.add_echoes(amount)
			GameState.message.emit("+%d ecos" % amount)
	collected.emit(kind)
	queue_free()


func _draw() -> void:
	var bob := sin(_time * 3.0) * 2.0
	var color := Color("#4ff0ff") if kind == "double_jump" else Color("#ffd23f")
	draw_circle(Vector2(0, bob), 7.0, Color(color, 0.18))
	draw_circle(Vector2(0, bob), 4.0, color)
	draw_circle(Vector2(-1.2, bob - 1.2), 1.2, Color.WHITE)
