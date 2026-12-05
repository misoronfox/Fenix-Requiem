class_name ProjectilePool
extends RefCounted
## Pool sencillo de proyectiles por escena (F1-06).
##
## Reutiliza instancias ya expiradas para no crear y liberar `Area2D` en cada
## disparo. Las instancias se guardan fuera del árbol y se reactivan con
## `Projectile.configure()`.
##
## El pool es global al proceso. `clear()` libera todo lo almacenado.

const MAX_PER_KEY := 48

static var _pools: Dictionary = {}


## Toma un proyectil del pool o crea uno nuevo.
## `scene` puede ser `null`; en ese caso se instancia `Projectile` directamente.
static func acquire(scene: PackedScene, parent: Node, key: String = "") -> Projectile:
	var pool_key := _key(scene, key)
	var stack: Array = _pools.get(pool_key, [])
	var projectile: Projectile = null
	while not stack.is_empty() and projectile == null:
		var candidate = stack.pop_back()
		if is_instance_valid(candidate):
			projectile = candidate
	if projectile == null:
		var node: Node = scene.instantiate() if scene != null else Projectile.new()
		if not node is Projectile:
			push_warning("ProjectilePool: la escena no es un Projectile")
			node.queue_free()
			return null
		projectile = node as Projectile
	projectile.pool_key = pool_key
	projectile.ensure_built()
	if parent != null and projectile.get_parent() != parent:
		if projectile.get_parent() != null:
			projectile.get_parent().remove_child(projectile)
		parent.add_child(projectile)
	projectile.visible = false
	projectile.collision_mask = 0
	projectile.set_physics_process(false)
	return projectile


## Devuelve un proyectil al pool. Si no tiene clave, lo libera.
static func release(projectile: Projectile) -> void:
	if projectile == null or not is_instance_valid(projectile):
		return
	if projectile.pool_key.is_empty():
		projectile.queue_free()
		return
	var parent := projectile.get_parent()
	if parent != null:
		parent.remove_child(projectile)
	projectile.visible = false
	projectile.collision_mask = 0
	projectile.set_physics_process(false)
	projectile.active = false
	var stack: Array = _pools.get(projectile.pool_key, [])
	if stack.size() >= MAX_PER_KEY:
		projectile.queue_free()
		return
	stack.append(projectile)
	_pools[projectile.pool_key] = stack


## Número de instancias guardadas (para pruebas y diagnóstico).
static func stored_count(key: String = "") -> int:
	if not key.is_empty():
		return (_pools.get(key, []) as Array).size()
	var total := 0
	for pool in _pools.values():
		total += (pool as Array).size()
	return total


## Libera todas las instancias guardadas. No toca proyectiles en vuelo.
static func clear() -> void:
	for key in _pools.keys():
		for node in _pools[key]:
			if is_instance_valid(node):
				node.free()
	_pools.clear()


static func _key(scene: PackedScene, key: String) -> String:
	if not key.is_empty():
		return key
	if scene != null and not scene.resource_path.is_empty():
		return scene.resource_path
	return "__runtime_projectile__"
