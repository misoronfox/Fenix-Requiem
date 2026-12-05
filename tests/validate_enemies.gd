extends Node
## Validador headless del catálogo de enemigos (F1-12).
##
## Uso:
##   godot --headless --path . res://tests/validate_enemies.tscn
##
## Carga `res://data/enemies/catalog.tres` si existe; si no, escanea los `.tres`
## de `res://data/enemies/`. Con el catálogo vacío termina en OK para que la
## infraestructura pueda validarse antes de crear contenido.

const CATALOG_PATH := "res://data/enemies/catalog.tres"
const DATA_DIR := "res://data/enemies"


func _ready() -> void:
	var definitions := _load_definitions()
	var errors := EnemyValidator.validate_definitions(definitions)
	if errors.is_empty():
		if definitions.is_empty():
			print("ENEMY_VALIDATION_OK: 0 definiciones (sin catálogo todavía)")
		else:
			print("ENEMY_VALIDATION_OK: %d definiciones" % definitions.size())
		get_tree().quit(0)
		return
	for error in errors:
		push_error(error)
	print("ENEMY_VALIDATION_FAILED: %d errores" % errors.size())
	get_tree().quit(1)


func _load_definitions() -> Array:
	var definitions: Array = []
	if ResourceLoader.exists(CATALOG_PATH):
		var catalog := load(CATALOG_PATH)
		if catalog is EnemyCatalog:
			for definition in (catalog as EnemyCatalog).enemies:
				definitions.append(definition)
		else:
			push_error("validate_enemies: %s no es un EnemyCatalog" % CATALOG_PATH)
		return definitions

	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		return definitions
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if not dir.current_is_dir() and file.ends_with(".tres"):
			var resource := load("%s/%s" % [DATA_DIR, file])
			if resource is EnemyDefinition:
				definitions.append(resource)
			elif resource is EnemyCatalog:
				for definition in (resource as EnemyCatalog).enemies:
					definitions.append(definition)
			else:
				push_error("validate_enemies: %s no es una definición de enemigo" % file)
		file = dir.get_next()
	dir.list_dir_end()
	return definitions
