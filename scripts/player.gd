extends CharacterBody2D
## La Agente: movimiento de plataformas + combate cuerpo a cuerpo al ritmo.

signal died

const SPEED := 110.0
const JUMP_VELOCITY := -330.0
const GRAVITY := 900.0
const ATTACK_RANGE := 28.0
const SLOW_SPEED := 0.6

var facing := 1
var jumps_left := 1
var attack_cd := 0.0
var attack_anim := 0.0
var attack_heavy := false
var attack_grade := 0
var hurt_cd := 0.0
var is_dead := false


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 22)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	add_to_group("player")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	# Gravedad y saltos (el doble salto se desbloquea con un ítem del mapa)
	if is_on_floor():
		jumps_left = 2 if GameState.abilities.double_jump else 1
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, 500.0)
	if Input.is_action_just_pressed("jump") and jumps_left > 0:
		velocity.y = JUMP_VELOCITY
		jumps_left -= 1

	var dir := Input.get_axis("move_left", "move_right")
	velocity.x = dir * SPEED
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1

	# Combate
	attack_cd = maxf(attack_cd - delta, 0.0)
	attack_anim = maxf(attack_anim - delta, 0.0)
	hurt_cd = maxf(hurt_cd - delta, 0.0)
	if attack_cd <= 0.0:
		if Input.is_action_just_pressed("attack"):
			_attack(false)
		elif Input.is_action_just_pressed("heavy"):
			_attack(true)

	# Tempo Lento: ralentiza música y mundo mientras haya energía
	var real_delta := delta / Engine.time_scale
	var slowing := Input.is_action_pressed("slow") and GameState.slow_energy > 0.0
	if slowing:
		GameState.slow_energy = maxf(GameState.slow_energy - real_delta, 0.0)
	else:
		GameState.slow_energy = minf(GameState.slow_energy + real_delta * 0.25, GameState.slow_max)
	Conductor.set_speed(SLOW_SPEED if slowing else 1.0)

	move_and_slide()
	queue_redraw()


func _attack(heavy: bool) -> void:
	var grade: int = Conductor.evaluate(GameState.timing_bonus)
	GameState.register_grade(grade)
	var mult: float = [0.5, 1.0, 1.5][grade]
	var combo_mult := 1.0 + minf(GameState.combo, 20) * 0.05
	var dmg := GameState.damage * mult * combo_mult
	if heavy:
		dmg *= 2.0
		# Golpe pesado acertado en el primer tiempo del compás: remate x1.5 extra
		if grade != Conductor.Grade.MISS and Conductor.nearest_beat() % 4 == 0:
			dmg *= 1.5
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: Vector2 = e.global_position - global_position
		var in_front := signf(d.x) == facing or absf(d.x) < 6.0
		if in_front and absf(d.x) <= ATTACK_RANGE and absf(d.y) < 22.0:
			e.hit(dmg, facing, heavy)
	attack_cd = 0.45 if heavy else 0.2
	attack_anim = 0.14
	attack_heavy = heavy
	attack_grade = grade


func take_damage(amount: int) -> void:
	if hurt_cd > 0.0 or is_dead:
		return
	GameState.damage_player(amount)
	hurt_cd = 0.8
	velocity = Vector2(-facing * 140.0, -150.0)
	if GameState.hp <= 0:
		is_dead = true
		died.emit()


func _draw() -> void:
	var f := float(facing)
	var flash := hurt_cd > 0.0 and int(hurt_cd * 20.0) % 2 == 0
	var body := Color("#f2f2f2") if flash else Color("#15151c")
	# Silueta provisoria: traje negro, camisa blanca, cabello largo y audífonos
	var hair := Color("#0b0a12")
	draw_rect(Rect2(-5, 7, 4, 4), Color("#050508"))
	draw_rect(Rect2(1, 7, 4, 4), Color("#050508"))
	draw_rect(Rect2(-5, -4, 10, 12), body)                        # traje
	draw_rect(Rect2(-1, -4, 2, 5), Color("#e8e8e8"))              # camisa
	draw_rect(Rect2(-4, -11, 8, 7), Color("#d2ae92"))             # rostro
	draw_rect(Rect2(-4, -12, 8, 3), hair)                         # cabello
	draw_rect(Rect2(-f * 4 - (1 if f > 0 else 0), -11, 2, 9 + Conductor.beat_phase()), hair)  # melena
	draw_rect(Rect2(f * 2, -8, 2, 1), Color("#0b0a12"))           # mirada
	draw_rect(Rect2(-f * 3 - 1, -8, 2, 2), Color("#d7263d"))      # audífono (siempre escucha metal)
	if GameState.abilities.double_jump:
		draw_rect(Rect2(-5, 10, 10, 1), Color("#ffd23f"))       # botas tácticas
	# Tajo del ataque, coloreado según la precisión rítmica
	if attack_anim > 0.0:
		var colors := [Color("#7a7a8c"), Color("#f2f2f2"), Color("#ffd23f")]
		var c: Color = colors[attack_grade]
		var reach := ATTACK_RANGE + (6.0 if attack_heavy else 0.0)
		var pts := PackedVector2Array([
			Vector2(f * 6, -10), Vector2(f * reach, -4), Vector2(f * reach, 2), Vector2(f * 6, 6)])
		draw_colored_polygon(pts, Color(c, attack_anim / 0.14))
