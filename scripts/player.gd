extends CharacterBody2D
## Agente Fenix: kit definido en el documento de diseno.
##
## INTEGRACION
## - Arremetida Ritmica (J/Z): combo corto de tres golpes. GOOD y PERFECT
##   mantienen una cadencia mas rapida, aumentan el dano y cargan habilidades.
## - Emboscada Ignea (Q): avance corto, salto y patada con dano y knockback.
##   `upgrade_ember_dash()` aplica la futura mejora de Botas con Propulsores.
## - Detonacion Fenix (E): ataque radial. Empieza bloqueada y se habilita con
##   `unlock_detonation()` cuando muera el primer minijefe.
## - Fenix Ascendente (R): ultimate base que alcanza a los enemigos en pantalla.
## - Tras 3 segundos inmovil, el placeholder baila al pulso de la cancion.
## - `unlock_progression_reward(id)` conecta todas las recompensas por acto:
##   tactical_headphones, propulsor_boots, reinforced_suit, resonant_dagger,
##   fireproof_bracers y phoenix_overload.
##
## El mapa actual no necesita cambios. Los jefes futuros solo deben llamar las
## APIs anteriores. El dibujo procedural es un placeholder reemplazable por
## sprites definitivos sin modificar este controlador.

signal died
signal combat_resources_changed
signal ability_unlocked(ability: String)

const RUN_SPEED := 120.0
const GROUND_ACCEL := 1100.0
const AIR_ACCEL := 720.0
const GROUND_FRICTION := 1400.0
## Sin las Botas Tácticas, Fénix usa un salto deliberadamente más bajo.
## Al recogerlas recupera la altura estándar y obtiene un segundo impulso.
const BASE_JUMP_VELOCITY := -285.0
const BOOTS_JUMP_VELOCITY := -330.0
const DOUBLE_JUMP_VELOCITY := -310.0
const GRAVITY := 900.0
const MAX_FALL_SPEED := 500.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const ATTACK_SFX_OFFSETS := [0.10, 0.78, 1.55]
const ATTACK_SFX_DURATIONS := [0.32, 0.34, 0.42]
const ATTACK_RANGE := 30.0
const SLOW_SPEED := 0.6
const DASH_SPEED := 255.0
const DASH_DURATION := 0.22
const DETONATION_RADIUS := 72.0
const DETONATION_MAX := 100.0
const ULTIMATE_MAX := 100.0
const DANCE_DELAY := 3.0
const DAGGER_SHEATHE_DELAY := 10.0
const MAX_ADRENALINE_LEVEL := 4
const RESIDUAL_SPARK_DURATION := 1.8
const FRAMES_PATH := "res://animations/player_frames.tres"
const SpriteActorScript := preload("res://scripts/visuals/sprite_actor.gd")
const SFX_PATHS := {
	"prep_desenfunde": "res://assets/audio/player/prep_desenfunde.wav",
	"ataque_daga_2": "res://assets/audio/player/ataque_daga_2.wav",
	"ataque_daga_3": "res://assets/audio/player/ataque_daga_3.wav",
	"emboscada_ignea": "res://assets/audio/player/emboscada_ignea.wav",
	"dano_recibido": "res://assets/audio/player/dano_recibido.wav",
	"detonacion_fenix": "res://assets/audio/player/detonacion_fenix.wav",
	"fenix_ascendente": "res://assets/audio/player/fenix_ascendente.wav",
}

var facing := 1
var jumps_left := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var was_on_floor := false
var attack_cd := 0.0
var attack_anim := 0.0
var attack_grade := Conductor.Grade.MISS
var combo_step := 0
var combo_window := 0.0
var hurt_cd := 0.0
var action_lock := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_hits: Dictionary = {}
var detonation_charge := 0.0
var ultimate_charge := 0.0
var detonation_fx := 0.0
var ultimate_fx := 0.0
var idle_time := 0.0
var is_dancing := false
var anim_time := 0.0
var is_dead := false
var _detonation_ready_announced := false
var _ultimate_ready_announced := false
var residual_sparks: Array[Dictionary] = []
var status_speed_scale := 1.0
var status_pull := Vector2.ZERO
var status_disoriented := false
var sfx_player: AudioStreamPlayer
var weapon_sfx_player: AudioStreamPlayer
var player_sfx: Dictionary = {}
var combat_sfx_time_left := 0.0
var weapon_sfx_time_left := 0.0
var dagger_drawn := false
var dagger_idle_time := 0.0
var _sprite = null   # SpriteActor (preload) con las animaciones de Fénix
var _move_transition := &""
var _move_transition_left := 0.0
var _hurt_flash := 0.0
var _was_moving := false
var _was_running := false
var is_blocking := false
var _block_flash := 0.0


func _ready() -> void:
	collision_layer = CollisionLayers.PLAYER
	collision_mask = CollisionLayers.PLAYER_BODY_MASK
	# La silueta FX de la jugadora se dibuja en este nodo (z=1) y el sprite va
	# un nivel por debajo, así los efectos de habilidad quedan por delante.
	z_index = 1
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "PlayerSFX"
	sfx_player.volume_db = -3.0
	add_child(sfx_player)
	weapon_sfx_player = AudioStreamPlayer.new()
	weapon_sfx_player.name = "WeaponSFX"
	weapon_sfx_player.volume_db = -4.0
	add_child(weapon_sfx_player)
	for sfx_name in SFX_PATHS:
		player_sfx[sfx_name] = load(SFX_PATHS[sfx_name])
	player_sfx["bloqueo"] = _build_block_sfx()
	_setup_collision()
	_setup_sprite()
	add_to_group("player")


## Solo añade el collider de gameplay si la escena no trae uno propio. Evita la
## duplicación de formas que existía entre `assets/player.tscn` y el script.
func _setup_collision() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 22)
	var col := CollisionShape2D.new()
	col.name = "BodyShape"
	col.shape = shape
	add_child(col)


## Carga el set de animaciones. Si la escena ya trae el nodo `Sprite` (con
## `sprite_frames` asignado) solo lo enlaza; si no, lo crea en tiempo de
## ejecución para que las pruebas y los prototipos que instancian el script
## directamente también tengan animaciones.
func _setup_sprite() -> void:
	_sprite = get_node_or_null("Sprite")
	if _sprite == null and ResourceLoader.exists(FRAMES_PATH):
		var frames := load(FRAMES_PATH) as SpriteFrames
		if frames != null:
			_sprite = SpriteActorScript.new()
			_sprite.name = "Sprite"
			_sprite.z_index = -1
			add_child(_sprite)
			_sprite.setup(frames, true)
	if _sprite != null:
		_sprite.set_facing(facing)
		_sprite.play_state(&"idle")


func _physics_process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	anim_time += real_delta
	_update_timers(delta, real_delta)
	_process_residual_sparks(real_delta)
	if is_dead:
		_apply_gravity(delta)
		move_and_slide()
		_update_animation(real_delta)
		queue_redraw()
		return

	_update_tempo(real_delta)
	_update_block_state()
	_update_jump_state(delta)
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	if dash_timer > 0.0:
		_process_ember_dash()
	elif is_blocking:
		_process_blocking(delta)
	else:
		_process_movement(delta)
		_process_combat_input()

	if status_pull.length_squared() > 0.0:
		global_position += status_pull * delta
	move_and_slide()
	_update_idle_dance(delta)
	_update_animation(real_delta)
	queue_redraw()


func _update_timers(delta: float, real_delta: float) -> void:
	attack_cd = maxf(attack_cd - delta, 0.0)
	attack_anim = maxf(attack_anim - delta, 0.0)
	combo_window = maxf(combo_window - delta, 0.0)
	hurt_cd = maxf(hurt_cd - delta, 0.0)
	action_lock = maxf(action_lock - delta, 0.0)
	dash_timer = maxf(dash_timer - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - real_delta, 0.0)
	detonation_fx = maxf(detonation_fx - real_delta, 0.0)
	ultimate_fx = maxf(ultimate_fx - real_delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - real_delta, 0.0)
	_block_flash = maxf(_block_flash - real_delta, 0.0)
	_move_transition_left = maxf(_move_transition_left - real_delta, 0.0)
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	if combat_sfx_time_left > 0.0:
		combat_sfx_time_left = maxf(combat_sfx_time_left - real_delta, 0.0)
		if combat_sfx_time_left <= 0.0 and sfx_player != null:
			sfx_player.stop()
	if weapon_sfx_time_left > 0.0:
		weapon_sfx_time_left = maxf(weapon_sfx_time_left - real_delta, 0.0)
		if weapon_sfx_time_left <= 0.0 and weapon_sfx_player != null:
			weapon_sfx_player.stop()
	if combo_window <= 0.0 and attack_anim <= 0.0:
		combo_step = 0
	if dagger_drawn:
		dagger_idle_time += real_delta
		if dagger_idle_time >= DAGGER_SHEATHE_DELAY and attack_anim <= 0.0:
			dagger_drawn = false
			dagger_idle_time = 0.0
			_play_weapon_sfx(player_sfx.prep_desenfunde)


func _update_tempo(real_delta: float) -> void:
	var slowing := Input.is_action_pressed("slow") and GameState.slow_energy > 0.0 and action_lock <= 0.0
	if slowing:
		GameState.slow_energy = maxf(GameState.slow_energy - real_delta, 0.0)
	else:
		GameState.slow_energy = minf(GameState.slow_energy + real_delta * 0.25, GameState.slow_max)
	Conductor.set_speed(SLOW_SPEED if slowing else _dynamic_music_speed())


func _dynamic_music_speed() -> float:
	if not GameState.abilities.tactical_headphones:
		return 1.0
	return 1.0 + GameState.adrenaline_level() * 0.025


func _process_movement(delta: float) -> void:
	if not is_on_floor():
		_apply_gravity(delta)

	var direction := 0.0 if action_lock > 0.0 else Input.get_axis("move_left", "move_right")
	if status_disoriented and direction != 0.0:
		direction = -direction
	var speed := RUN_SPEED * status_speed_scale
	var acceleration := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
	elif is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, AIR_ACCEL * 0.18 * delta)
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1
		if is_on_floor():
			_check_move_transition(absf(velocity.x))
	else:
		_was_moving = false
		_was_running = false
	if action_lock <= 0.0:
		_consume_jump_buffer()
	_apply_jump_cut()


## Conserva el salto tolerante de la movilidad fluida anterior: permite saltar
## unas décimas después de abandonar un borde y recuerda pulsaciones tempranas.
func _update_jump_state(delta: float) -> void:
	var grounded := is_on_floor()
	if grounded:
		coyote_timer = COYOTE_TIME
		jumps_left = 2 if GameState.abilities.double_jump else 1
	else:
		if was_on_floor:
			jumps_left = 1 if GameState.abilities.double_jump else 0
		coyote_timer = maxf(coyote_timer - delta, 0.0)
	was_on_floor = grounded


func _consume_jump_buffer() -> void:
	if jump_buffer_timer <= 0.0:
		return
	var has_boots := bool(GameState.abilities.double_jump)
	var can_ground_jump := is_on_floor() or coyote_timer > 0.0
	if can_ground_jump:
		velocity.y = BOOTS_JUMP_VELOCITY if has_boots else BASE_JUMP_VELOCITY
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		jumps_left = 1 if has_boots else 0
	elif has_boots and jumps_left > 0:
		velocity.y = DOUBLE_JUMP_VELOCITY
		jump_buffer_timer = 0.0
		jumps_left -= 1
		GameState.message.emit("Impulso de las Botas Tácticas")


func _apply_jump_cut() -> void:
	if Input.is_action_just_released("jump") and velocity.y < -100.0:
		velocity.y *= 0.5


func _update_block_state() -> void:
	var can_block := (
		not is_dead
		and is_on_floor()
		and action_lock <= 0.0
		and dash_timer <= 0.0
		and attack_anim <= 0.0
		and detonation_fx <= 0.0
		and ultimate_fx <= 0.0
	)
	is_blocking = can_block and Input.is_action_pressed("block")


func _process_blocking(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
	idle_time = 0.0
	is_dancing = false


## Detecta el inicio del movimiento y el cruce al umbral de carrera para
## reproducir `arranque` y `acelera` como transiciones breves.
func _check_move_transition(speed_now: float) -> void:
	var moving_now := speed_now > 20.0
	var running_now := speed_now >= RUN_SPEED * 0.62
	if moving_now and not _was_moving and _move_transition_left <= 0.0:
		_start_move_transition(&"arranque", 2.2)
	elif running_now and not _was_running and _move_transition_left <= 0.0:
		_start_move_transition(&"acelera", 1.8)
	_was_moving = moving_now
	_was_running = running_now


func _start_move_transition(anim: StringName, speed: float) -> void:
	if _sprite == null or _sprite.is_locked() or not _sprite.has_anim(anim):
		return
	_move_transition = anim
	_move_transition_left = minf(_sprite.animation_length(anim) / speed, 0.4)


func _apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)


func _process_combat_input() -> void:
	if action_lock > 0.0:
		return
	if Input.is_action_just_pressed("attack") and attack_cd <= 0.0:
		_start_rhythmic_attack()
	elif Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		_start_ember_dash()
	elif Input.is_action_just_pressed("detonation"):
		_try_detonation()
	elif Input.is_action_just_pressed("ultimate"):
		_try_phoenix_rising()


## Arremetida Ritmica: combo de tres golpes alimentado por el beat.
func _start_rhythmic_attack() -> void:
	combo_step = combo_step % 3 + 1 if combo_window > 0.0 else 1
	if not dagger_drawn:
		dagger_drawn = true
		_play_weapon_sfx(player_sfx.prep_desenfunde)
	dagger_idle_time = 0.0
	_play_attack_sfx(combo_step)
	attack_grade = Conductor.evaluate(GameState.timing_bonus)
	GameState.register_grade(attack_grade)
	var rhythm_multiplier: float = [0.65, 1.0, 1.5][attack_grade]
	var step_multiplier: float = [1.0, 1.12, 1.35][combo_step - 1]
	var combo_multiplier := 1.0 + minf(GameState.combo, 20) * 0.04
	var damage := GameState.damage * rhythm_multiplier * step_multiplier * combo_multiplier * _progression_damage_multiplier()
	var hits := _hit_enemies_in_front(ATTACK_RANGE + combo_step * 2.0, damage, combo_step == 3)
	if GameState.abilities.resonant_dagger and attack_grade != Conductor.Grade.MISS:
		hits += _resonant_dagger_wave(damage * 0.45)
	if hits > 0:
		_gain_combat_charge(hits, attack_grade)
		if GameState.abilities.phoenix_overload and GameState.is_max_adrenaline():
			_spawn_residual_spark(global_position + Vector2(facing * 22.0, 0))
	if (
		GameState.abilities.phoenix_overload
		and GameState.is_max_adrenaline()
		and combo_step == 3
		and attack_grade == Conductor.Grade.PERFECT
	):
		_coda_support_pulse()
	# Coda estabiliza el flujo cuando los Audifonos Tacticos estan mejorados.
	combo_window = 0.58 + (GameState.adrenaline_level() * 0.045 if GameState.abilities.tactical_headphones else 0.0)
	attack_cd = [0.24, 0.17, 0.12][attack_grade]
	attack_anim = 0.16
	action_lock = minf(attack_cd, 0.13)
	_play_action(StringName("golpe%d" % combo_step), 2.4)


func _progression_damage_multiplier() -> float:
	var multiplier := 1.0
	if GameState.abilities.tactical_headphones:
		multiplier += GameState.adrenaline_level() * 0.05
	if GameState.abilities.resonant_dagger:
		multiplier += 0.25
	return multiplier


## Emboscada Ignea: dash ofensivo corto; la mejora futura extiende el recorrido.
func _start_ember_dash() -> void:
	_play_player_sfx(player_sfx.emboscada_ignea, 0.0, 0.65)
	attack_grade = Conductor.evaluate(GameState.timing_bonus)
	GameState.register_grade(attack_grade)
	dash_timer = 0.34 if GameState.abilities.propulsor_boots else DASH_DURATION
	dash_cooldown = 0.65
	action_lock = dash_timer
	dash_hits.clear()
	velocity.y = minf(velocity.y, -125.0)
	_play_action(&"emboscada", 2.2)
	GameState.message.emit("EMBOSCADA IGNEA")


func _process_ember_dash() -> void:
	var speed := 355.0 if GameState.abilities.propulsor_boots else DASH_SPEED
	velocity.x = facing * speed
	velocity.y = minf(velocity.y, 70.0)
	var damage_multiplier := 1.65 if GameState.abilities.propulsor_boots else 1.25
	var rhythm_multiplier: float = [0.8, 1.0, 1.35][attack_grade]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or dash_hits.has(enemy):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		if absf(offset.x) <= 24.0 and absf(offset.y) <= 24.0:
			dash_hits[enemy] = true
			enemy.hit(GameState.damage * damage_multiplier * rhythm_multiplier, facing, true)
			_gain_combat_charge(1, attack_grade)


func _try_detonation() -> void:
	if not GameState.abilities.detonation:
		GameState.message.emit("Coda: Detonacion Fenix aun no esta desbloqueada")
		return
	if detonation_charge < DETONATION_MAX:
		GameState.message.emit("Coda: Detonacion al %d%%" % int(detonation_charge))
		return
	_start_detonation()


## Detonacion Fenix: limpieza radial de carga intermedia.
func _start_detonation() -> void:
	_play_player_sfx(player_sfx.detonacion_fenix, 0.0, 1.0)
	detonation_charge = 0.0
	_detonation_ready_announced = false
	detonation_fx = 0.48
	action_lock = 0.42
	velocity.x = 0.0
	_play_action(&"detonacion", 2.4)
	var radius := _current_detonation_radius()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		if offset.length() <= radius:
			enemy.hit(GameState.damage * 2.4, 1 if offset.x >= 0.0 else -1, true)
	GameState.message.emit("DETONACION FENIX")
	combat_resources_changed.emit()


func _current_detonation_radius() -> float:
	return 104.0 if GameState.abilities.fireproof_bracers else DETONATION_RADIUS


func _try_phoenix_rising() -> void:
	if ultimate_charge < ULTIMATE_MAX:
		GameState.message.emit("Coda: Fenix Ascendente al %d%%" % int(ultimate_charge))
		return
	_start_phoenix_rising()


## Fenix Ascendente: ultimate base, lento y de alcance practicamente total.
func _start_phoenix_rising() -> void:
	_play_player_sfx(player_sfx.fenix_ascendente, 0.0, 1.5)
	ultimate_charge = 0.0
	_ultimate_ready_announced = false
	ultimate_fx = 0.9
	action_lock = 0.82
	velocity = Vector2.ZERO
	_play_action(&"ascendente", 2.0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			var direction := 1 if enemy.global_position.x >= global_position.x else -1
			enemy.hit(GameState.damage * 4.5, direction, true)
	GameState.message.emit("FENIX ASCENDENTE")
	combat_resources_changed.emit()


func _hit_enemies_in_front(reach: float, damage: float, heavy: bool) -> int:
	var hit_count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		var in_front := signf(offset.x) == facing or absf(offset.x) < 6.0
		if in_front and absf(offset.x) <= reach and absf(offset.y) < 24.0:
			enemy.hit(damage, facing, heavy)
			hit_count += 1
	return hit_count


## Onda corta de la Daga Resonante. Su cono alcanza enemigos que quedan detras
## del blanco principal, por eso puede golpear a varios sin modificar el mapa.
func _resonant_dagger_wave(damage: float) -> int:
	var hit_count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		var in_front := signf(offset.x) == facing or absf(offset.x) < 6.0
		if in_front and absf(offset.x) <= 58.0 and absf(offset.y) <= 30.0:
			enemy.hit(damage, facing, false)
			hit_count += 1
	return hit_count


func _spawn_residual_spark(world_position: Vector2) -> void:
	residual_sparks.append({
		"position": world_position,
		"time": RESIDUAL_SPARK_DURATION,
		"triggered": false,
	})


func _process_residual_sparks(real_delta: float) -> void:
	for index in range(residual_sparks.size() - 1, -1, -1):
		var spark: Dictionary = residual_sparks[index]
		spark.time = maxf(float(spark.time) - real_delta, 0.0)
		if not spark.triggered and float(spark.time) <= RESIDUAL_SPARK_DURATION * 0.55:
			spark.triggered = true
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(enemy) and enemy.global_position.distance_to(spark.position) <= 26.0:
					enemy.hit(GameState.damage * 0.55, 1 if enemy.global_position.x >= spark.position.x else -1, false)
		residual_sparks[index] = spark
		if float(spark.time) <= 0.0:
			residual_sparks.remove_at(index)


func _coda_support_pulse() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.global_position.distance_to(global_position) <= 86.0:
			var direction := 1 if enemy.global_position.x >= global_position.x else -1
			enemy.hit(GameState.damage * 0.8, direction, true)
	GameState.slow_energy = minf(GameState.slow_energy + 0.35, GameState.slow_max)
	GameState.message.emit("Coda: pulso de apoyo por combo perfecto")


func _gain_combat_charge(hits: int, grade: int) -> void:
	var detonation_gain: float = [10.0, 18.0, 28.0][grade] * hits
	var ultimate_gain: float = [5.0, 9.0, 14.0][grade] * hits
	if GameState.abilities.fireproof_bracers:
		detonation_gain *= 1.45
	if GameState.abilities.phoenix_overload and GameState.is_max_adrenaline():
		ultimate_gain *= 1.6
	if GameState.abilities.detonation:
		detonation_charge = minf(detonation_charge + detonation_gain, DETONATION_MAX)
	ultimate_charge = minf(ultimate_charge + ultimate_gain, ULTIMATE_MAX)
	if GameState.abilities.detonation and detonation_charge >= DETONATION_MAX and not _detonation_ready_announced:
		_detonation_ready_announced = true
		GameState.message.emit("Coda: Detonacion Fenix lista [E]")
	if ultimate_charge >= ULTIMATE_MAX and not _ultimate_ready_announced:
		_ultimate_ready_announced = true
		GameState.message.emit("Coda: Fenix Ascendente listo [R]")
	combat_resources_changed.emit()


func _update_idle_dance(delta: float) -> void:
	var no_direction := is_zero_approx(Input.get_axis("move_left", "move_right"))
	var no_action := not (
		Input.is_action_pressed("jump")
		or Input.is_action_pressed("attack")
		or Input.is_action_pressed("dash")
		or Input.is_action_pressed("detonation")
		or Input.is_action_pressed("ultimate")
		or Input.is_action_pressed("slow")
		or Input.is_action_pressed("block")
	)
	if is_on_floor() and no_direction and no_action and absf(velocity.x) < 2.0 and action_lock <= 0.0:
		idle_time += delta
		is_dancing = idle_time >= DANCE_DELAY
	else:
		idle_time = 0.0
		is_dancing = false


func unlock_detonation() -> bool:
	return unlock_progression_reward("detonation")


func upgrade_ember_dash() -> bool:
	return unlock_progression_reward("propulsor_boots")


## API unica para recompensas de minijefes, jefes, salas secretas y altares.
func unlock_progression_reward(reward: String) -> bool:
	if not GameState.abilities.has(reward):
		push_warning("Recompensa Fenix desconocida: " + reward)
		return false
	if GameState.abilities[reward]:
		return false
	GameState.abilities[reward] = true
	var names := {
		"detonation": "Coda: Detonacion Fenix desbloqueada",
		"tactical_headphones": "Audifonos Tacticos mejorados: musica dinamica activa",
		"propulsor_boots": "Botas con Propulsores: Emboscada Ignea mejorada",
		"reinforced_suit": "Traje Tactico Reforzado equipado",
		"resonant_dagger": "Daga Resonante de Escamas de Dragon equipada",
		"fireproof_bracers": "Brazaletes Ignifugos equipados",
		"phoenix_overload": "Coda: Sobrecarga Fenix enlazada",
	}
	GameState.message.emit(names.get(reward, "Mejora Fenix obtenida"))
	ability_unlocked.emit(reward)
	combat_resources_changed.emit()
	return true


func unlock_tactical_headphones() -> bool:
	return unlock_progression_reward("tactical_headphones")


func unlock_reinforced_suit() -> bool:
	return unlock_progression_reward("reinforced_suit")


func unlock_resonant_dagger() -> bool:
	return unlock_progression_reward("resonant_dagger")


func unlock_fireproof_bracers() -> bool:
	return unlock_progression_reward("fireproof_bracers")


func unlock_phoenix_overload() -> bool:
	return unlock_progression_reward("phoenix_overload")


func get_combat_resources() -> Dictionary:
	return {
		"detonation_unlocked": GameState.abilities.detonation,
		"detonation": detonation_charge,
		"detonation_max": DETONATION_MAX,
		"ultimate": ultimate_charge,
		"ultimate_max": ULTIMATE_MAX,
		"dash_upgraded": GameState.abilities.propulsor_boots,
		"adrenaline": GameState.adrenaline_level(),
		"adrenaline_max": MAX_ADRENALINE_LEVEL,
		"headphones": GameState.abilities.tactical_headphones,
		"reinforced_suit": GameState.abilities.reinforced_suit,
		"resonant_dagger": GameState.abilities.resonant_dagger,
		"fireproof_bracers": GameState.abilities.fireproof_bracers,
		"overload": GameState.abilities.phoenix_overload,
	}


func take_damage(amount: int) -> void:
	if hurt_cd > 0.0 or is_dead or dash_timer > 0.0 or ultimate_fx > 0.0:
		return
	if is_blocking:
		_play_player_sfx(player_sfx.bloqueo, 0.0, 0.18)
		hurt_cd = 0.12
		_block_flash = 0.18
		GameState.message.emit("BLOQUEO")
		queue_redraw()
		return
	_play_player_sfx(player_sfx.dano_recibido, 0.0, 0.70)
	GameState.damage_player(amount)
	hurt_cd = 0.8
	_hurt_flash = 0.18
	velocity = Vector2(-facing * 140.0, -150.0)
	dagger_drawn = false
	dagger_idle_time = 0.0
	idle_time = 0.0
	is_dancing = false
	if GameState.hp <= 0:
		is_dead = true
		Conductor.set_speed(1.0)
		_play_action(&"muerte", 1.0)
		died.emit()
	else:
		_play_action(&"danio", 1.2)


## Muerte forzada (killzone, caída al vacío). Ignora la invulnerabilidad.
func kill() -> void:
	if is_dead:
		return
	GameState.hp = 0
	is_dead = true
	velocity = Vector2.ZERO
	dash_timer = 0.0
	action_lock = 0.0
	is_blocking = false
	if sfx_player != null:
		sfx_player.stop()
	if weapon_sfx_player != null:
		weapon_sfx_player.stop()
	Conductor.set_speed(1.0)
	_play_action(&"muerte", 1.0)
	died.emit()


## Reincorpora a la jugadora sin recargar la escena. La usa el nivel tras el
## respawn en el último checkpoint.
func revive() -> void:
	is_dead = false
	GameState.hp = GameState.max_hp
	GameState.stats_changed.emit()
	velocity = Vector2.ZERO
	hurt_cd = 0.0
	_hurt_flash = 0.0
	action_lock = 0.0
	dash_timer = 0.0
	attack_anim = 0.0
	combo_step = 0
	combo_window = 0.0
	is_blocking = false
	_block_flash = 0.0
	combat_sfx_time_left = 0.0
	weapon_sfx_time_left = 0.0
	dagger_drawn = false
	dagger_idle_time = 0.0
	status_pull = Vector2.ZERO
	status_disoriented = false
	status_speed_scale = 1.0
	idle_time = 0.0
	is_dancing = false
	_move_transition_left = 0.0
	_was_moving = false
	_was_running = false
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	was_on_floor = false
	if sfx_player != null:
		sfx_player.stop()
	if weapon_sfx_player != null:
		weapon_sfx_player.stop()
	if _sprite != null:
		_sprite.release()
		_sprite.play_state(&"idle", true)
	GameState.message.emit("La Agente se reincorpora")


## Selecciona animación de locomoción cuando no hay una acción bloqueada.
func _update_animation(_real_delta: float) -> void:
	if _sprite == null:
		return
	_sprite.set_facing(facing)
	_sprite.set_flash(_hurt_flash > 0.0)
	if is_dead or _sprite.is_locked():
		_reset_dance_pose()
		return
	if is_dancing:
		_apply_rhythmic_dance_pose()
		_sprite.play_state(&"idle")
		return
	_reset_dance_pose()
	var speed_now := absf(velocity.x)
	var moving := speed_now > 6.0
	if is_blocking:
		_sprite.play_state(&"idle")
	elif not is_on_floor():
		_sprite.play_state(&"salto")
	elif _move_transition_left > 0.0 and moving:
		_sprite.play_state(_move_transition)
	elif moving:
		if speed_now > RUN_SPEED * 0.62:
			_sprite.play_state(&"correr")
		else:
			_sprite.play_state(&"caminar")
	else:
		_sprite.play_state(&"idle")


## La Agente nueva no trae todavía una tira de baile dedicada. Esta pose usa
## el sprite definitivo y el pulso real de la canción para un balanceo elegante
## y coqueto, sin reemplazar ni deformar sus animaciones de gameplay.
func _apply_rhythmic_dance_pose() -> void:
	var phase := Conductor.beat_phase()
	var sway := sin(phase * TAU)
	var accent := sin(phase * TAU * 2.0)
	_sprite.position = Vector2(sway * 2.4, -absf(accent) * 1.4)
	_sprite.rotation = sway * 0.065
	_sprite.scale = Vector2(1.0 + absf(sway) * 0.025, 1.0 - absf(sway) * 0.018)


func _reset_dance_pose() -> void:
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE


func _play_action(anim: StringName, speed := 1.0) -> void:
	if _sprite != null:
		_sprite.play_action(anim, speed)


func _play_attack_sfx(step: int) -> void:
	var index := clampi(step - 1, 0, ATTACK_SFX_OFFSETS.size() - 1)
	# El WAV `ataque_daga_3` contiene tres impactos separados. Se reproduce
	# solamente el fragmento correspondiente para que ninguna voz quede sonando
	# despues de que termine el golpe.
	_play_player_sfx(
		player_sfx.ataque_daga_3,
		ATTACK_SFX_OFFSETS[index],
		ATTACK_SFX_DURATIONS[index]
	)


func _play_player_sfx(stream: AudioStream, from_position := 0.0, max_duration := 0.0) -> void:
	if sfx_player == null or stream == null:
		return
	sfx_player.stop()
	sfx_player.stream = stream
	sfx_player.play(from_position)
	combat_sfx_time_left = maxf(max_duration, 0.0)


func _play_weapon_sfx(stream: AudioStream) -> void:
	if weapon_sfx_player == null or stream == null:
		return
	weapon_sfx_player.stop()
	weapon_sfx_player.stream = stream
	weapon_sfx_player.play()
	weapon_sfx_time_left = 0.45


func _build_block_sfx() -> AudioStreamWAV:
	var rate := 22050
	var sample_count := int(rate * 0.14)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for index in sample_count:
		var time := float(index) / rate
		var envelope := exp(-time * 24.0)
		var metallic := sin(TAU * 1180.0 * time) + 0.55 * sin(TAU * 1870.0 * time)
		var sample := clampf(metallic * envelope * 0.42, -1.0, 1.0)
		bytes.encode_s16(index * 2, int(sample * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


## Aplica un estado alterado (F1-08). Los ataques enemigos llaman a este método
## solo si existe; si no, el golpe se queda en daño puro.
func apply_status(effect: StatusEffectDefinition) -> StatusEffect:
	return StatusEffect.apply_to(self, effect)


func set_status_speed_scale(value: float) -> void:
	status_speed_scale = clampf(value, 0.1, 1.0)


func set_status_pull(velocity: Vector2) -> void:
	status_pull = velocity


func set_status_disoriented(value: bool) -> void:
	status_disoriented = value


func _draw() -> void:
	var phase := Conductor.beat_phase()
	var pulse := 1.0 - phase
	var flash := hurt_cd > 0.0 and int(hurt_cd * 20.0) % 2 == 0
	var body := Color("#f2f2f2") if flash else Color("#15151c")
	var hair := Color("#b93328")
	var fire := Color("#ff6b2c")
	var offset := Vector2.ZERO
	var rotation := 0.0
	if is_dancing:
		offset = Vector2(sin(phase * TAU) * 2.4, -absf(sin(phase * PI)) * 2.8)
		rotation = sin(phase * TAU) * 0.07
	elif dash_timer > 0.0:
		rotation = facing * 0.12
	draw_set_transform(offset, rotation, Vector2(1.12, 0.88) if dash_timer > 0.0 else Vector2.ONE)

	# Efectos placeholder de habilidades.
	if GameState.abilities.tactical_headphones and GameState.adrenaline_level() > 0:
		for level in GameState.adrenaline_level():
			draw_arc(Vector2.ZERO, 15.0 + level * 2.5 + pulse, 0, TAU, 28, Color("#4ff0ff", 0.16 + level * 0.04), 1.0)
	for spark in residual_sparks:
		var spark_pos := to_local(spark.position)
		var spark_ratio := float(spark.time) / RESIDUAL_SPARK_DURATION
		draw_circle(spark_pos, 2.0 + pulse * 1.5, Color("#ffd23f", 0.35 + spark_ratio * 0.55))
		draw_line(spark_pos, spark_pos + Vector2(sin(anim_time * 9.0) * 4.0, -8.0), Color("#ff6b2c", spark_ratio), 1.5)
	if dash_timer > 0.0:
		for trail in 4:
			draw_circle(Vector2(-facing * (8 + trail * 7), 3), 5.0 - trail * 0.7, Color(fire, 0.42 - trail * 0.08))
	if detonation_fx > 0.0:
		var detonation_progress := 1.0 - detonation_fx / 0.48
		var detonation_radius := _current_detonation_radius()
		draw_circle(Vector2.ZERO, detonation_radius * detonation_progress, Color(fire, (1.0 - detonation_progress) * 0.28))
		draw_arc(Vector2.ZERO, detonation_radius * detonation_progress, 0, TAU, 48, Color("#ffd23f"), 2.0)
	if ultimate_fx > 0.0:
		var wing := 22.0 + (1.0 - ultimate_fx / 0.9) * 80.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, -18), Vector2(-wing, -2), Vector2(-wing * 0.55, 10),
			Vector2(0, 1), Vector2(wing * 0.55, 10), Vector2(wing, -2)
		]), Color("#ff8a3d", 0.55))
		draw_circle(Vector2(0, -20 - wing * 0.3), 7.0 + pulse * 3.0, Color("#ffd23f", 0.8))
	if is_blocking or _block_flash > 0.0:
		var shield_alpha := 0.92 if _block_flash > 0.0 else 0.55
		var shield_center := Vector2(facing * 7.0, -2.0)
		draw_arc(shield_center, 12.0 + pulse, -PI * 0.55, PI * 0.55, 18, Color("#4ff0ff", shield_alpha), 2.0)
		if _block_flash > 0.0:
			draw_circle(Vector2(facing * 17.0, -2.0), 3.0 + pulse * 2.0, Color("#ffd23f", shield_alpha))

	# Con sprites reales, el cuerpo y la daga ya vienen en el arte; solo se
	# conservan los efectos de habilidad y el placeholder cuando falta el arte.
	if _sprite != null:
		return

	# Silueta provisional de la Agente Fenix.
	_draw_ellipse(Vector2(0, 12), Vector2(7, 2), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-5, 7, 4, 4), Color("#050508"))
	draw_rect(Rect2(1, 7, 4, 4), Color("#050508"))
	draw_rect(Rect2(-5, -4, 10, 12), body)
	draw_rect(Rect2(-1, -4, 2, 5), Color("#e8e8e8"))
	draw_rect(Rect2(-4, -11, 8, 7), Color("#d2ae92"))
	draw_rect(Rect2(-4, -13, 8, 4), hair)
	var pony := sin(anim_time * 7.0) * 2.0 - velocity.x * 0.018
	draw_line(Vector2(-facing * 3, -11), Vector2(-facing * 9 + pony, -5), hair, 4.0)
	draw_line(Vector2(-facing * 8 + pony, -5), Vector2(-facing * 11 - pony, 2), hair.darkened(0.1), 3.0)
	draw_rect(Rect2(facing * 2 - 1, -8, 2, 1), Color("#0b0a12"))
	draw_rect(Rect2(-facing * 4 - 1, -9, 2, 3), Color("#d7263d"))

	# La daga solo aparece en la mano durante el combo; en reposo queda envainada.
	var hand := Vector2(facing * 4, -1)
	var blade_end := hand + Vector2(facing * 12, -8)
	if attack_anim > 0.0:
		var colors := [Color("#7a7a8c"), Color("#f2f2f2"), Color("#ffd23f")]
		var slash_color: Color = colors[attack_grade]
		var reach := ATTACK_RANGE + combo_step * 3.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(facing * 5, -11), Vector2(facing * reach, -5),
			Vector2(facing * reach, 3), Vector2(facing * 5, 6)
		]), Color(slash_color, attack_anim / 0.16 * 0.65))
		blade_end = Vector2(facing * 18, -1)
	if dagger_drawn:
		draw_line(hand, blade_end, Color("#b8c4d0"), 2.0)
	else:
		draw_line(Vector2(-facing * 2, 3), Vector2(-facing * 10, 10), Color("#555563"), 2.0)

	if is_dancing:
		draw_circle(Vector2(-9, -16), 1.5 + pulse * 1.5, Color("#ffd23f", 0.5 + pulse * 0.4))
		draw_circle(Vector2(9, -13), 1.0 + pulse, Color(fire, 0.45 + pulse * 0.4))


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 20:
		var angle := TAU * index / 20.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
