class_name EnemyFactory
extends RefCounted
## Instancia enemigos a partir de `EnemyDefinition` (F1-09).
##
## `behavior_scene` debe tener un script que extienda `EnemyBase`. La
## definición se asigna antes de entrar al árbol para que `_ready()` aplique
## estadísticas, grupos y recompensas.

static func spawn(
	id: StringName,
	parent: Node,
	at: Vector2,
	definition: EnemyDefinition = null
) -> EnemyBase:
	var def := definition if definition != null else EnemyDatabase.find(id)
	if def == null:
		push_warning("EnemyFactory: id de enemigo desconocido '%s'" % id)
		return null
	return spawn_definition(def, parent, at)


static func spawn_definition(def: EnemyDefinition, parent: Node, at: Vector2) -> EnemyBase:
	if def == null:
		push_warning("EnemyFactory: definición nula")
		return null
	if parent == null:
		push_warning("%s: EnemyFactory sin padre" % def.id)
		return null
	if def.behavior_scene == null:
		push_warning("%s: behavior_scene nulo" % def.id)
		return null

	var node := def.behavior_scene.instantiate()
	if not node is EnemyBase:
		push_warning("%s: behavior_scene no extiende EnemyBase" % def.id)
		node.queue_free()
		return null

	var enemy := node as EnemyBase
	enemy.definition = def
	parent.add_child(enemy)
	enemy.global_position = at
	return enemy
