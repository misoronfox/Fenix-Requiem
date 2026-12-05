class_name Projectile
extends Area2D
## Proyectil genérico data-driven (F1-06).
##
## Se configura con `ProjectileDefinition` y aplica daño al equipo contrario.
## Movimiento: `LINEAR`, `SINE`, `HOMING` y `ARC`.
## Limpieza: por `lifetime`, por impacto (salvo `max_pierces`), por pared
## (`despawn_on_wall`) y por salir de `bounds`.
##
## No crea ni libera nodos por sí mismo: `ProjectilePool` lo reutiliza.

signal hit_target(target: Node, damage: float)
signal expired(projectile: Projectile)

@export var definition: ProjectileDefinition

var team := CollisionLayers.Team.ENEMY
var direction := Vector2.RIGHT
var source: Node2D
var pool_key := ""
## Multiplicador de daño (fases de jefe, F1-10).
var damage_multiplier := 1.0
## Si tiene tamaño, el proyectil muere al salir de este rectángulo.
var bounds := Rect2()
var active := false

var _velocity := Vector2.ZERO
var _age := 0.0
var _pierces_left := 0
var _hit_ids := {}
var _homing_target: Node2D
var _sine_time := 0.0
var _built := false
var _collider: CollisionShape2D
var _shape: CircleShape2D


func _ready() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	monitoring = true
	monitorable = true
	collision_layer = CollisionLayers.PROJECTILE
	collision_mask = 0
	_shape = CircleShape2D.new()
	_shape.radius = 4.0
	_collider = CollisionShape2D.new()
	_collider.shape = _shape
	add_child(_collider)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


## Crea la forma antes de que el nodo entre al árbol. Necesario para que el
## `Area2D` detecte cuerpos estáticos (paredes) en Godot 4.7.
func ensure_built() -> void:
	_build()


## Configura y activa el proyectil. Puede llamarse antes o después de añadirlo
## al árbol; la forma se crea aquí si aún no existe.
func configure(
	def: ProjectileDefinition,
	p_team: CollisionLayers.Team,
	p_direction: Vector2,
	p_source: Node2D,
	p_homing_target: Node2D = null
) -> void:
	_build()
	definition = def
	team = p_team
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	source = p_source
	_homing_target = p_homing_target
	_velocity = direction * _speed()
	_age = 0.0
	_sine_time = 0.0
	_pierces_left = definition.max_pierces if definition != null else 0
	_hit_ids.clear()
	active = true

	collision_layer = CollisionLayers.PROJECTILE
	var mask := CollisionLayers.hitbox_mask(team)
	if definition != null and definition.despawn_on_wall:
		mask |= CollisionLayers.WORLD
	collision_mask = mask
	_ensure_shape(definition.radius if definition != null else 4.0)
	rotation = direction.angle()
	visible = true
	monitoring = true
	monitorable = true
	set_physics_process(true)
	queue_redraw()


## Suma velocidad heredada del atacante (p. ej. carga en movimiento).
func add_inherited_velocity(extra: Vector2) -> void:
	_velocity += extra


func is_alive() -> bool:
	return active


func _physics_process(delta: float) -> void:
	step(delta)


## Avanza el proyectil. Público para pruebas deterministas.
func step(delta: float) -> void:
	if not active:
		return
	if definition == null:
		_expire()
		return
	_age += delta
	if _age >= definition.lifetime:
		_expire()
		return
	_update_motion(delta)
	global_position += _velocity * delta
	if bounds.size != Vector2.ZERO and not bounds.has_point(global_position):
		_expire()
		return
	_sweep()


func _update_motion(delta: float) -> void:
	match definition.motion:
		ProjectileDefinition.Motion.SINE:
			_sine_time += delta
			var perpendicular := direction.orthogonal()
			var lateral := cos(_sine_time * definition.sine_frequency * TAU) * definition.sine_amplitude
			_velocity = direction * _speed() + perpendicular * lateral
		ProjectileDefinition.Motion.HOMING:
			_update_homing(delta)
		ProjectileDefinition.Motion.ARC:
			_velocity.y += definition.gravity * delta
		_:
			_velocity = direction * _speed()


func _update_homing(delta: float) -> void:
	if _homing_target == null or not is_instance_valid(_homing_target):
		_homing_target = get_tree().get_first_node_in_group("player") as Node2D
	if _homing_target == null:
		return
	var to_target := _homing_target.global_position - global_position
	if to_target.length_squared() <= 0.0001:
		return
	var desired := to_target.normalized()
	var current := _velocity.normalized() if _velocity.length_squared() > 0.0001 else direction
	var turn := clampf(definition.homing_strength * delta, 0.0, 1.0)
	_velocity = current.slerp(desired, turn).normalized() * _speed()


func _speed() -> float:
	return definition.speed if definition != null else 100.0


func _ensure_shape(radius: float) -> void:
	if _collider == null:
		_shape = CircleShape2D.new()
		_collider = CollisionShape2D.new()
		_collider.shape = _shape
		add_child(_collider)
	_shape.radius = maxf(radius, 1.0)


func _sweep() -> void:
	if not is_inside_tree():
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)
	for area in get_overlapping_areas():
		_on_area_entered(area)


func _on_body_entered(body: Node) -> void:
	if not active:
		return
	if _is_wall(body):
		if definition.despawn_on_wall:
			_expire()
		return
	_try_hit(body)


func _on_area_entered(area: Node) -> void:
	if not active:
		return
	var target := _resolve_target(area)
	if target == null:
		return
	if _is_wall(target):
		if definition.despawn_on_wall:
			_expire()
		return
	_try_hit(target)


func _is_wall(node: Node) -> bool:
	if node is not CollisionObject2D:
		return false
	return ((node as CollisionObject2D).collision_layer & CollisionLayers.WORLD) != 0


func _resolve_target(node: Node) -> Node:
	if node is Hurtbox:
		return (node as Hurtbox).owner_body_node()
	return node


func _try_hit(node: Node) -> void:
	if not active or node == null or node == source:
		return
	var id := node.get_instance_id()
	if _hit_ids.has(id):
		return
	_hit_ids[id] = true
	var from_dir := signf(node.global_position.x - global_position.x) if node is Node2D else direction.x
	if is_zero_approx(from_dir):
		from_dir = direction.x

	if node.has_method("hit"):
		node.hit(definition.damage * damage_multiplier, int(round(from_dir)), false)
	elif node.has_method("take_damage"):
		node.take_damage(int(round(definition.damage * damage_multiplier)))

	if definition.status_effect != null and node.has_method("apply_status"):
		node.apply_status(definition.status_effect)

	hit_target.emit(node, definition.damage)

	if _pierces_left > 0:
		_pierces_left -= 1
	else:
		_expire()


func _expire() -> void:
	if not active:
		return
	active = false
	set_deferred("collision_mask", 0)
	set_physics_process(false)
	expired.emit(self)
	call_deferred("_recycle")


func _recycle() -> void:
	if not is_instance_valid(self):
		return
	ProjectilePool.release(self)


func _draw() -> void:
	if definition == null:
		return
	draw_circle(Vector2.ZERO, maxf(definition.radius, 1.0), definition.color)
	draw_arc(Vector2.ZERO, maxf(definition.radius, 1.0) + 1.0, 0.0, TAU, 16, Color(definition.color, 0.45), 1.0)
