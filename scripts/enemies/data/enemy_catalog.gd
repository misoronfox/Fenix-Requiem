class_name EnemyCatalog
extends Resource
## Catálogo de todos los enemigos implementados.
##
## `EnemyDatabase` (F1-09) carga este recurso al inicio y construye un índice
## por `id`. Es el único lugar donde se resuelven IDs de enemigo.

@export var enemies: Array[EnemyDefinition] = []


func find(id: StringName) -> EnemyDefinition:
	for enemy in enemies:
		if enemy and enemy.id == id:
			return enemy
	return null


func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for enemy in enemies:
		if enemy:
			result.append(String(enemy.id))
	return result


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	for enemy in enemies:
		if enemy == null:
			errors.append("EnemyCatalog: entrada nula")
			continue
		if seen.has(enemy.id):
			errors.append("EnemyCatalog: id duplicado '%s'" % enemy.id)
		seen[enemy.id] = true
		errors.append_array(enemy.validate())
	return errors
