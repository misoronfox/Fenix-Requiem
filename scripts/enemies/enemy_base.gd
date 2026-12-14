class_name EnemyBase
extends CharacterBody2D
## Base común de todos los enemigos data-driven (F1-02).
##
## Responsabilidades:
## - Aplicar la `EnemyDefinition` al nacer.
## - Ciclo de vida: HP, knockback, *hit flash*, aturdimiento y muerte.
## - Conectarse a `Conductor.beat` y repartir el pulso a las subclases.
## - Registrarse en los grupos que Coda ya conoce.
## - Dibujar la silueta provisional y la barra de vida.
##
## Lo que NO hace:
## - Decidir qué ataque usar: eso es de cada arquetipo.
## - Ejecutar ataques: `try_start_attack()` lo conecta F1-05.
## - Conocer IDs de enemigos ni recompensas concretas.
##
## Las subclases sobrescriben `_think()`, `_on_beat_tick()`, `_on_ready()`,
## `_on_damaged()`, `_on_death()` y `_draw_body()`.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, remaining: float)
signal died(enemy: EnemyBase)
signal reward_granted(reward: RewardDefinition)
signal attack_started(attack: AttackDefinition)
signal attack_finished(attack: AttackDefinition)

enum State { IDLE, CHASE, ATTACK, STAGGER, DEAD }

const GRAVITY := 900.0
const KNOCKBACK_DECAY := 900.0
const FLASH_TIME := 0.1
const STAGGER_TIME := 0.35
const LIGHT_KNOCKBACK := 130.0
const HEAVY_KNOCKBACK := 260.0
const SpriteActorScript := preload("res://scripts/visuals/sprite_actor.gd")

@export var definition: EnemyDefinition

var hp := 1.0
var max_hp := 1.0
var state := State.IDLE
var facing := -1.0
var beat_index := 0
var flash := 0.0
var knock := 0.0
var move_speed := 45.0
var chase_speed := 60.0
var preferred_range := Vector2.ZERO
var current_attack: AttackDefinition = null

var _stagger_timer := 0.0
var _dead := false
var _runner: AttackBase = null
var _cooldowns := {}
var _sprite = null   # SpriteActor (preload) cuando la definición trae frames
var _spawn_position := Vector2.ZERO


func _ready() -> void:
	add_to_group("enemies")
	_spawn_position = global_position
	_apply_definition()
	_configure_body()
	_setup_sprite()
	Conductor.beat.connect(_on_beat)
	health_changed.emit(hp, max_hp)
	_on_ready()


# --- Ciclo de vida -----------------------------------------------------------


func _apply_definition() -> void:
	if definition == null:
		max_hp = maxf(hp, 1.0)
		hp = max_hp
		push_warning("%s: EnemyBase sin EnemyDefinition" % name)
		return
	max_hp = maxf(definition.max_hp, 1.0)
	hp = max_hp
	move_speed = definition.move_speed
	chase_speed = definition.chase_speed
	preferred_range = definition.preferred_range
	_register_groups(definition)


func _register_groups(def: EnemyDefinition) -> void:
	match def.role:
		EnemyDefinition.Role.BOSS:
			add_to_group("bosses")
		EnemyDefinition.Role.MINIBOSS:
			add_to_group("minibosses")
	if def.has_tag(&"heavy"):
		add_to_group("heavy_enemies")
	if def.has_tag(&"coda_priority"):
		add_to_group("coda_priority")


func _configure_body() -> void:
	collision_layer = CollisionLayers.ENEMY
	collision_mask = CollisionLayers.ENEMY_BODY_MASK
	var size := definition.body_size if definition else Vector2(12, 20)
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := get_node_or_null("BodyShape") as CollisionShape2D
	if collider == null:
		collider = CollisionShape2D.new()
		collider.name = "BodyShape"
		add_child(collider)
	collider.shape = shape
	# Todos los sprites generados usan los pies a y=11 respecto del origen,
	# igual que la protagonista. Alinear allí la base del collider evita que los
	# enemigos altos queden enterrados o los bajos flotando.
	collider.position.y = 11.0 - size.y * 0.5


func _setup_sprite() -> void:
	var profile := definition.visual if definition else null
	if profile == null or profile.sprite_frames == null:
		return
	var sprite = SpriteActorScript.new()
	sprite.name = "Sprite"
	sprite.z_index = 0
	add_child(sprite)
	sprite.setup(profile.sprite_frames, profile.art_faces_right)
	sprite.scale = profile.scale
	sprite.position = profile.sprite_offset
	sprite.set_facing(facing)
	_sprite = sprite


func _on_beat(index: int) -> void:
	beat_index = index
	if state == State.DEAD:
		return
	_on_beat_tick(index)


func _physics_process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	flash = maxf(flash - real_delta, 0.0)

	if state == State.DEAD:
		_apply_gravity(delta)
		move_and_slide()
		_update_animation()
		if _sprite == null:
			queue_redraw()
		return

	# Actualiza la mirada antes de pensar o atacar para que nunca empiece una
	# acción dando la espalda a Fénix, incluso si ella acaba de cruzarlo.
	_face_player()
	_apply_gravity(delta)
	_tick_stagger(delta)
	tick_cooldowns(delta)
	if state == State.ATTACK:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 8.0 * delta)
	elif state != State.STAGGER:
		_think(delta)

	velocity.x += knock
	knock = move_toward(knock, 0.0, KNOCKBACK_DECAY * delta)
	_clamp_velocity()
	move_and_slide()
	_face_player()
	_update_animation()
	# Los sprites animados se actualizan solos. Redibujar cada enemigo completo
	# en cada tick era trabajo innecesario; el placeholder procedural sí lo usa.
	if _sprite == null:
		queue_redraw()


## Mantiene el sprite sincronizado con el estado de gameplay. Las acciones
## (ataque, daño, muerte) se disparan en sus eventos, no aquí, para no reiniciar
## la animación en cada frame.
func _update_animation() -> void:
	if _sprite == null:
		return
	_sprite.set_facing(facing)
	_sprite.set_flash(flash > 0.0)
	if _dead or state == State.ATTACK or state == State.STAGGER:
		return
	if absf(velocity.x) > 4.0:
		_sprite.play_state(&"caminar")
	else:
		_sprite.play_state(&"idle")


func _apply_gravity(delta: float) -> void:
	if is_flying():
		velocity.y = move_toward(velocity.y, 0.0, GRAVITY * 4.0 * delta)
		return
	var scale := definition.gravity_scale if definition else 1.0
	if not is_on_floor():
		velocity.y += GRAVITY * scale * delta


func _tick_stagger(delta: float) -> void:
	if state != State.STAGGER:
		return
	_stagger_timer -= delta / maxf(Engine.time_scale, 0.01)
	if _stagger_timer <= 0.0:
		state = State.IDLE


func _clamp_velocity() -> void:
	# Los arquetipos fijan su velocidad horizontal; el knockback puede sumar.
	velocity.x = clampf(velocity.x, -420.0, 420.0)


# --- Daño y muerte -----------------------------------------------------------


## Firma compatible con `scripts/enemy.gd` para que el kit del jugador no cambie.
func hit(dmg: float, from_dir: int, heavy: bool) -> void:
	if _dead:
		return
	var amount := maxf(dmg, 0.0)
	hp = maxf(hp - amount, 0.0)
	flash = FLASH_TIME
	var resistance := clampf(definition.knockback_resistance if definition else 0.0, 0.0, 0.95)
	knock = from_dir * (HEAVY_KNOCKBACK if heavy else LIGHT_KNOCKBACK) * (1.0 - resistance)

	damaged.emit(amount, hp)
	health_changed.emit(hp, max_hp)
	_on_damaged(amount, heavy)
	_queue_hit_sound()
	queue_redraw()

	if hp <= 0.0:
		die()
	else:
		_play_sprite_once(&"danio", 1.3)
		if can_be_staggered(heavy):
			enter_stagger()


func can_be_staggered(heavy: bool) -> bool:
	if state == State.DEAD:
		return false
	if heavy:
		return true
	if definition == null:
		return true
	return definition.stagger_resistance < 0.5


func enter_stagger() -> void:
	if state == State.DEAD:
		return
	if current_attack != null:
		interrupt_attack()
	state = State.STAGGER
	_stagger_timer = STAGGER_TIME
	velocity.x = 0.0
	_play_sprite_once(&"danio", 1.3)


func die() -> void:
	if _dead:
		return
	_dead = true
	state = State.DEAD
	hp = 0.0
	if _runner != null:
		var runner := _runner
		_runner = null
		runner.cancel()
	current_attack = null
	velocity = Vector2.ZERO
	knock = 0.0
	_grant_rewards()
	died.emit(self)
	_on_death()
	var death_delay := 0.0
	if _sprite != null and _sprite.has_anim(&"muerte"):
		death_delay = _sprite.play_action(&"muerte", 1.0)
	if death_delay > 0.0:
		_free_after_death(death_delay + 0.1)
	else:
		queue_free()


## Espera a que termine la animación de muerte antes de liberar el nodo. El
## `await` se cancela solo si el nodo ya fue liberado externamente.
func _free_after_death(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_inside_tree():
		queue_free()


func is_dead() -> bool:
	return _dead


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	health_changed.emit(hp, max_hp)
	queue_redraw()


## Restaura el mismo nodo para un nuevo intento desde checkpoint.
func reset_for_retry() -> void:
	interrupt_attack()
	_dead = false
	state = State.IDLE
	hp = max_hp
	flash = 0.0
	knock = 0.0
	_stagger_timer = 0.0
	_cooldowns.clear()
	velocity = Vector2.ZERO
	global_position = _spawn_position
	if _sprite != null:
		_sprite.release()
		_sprite.set_flash(false)
		_sprite.play_state(&"idle", true)
	health_changed.emit(hp, max_hp)
	queue_redraw()


# --- Preguntas útiles para arquetipos ---------------------------------------


func get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## Mantiene la mirada sobre Fénix incluso durante ataques y aturdimientos. El
## movimiento o una carga ya iniciada conservan su trayectoria, pero el sprite
## vuelve la cara de inmediato si la jugadora cruza detrás del enemigo.
func _face_player() -> void:
	var player := get_player()
	if player == null:
		return
	var horizontal := player.global_position.x - global_position.x
	if absf(horizontal) > 1.0:
		var new_facing := signf(horizontal)
		if not is_equal_approx(new_facing, facing):
			facing = new_facing
			if _sprite != null:
				_sprite.set_facing(facing)
			else:
				queue_redraw()


func distance_to_player() -> float:
	var player := get_player()
	if player == null:
		return INF
	return global_position.distance_to(player.global_position)


func is_flying() -> bool:
	return definition != null and definition.hover_height > 0.0


func attacks_in_range(distance: float) -> Array[AttackDefinition]:
	var result: Array[AttackDefinition] = []
	if definition == null:
		return result
	for attack in definition.attacks:
		if attack and attack.is_in_range(distance):
			result.append(attack)
	return result


## Elige un ataque por rango, cooldown y peso. `rng` permite pruebas deterministas.
func pick_attack(distance: float, rng: RandomNumberGenerator = null) -> AttackDefinition:
	var candidates: Array[AttackDefinition] = []
	for attack in attacks_in_range(distance):
		if is_attack_ready(attack):
			candidates.append(attack)
	if candidates.is_empty():
		return null
	var total := 0.0
	for attack in candidates:
		total += maxf(attack.weight, 0.0)
	if total <= 0.0:
		return candidates[0]
	var roll := (rng.randf() if rng else randf()) * total
	for attack in candidates:
		roll -= maxf(attack.weight, 0.0)
		if roll <= 0.0:
			return attack
	return candidates[candidates.size() - 1]


func is_attack_ready(attack: AttackDefinition) -> bool:
	if attack == null:
		return false
	return float(_cooldowns.get(_attack_key(attack), 0.0)) <= 0.0


## Tiempo restante de cooldown para el ataque (0 si está listo).
func cooldown_left(attack: AttackDefinition) -> float:
	if attack == null:
		return 0.0
	return float(_cooldowns.get(_attack_key(attack), 0.0))


func mark_attack_used(attack: AttackDefinition) -> void:
	if attack == null:
		return
	_cooldowns[_attack_key(attack)] = maxf(attack.cooldown_beats, 0.0) * Conductor.sec_per_beat


## Público para pruebas y para el runner; no lo llama el juego directamente.
func tick_cooldowns(delta: float) -> void:
	for key in _cooldowns.keys():
		_cooldowns[key] = maxf(float(_cooldowns[key]) - delta, 0.0)


func _attack_key(attack: AttackDefinition) -> String:
	if attack.id != &"":
		return String(attack.id)
	return "__anon_%d" % attack.get_instance_id()


## Arranca el runner del ataque. Devuelve `false` si no hay runner disponible o
## el enemigo está aturdido, muerto o ya atacando.
func try_start_attack(attack: AttackDefinition) -> bool:
	if attack == null or state == State.DEAD or state == State.STAGGER or state == State.ATTACK:
		return false
	if not is_attack_ready(attack):
		return false
	var runner := _create_runner(attack)
	if runner == null:
		return false
	runner.definition = attack
	_configure_runner(runner)
	add_child(runner)
	if not runner.execute(self, get_player()):
		runner.queue_free()
		return false
	_runner = runner
	runner.finished.connect(_on_attack_finished)
	runner.hit_landed.connect(_on_attack_landed)
	current_attack = attack
	state = State.ATTACK
	mark_attack_used(attack)
	_play_sprite_once(&"ataque", 1.0, attack.total_beats() * Conductor.sec_per_beat)
	attack_started.emit(attack)
	return true


func _create_runner(attack: AttackDefinition) -> AttackBase:
	return AttackFactory.create(attack)


## Gancho para que jefes/fases ajusten el runner antes de ejecutarlo.
func _configure_runner(_runner: AttackBase) -> void:
	pass


func _on_attack_finished(runner: AttackBase) -> void:
	if runner != _runner:
		return
	_runner = null
	if current_attack != null:
		attack_finished.emit(current_attack)
	current_attack = null
	if state == State.ATTACK:
		state = State.CHASE


func attack_runner() -> AttackBase:
	return _runner


func _on_attack_landed(target_node: Node, damage: float) -> void:
	_on_attack_hit(target_node, damage)


## Gancho para VFX/sonido por enemigo cuando un ataque impacta.
func _on_attack_hit(_target: Node, _damage: float) -> void:
	pass


## Marca al enemigo como consciente del jugador. Los arquetipos lo llaman al
## empezar su `_think()`.
func _notice_player() -> void:
	if state == State.IDLE:
		state = State.CHASE


## Filtra por rango, elige por peso e intenta arrancar el ataque.
func _try_pick_attack(distance: float) -> bool:
	if state == State.DEAD or state == State.STAGGER or state == State.ATTACK:
		return false
	var attack := pick_attack(distance)
	if attack and try_start_attack(attack):
		return true
	return false


func fail_attack() -> void:
	if current_attack != null:
		attack_finished.emit(current_attack)
		current_attack = null
	if state == State.ATTACK:
		state = State.CHASE


## Cancela el runner en curso (aturdimiento, muerte o interrupción).
func interrupt_attack() -> void:
	if _runner != null:
		var runner := _runner
		_runner = null
		runner.cancel()
	fail_attack()


func state_label() -> String:
	match state:
		State.IDLE:
			return "IDLE"
		State.CHASE:
			return "CHASE"
		State.ATTACK:
			return "ATTACK"
		State.STAGGER:
			return "STAGGER"
		_:
			return "DEAD"


# --- Ganchos para arquetipos ------------------------------------------------


func _on_ready() -> void:
	pass


func _think(_delta: float) -> void:
	pass


func _on_beat_tick(_index: int) -> void:
	pass


func _on_damaged(_amount: float, _heavy: bool) -> void:
	pass


func _on_death() -> void:
	pass


func _queue_hit_sound() -> void:
	pass


## Reproduce una animación one-shot si hay sprites. `gameplay_duration` permite
## acelerar/ralentizar el arte para que dure lo mismo que el ataque real.
func _play_sprite_once(anim: StringName, speed := 1.0, gameplay_duration := 0.0) -> void:
	if _sprite == null or not _sprite.has_anim(anim):
		return
	var resolved := speed
	if gameplay_duration > 0.0:
		resolved = _sprite.animation_length(anim) / gameplay_duration
		resolved = clampf(resolved, 0.55, 2.6)
	_sprite.play_action(anim, resolved)


# --- Recompensas -------------------------------------------------------------


func _grant_rewards() -> void:
	var reward := definition.reward if definition else null
	if reward == null:
		var echoes := definition.echo_reward if definition else 0
		if echoes > 0:
			GameState.add_echoes(echoes)
		return
	if RewardService.grant(reward, get_player()):
		reward_granted.emit(reward)


# --- Dibujo ------------------------------------------------------------------


func _draw() -> void:
	if _sprite == null:
		_draw_body()
	_draw_health_bar()


func _draw_body() -> void:
	var profile := definition.visual if definition else null
	var body := profile.primary_color if profile else Color("#22222c")
	var accent := profile.accent_color if profile else Color("#d7263d")
	var color := Color.WHITE if flash > 0.0 else body
	var size := definition.body_size if definition else Vector2(12, 20)
	var half := size * 0.5
	var silhouette: StringName = profile.silhouette if profile else &"humanoid"

	match silhouette:
		&"beast":
			draw_rect(Rect2(-half.x, -half.y, size.x, size.y), color)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-half.x, -half.y),
				Vector2(-half.x - 5.0, -half.y - 4.0),
				Vector2(-half.x + 2.0, -half.y - 2.0),
			]), accent)
		&"floating":
			draw_circle(Vector2(0, -size.y * 0.25), half.x, color)
			draw_rect(Rect2(-2, half.y - 6.0, 4, 6), accent)
		&"giant":
			draw_rect(Rect2(-half.x, -half.y, size.x, size.y), color)
			draw_rect(Rect2(-half.x - 3.0, -half.y + 2.0, 3, size.y * 0.6), color)
			draw_rect(Rect2(half.x, -half.y + 2.0, 3, size.y * 0.6), color)
		&"spectral":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-half.x, half.y),
				Vector2(-half.x, -half.y),
				Vector2(half.x, -half.y),
				Vector2(half.x, half.y),
				Vector2(0, half.y - 5.0),
			]), Color(color, 0.75))
		&"boss":
			draw_rect(Rect2(-half.x, -half.y, size.x, size.y), color)
			draw_rect(Rect2(-half.x - 4.0, -half.y - 4.0, 4, 4), accent)
			draw_rect(Rect2(half.x, -half.y - 4.0, 4, 4), accent)
		_:
			draw_rect(Rect2(-half.x, -half.y, size.x, size.y), color)

	# Ojos / brillo de amenaza.
	var eye_y := -half.y + minf(size.y * 0.3, 6.0)
	draw_rect(Rect2(facing * 1.0 - 1.0, eye_y, 2, 2), accent)


func _draw_health_bar() -> void:
	var size := definition.body_size if definition else Vector2(12, 20)
	var width := maxf(size.x + 4.0, 16.0)
	var top := -size.y * 0.5 - 6.0
	if _sprite != null and _sprite.visual_height() > 0.0:
		top = -_sprite.visual_height() * 0.5 - 6.0
	draw_rect(Rect2(-width * 0.5, top, width, 2), Color("#2b2b2b"))
	var ratio := clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 0.0
	var fill := Color("#d7263d")
	if definition and definition.role != EnemyDefinition.Role.COMMON:
		fill = Color("#ffb02e")
	draw_rect(Rect2(-width * 0.5, top, width * ratio, 2), fill)
