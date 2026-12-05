extends CharacterBody2D
## Asesino del clan Kurogane (yakuza entrenado como ninja): patrulla y ataca SIEMPRE siguiendo el pulso:
## se prepara en un tiempo par y golpea en el tiempo siguiente (telegrafiado).

enum State { PATROL, WINDUP, RECOVER }

const GRAVITY := 900.0
const PATROL_SPEED := 35.0
const CHASE_SPEED := 55.0
const DAMAGE := 15
const ECHOES := 15

var hp := 45.0
var max_hp := 45.0
var state := State.PATROL
var dir := -1.0
var home_x := 0.0
var windup_beat := 0
var knock := 0.0
var flash := 0.0


func _ready() -> void:
	collision_layer = CollisionLayers.ENEMY
	collision_mask = CollisionLayers.ENEMY_BODY_MASK
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	add_to_group("enemies")
	home_x = position.x
	Conductor.beat.connect(_on_beat)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	var p := _player()
	match state:
		State.PATROL:
			if p and absf(p.global_position.x - global_position.x) < 90.0 and absf(p.global_position.y - global_position.y) < 30.0:
				dir = signf(p.global_position.x - global_position.x)
				velocity.x = dir * CHASE_SPEED
				if absf(p.global_position.x - global_position.x) < 18.0:
					velocity.x = 0.0
			else:
				if absf(position.x - home_x) > 48.0:
					dir = -signf(position.x - home_x)
				if is_on_wall():
					dir = -dir
				velocity.x = dir * PATROL_SPEED
		_:
			velocity.x = 0.0
	velocity.x += knock
	knock = move_toward(knock, 0.0, 900.0 * delta)
	flash = maxf(flash - delta, 0.0)
	move_and_slide()
	queue_redraw()


func _on_beat(b: int) -> void:
	var p := _player()
	if p == null:
		return
	var dist := global_position.distance_to(p.global_position)
	match state:
		State.PATROL:
			if dist < 34.0 and b % 2 == 0:
				state = State.WINDUP
				windup_beat = b
		State.WINDUP:
			if b >= windup_beat + 1:
				if dist < 36.0 and p.has_method("take_damage"):
					p.take_damage(DAMAGE)
				state = State.RECOVER
		State.RECOVER:
			if b >= windup_beat + 3:
				state = State.PATROL


func hit(dmg: float, from_dir: int, heavy: bool) -> void:
	hp -= dmg
	flash = 0.1
	knock = from_dir * (260.0 if heavy else 130.0)
	if heavy and state == State.WINDUP:
		state = State.RECOVER   # un golpe pesado interrumpe su ataque
		windup_beat = Conductor.beat_index
	if hp <= 0.0:
		GameState.add_echoes(ECHOES)
		queue_free()


func _draw() -> void:
	var f := dir
	var base := Color("#f2f2f2") if flash else Color("#22222c")
	var glow := state == State.WINDUP
	if is_in_group("coda_priority"):
		var marker_pulse := 1.0 - Conductor.beat_phase()
		draw_colored_polygon(PackedVector2Array([
			Vector2(-4, -27 - marker_pulse * 2.0),
			Vector2(4, -27 - marker_pulse * 2.0),
			Vector2(0, -21 - marker_pulse * 2.0),
		]), Color("#4ff0ff", 0.65 + marker_pulse * 0.35))
	draw_rect(Rect2(-6, -2, 12, 12), base)                        # traje oscuro
	draw_rect(Rect2(-1, -2, 2, 4), Color("#c0c0c8"))              # camisa
	draw_rect(Rect2(-5, -10, 10, 8), Color("#0e0e14"))            # máscara ninja
	draw_rect(Rect2(-4, -7, 8, 2), Color("#d2ae92"))              # franja de los ojos
	draw_rect(Rect2(f * 2 - 1, -7, 2, 2), Color("#ff3b3b") if glow else Color("#0e0e14"))
	draw_rect(Rect2(f * 6, -6 if glow else 0, 2, 10 if glow else 8), Color("#b8c4d0"))  # tantō
	if glow:
		# Telegrafía: "!" que late con el pulso
		var a := 1.0 - Conductor.beat_phase()
		draw_rect(Rect2(-1, -22, 2, 6), Color(1, 0.2, 0.2, a))
		draw_rect(Rect2(-1, -15, 2, 2), Color(1, 0.2, 0.2, a))
	# Barra de vida
	draw_rect(Rect2(-8, -14, 16, 2), Color("#2b2b2b"))
	draw_rect(Rect2(-8, -14, 16.0 * maxf(hp, 0.0) / max_hp, 2), Color("#d7263d"))
