class_name EnemyDatabase
extends RefCounted
## Índice de `EnemyDefinition` por `id` (F1-09).
##
## Es el único lugar donde se resuelven IDs de enemigo. Las tareas de contenido
## registran sus definiciones aquí (o cargan un `EnemyCatalog`), y
## `EnemyFactory` las instancia.

static var _definitions: Dictionary = {}


## Registra o reemplaza una definición.
static func register(definition: EnemyDefinition) -> bool:
	if definition == null:
		push_warning("EnemyDatabase: definición nula")
		return false
	if definition.id == &"":
		push_warning("EnemyDatabase: definición sin id")
		return false
	_definitions[definition.id] = definition
	return true


## Carga un catálogo completo. Reemplaza el índice actual.
static func load_catalog(catalog: EnemyCatalog) -> PackedStringArray:
	clear()
	var errors := PackedStringArray()
	if catalog == null:
		errors.append("EnemyDatabase: catálogo nulo")
		return errors
	for definition in catalog.enemies:
		if not register(definition):
			errors.append("EnemyDatabase: no se pudo registrar una entrada del catálogo")
	return errors


static func find(id: StringName) -> EnemyDefinition:
	return _definitions.get(id, null) as EnemyDefinition


static func has(id: StringName) -> bool:
	return _definitions.has(id)


static func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for id in _definitions.keys():
		result.append(String(id))
	result.sort()
	return result


static func count() -> int:
	return _definitions.size()


static func all() -> Array[EnemyDefinition]:
	var result: Array[EnemyDefinition] = []
	for definition in _definitions.values():
		result.append(definition as EnemyDefinition)
	return result


## Vacía el índice. Útil para pruebas y recargas de contenido.
static func clear() -> void:
	_definitions.clear()


## Valida las definiciones registradas (IDs únicos ya garantizados por el índice).
static func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for definition in _definitions.values():
		if definition == null:
			errors.append("EnemyDatabase: definición nula en el índice")
			continue
		errors.append_array((definition as EnemyDefinition).validate())
	return errors
