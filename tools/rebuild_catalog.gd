extends Node
## Reconstruye catalog.tres a partir de los .tres de cada acto.
## Mantiene el catálogo como referencias externas, no como copias embebidas.

const CATALOG_PATH := "res://data/enemies/catalog.tres"
const ROOT := "res://data/enemies"


func _ready() -> void:
	var paths: Array[String] = []
	for act in range(1, 7):
		var dir_path := "%s/act_%d" % [ROOT, act]
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file := dir.get_next()
		while file != "":
			if not dir.current_is_dir() and file.ends_with(".tres"):
				paths.append("%s/%s" % [dir_path, file])
			file = dir.get_next()
		dir.list_dir_end()
	paths.sort()

	var catalog := EnemyCatalog.new()
	var definitions: Array[EnemyDefinition] = []
	for path in paths:
		var definition := load(path) as EnemyDefinition
		if definition == null:
			push_error("No es EnemyDefinition: %s" % path)
			continue
		definitions.append(definition)
	catalog.enemies = definitions
	ResourceSaver.save(catalog, CATALOG_PATH)
	print("CATALOG_REBUILT: %d definiciones" % definitions.size())
	get_tree().quit(0)
