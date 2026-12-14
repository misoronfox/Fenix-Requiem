class_name AttackBase
extends Node2D
## Ejecutor de un ataque data-driven (F1-05).
##
## Corre una `AttackDefinition` en tres fases medidas en beats:
## `WINDUP` (telegrafía) → `ACTIVE` (hitbox) → `RECOVER`. Al terminar emite
## `finished` y se libera. El enemigo decide cuándo lanzarlo mediante
## `EnemyBase.try_start_attack()`.
##
## `runner_scene` en la definición puede apuntar a una subclase concreta; si es
## nulo, `EnemyBase` elige por tipo (`MeleeArcAttack`, `SlamAttack`, ...).

signal finished(attack: AttackBase)
signal hit_landed(target: Node, damage: float)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVER, DONE }

@export var definition: AttackDefinition

var attacker: Node2D
var target: Node2D
var facing := 1.0
var phase := Phase.IDLE
## Multiplicador de daño para fases de jefe (F1-10).
var damage_multiplier := 1.0

var _phase_time := 0.0
var _telegraph: Telegraph
var _hitbox: Hitbox


func execute(owner: Node2D, attack_target: Node2D) -> bool:
	if definition == null or phase != Phase.IDLE:
		return false
	attacker = owner
	target = attack_target
	facing = _resolve_facing()
	_begin_windup()
	return true


func _process(delta: float) -> void:
	advance(delta)


## Avanza el ataque. Público para pruebas deterministas.
func advance(delta: float) -> void:
	match phase:
		Phase.WINDUP:
			_track_target_during_windup()
			_phase_time += delta
			if _phase_time >= windup_seconds():
				_begin_active()
		Phase.ACTIVE:
			_phase_time += delta
			if _phase_time >= active_seconds():
				_begin_recover()
		Phase.RECOVER:
			_phase_time += delta
			if _phase_time >= recover_seconds():
				_finish()


func windup_seconds() -> float:
	return maxf(definition.windup_beats, 0.0) * Conductor.sec_per_beat if definition else 0.0


func active_seconds() -> float:
	if definition == null:
		return 0.0
	return maxf(maxf(definition.active_beats, 0.0) * Conductor.sec_per_beat, 0.02)


func recover_seconds() -> float:
	return maxf(definition.recover_beats, 0.0) * Conductor.sec_per_beat if definition else 0.0


func is_running() -> bool:
	return phase != Phase.IDLE and phase != Phase.DONE


## Cancelación limpia (aturdimiento, muerte del atacante).
func cancel() -> void:
	if phase == Phase.DONE or phase == Phase.IDLE:
		return
	phase = Phase.DONE
	_cleanup()
	finished.emit(self)
	queue_free()


## Las subclases pueden añadir VFX al entrar en la ventana activa.
func _on_active_start() -> void:
	pass


## Configura la forma del hitbox. Las subclases la sobrescriben.
func configure_hitbox(hitbox: Hitbox) -> void:
	var hitbox_def := definition.hitbox
	if hitbox_def == null:
		return
	hitbox.position = Vector2(hitbox_def.offset.x * facing, hitbox_def.offset.y)
	match hitbox_def.shape_kind:
		HitboxDefinition.ShapeKind.RECT:
			var rect := RectangleShape2D.new()
			rect.size = hitbox_def.size
			_attach_shape(hitbox, rect)
		HitboxDefinition.ShapeKind.CIRCLE:
			var circle := CircleShape2D.new()
			circle.radius = hitbox_def.radius
			_attach_shape(hitbox, circle)
		HitboxDefinition.ShapeKind.CAPSULE:
			var capsule := CapsuleShape2D.new()
			capsule.radius = hitbox_def.radius
			capsule.height = maxf(hitbox_def.size.y, hitbox_def.radius * 2.0)
			_attach_shape(hitbox, capsule)


func _attach_shape(hitbox: Hitbox, shape: Shape2D) -> void:
	var collider := CollisionShape2D.new()
	collider.shape = shape
	hitbox.add_child(collider)


func _resolve_facing() -> float:
	if attacker == null:
		return 1.0
	if definition and definition.aim != AttackDefinition.Aim.SELF and target != null:
		var direction := signf(target.global_position.x - attacker.global_position.x)
		if not is_zero_approx(direction):
			return direction
	return float(attacker.get("facing")) if attacker.get("facing") != null else 1.0


## Durante el aviso el enemigo mantiene la mirada sobre Fénix. La dirección
## queda fijada al comenzar la fase activa para que una embestida no gire en el aire.
func _track_target_during_windup() -> void:
	if definition == null or definition.aim == AttackDefinition.Aim.SELF or not is_instance_valid(target):
		return
	var updated_facing := _resolve_facing()
	if is_zero_approx(updated_facing) or is_equal_approx(updated_facing, facing):
		return
	facing = updated_facing
	if is_instance_valid(attacker) and attacker.get("facing") != null:
		attacker.set("facing", facing)
	if is_instance_valid(_telegraph):
		_telegraph.set_facing(facing)


func _begin_windup() -> void:
	phase = Phase.WINDUP
	_phase_time = 0.0
	position = Vector2.ZERO
	if definition.telegraph == null:
		return
	_telegraph = Telegraph.new()
	add_child(_telegraph)
	_telegraph.play(definition.telegraph, windup_seconds(), facing)


func _begin_active() -> void:
	phase = Phase.ACTIVE
	_phase_time = 0.0
	if _telegraph != null:
		_telegraph.stop()
	_spawn_hitbox()
	_on_active_start()


func _spawn_hitbox() -> void:
	if definition.hitbox == null:
		return
	_hitbox = Hitbox.new()
	_hitbox.team = CollisionLayers.Team.ENEMY
	_hitbox.damage = definition.damage * damage_multiplier
	_hitbox.knockback = definition.knockback
	_hitbox.heavy = definition.heavy
	_hitbox.status_effect = definition.status_effect
	_hitbox.source = attacker
	add_child(_hitbox)
	configure_hitbox(_hitbox)
	_hitbox.target_hit.connect(_on_hitbox_landed)
	_hitbox.activate(active_seconds())


func _on_hitbox_landed(target_node: Node, damage: float) -> void:
	hit_landed.emit(target_node, damage)


func _begin_recover() -> void:
	phase = Phase.RECOVER
	_phase_time = 0.0
	if _hitbox != null:
		_hitbox.deactivate()
		_hitbox.queue_free()
		_hitbox = null


func _finish() -> void:
	phase = Phase.DONE
	_cleanup()
	finished.emit(self)
	queue_free()


func _cleanup() -> void:
	if _telegraph != null:
		_telegraph.stop()
		_telegraph.queue_free()
		_telegraph = null
	if _hitbox != null:
		_hitbox.deactivate()
		_hitbox.queue_free()
		_hitbox = null
