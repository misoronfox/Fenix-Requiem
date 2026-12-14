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
const GameplaySfxScript := preload("res://scripts/audio/gameplay_sfx.gd")
const TACTICAL_BOOTS_ICON := preload("res://assets/icons/tactical_boots.png")

var _time := 0.0
var _collected := false
var _sfx_player: AudioStreamPlayer


func _ready() -> void:
	collision_layer = 0
	collision_mask = CollisionLayersScript.PLAYER
	monitoring = true
	_time = randf() * TAU
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "PickupSfx"
	_sfx_player.stream = GameplaySfxScript.pickup(kind)
	_sfx_player.volume_db = -3.0
	add_child(_sfx_player)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	# `body_entered` se emite durante el paso de física; cambiar `monitoring`
	# inmediatamente allí genera un error y puede producir un tirón visible.
	set_deferred("monitoring", false)
	var shape := get_node_or_null("Shape") as CollisionShape2D
	if shape != null:
		shape.set_deferred("disabled", true)
	match kind:
		"double_jump":
			GameState.abilities.double_jump = true
			GameState.message.emit("Doble salto desbloqueado")
		_:
			GameState.add_echoes(amount)
			GameState.message.emit("+%d ecos" % amount)
	collected.emit(kind)
	_sfx_player.play()
	queue_redraw()
	await _sfx_player.finished
	queue_free()


func _draw() -> void:
	if _collected:
		return
	var bob := sin(_time * 3.0) * 2.0
	if kind == "double_jump":
		draw_circle(Vector2(0, bob), 10.0, Color("#4ff0ff", 0.14))
		draw_texture_rect(TACTICAL_BOOTS_ICON, Rect2(-9.0, bob - 9.0, 18.0, 18.0), false)
	else:
		var color := Color("#ffd23f")
		draw_circle(Vector2(0, bob), 7.0, Color(color, 0.18))
		draw_circle(Vector2(0, bob), 4.0, color)
		draw_circle(Vector2(-1.2, bob - 1.2), 1.2, Color.WHITE)
