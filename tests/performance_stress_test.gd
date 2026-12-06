extends Node
## Prueba de estrés de rendimiento: 32 enemigos + 16 proyectiles en pool (F6-02).

var errors: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		push_error("TIMEOUT en performance_stress_test")
		get_tree().quit(1)
	)
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish(0.0, 0.0)
		return
	EnemyDatabase.load_catalog(catalog)

	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var root := Node2D.new()
	add_child(root)

	var ids: Array[StringName] = [
		&"diablillo_cenizas",
		&"espectro_opulencia",
		&"flagelante_escarcha",
		&"verdugo_torre",
		&"centinela_cenizas",
	]
	var spawned: Array[EnemyBase] = []
	for i in range(32):
		var id: StringName = ids[i % ids.size()]
		var enemy := EnemyFactory.spawn(id, root, Vector2(float(i * 28), 0.0)) as EnemyBase
		if enemy != null:
			spawned.append(enemy)
	_check(spawned.size() == 32, "se instancian 32 enemigos")

	var proj_def := ProjectileDefinition.new()
	proj_def.id = &"stress_orb"
	proj_def.speed = 90.0
	proj_def.lifetime = 3.0
	var projectiles: Array[Projectile] = []
	for i in range(16):
		var proj := ProjectilePool.acquire(null, root)
		proj.configure(proj_def, CollisionLayers.Team.ENEMY, Vector2.RIGHT, null)
		projectiles.append(proj)
	_check(projectiles.size() == 16, "se adquieren 16 proyectiles del pool")

	await get_tree().process_frame

	var total_us := 0
	var max_us := 0
	for _frame in range(60):
		var t0 := Time.get_ticks_usec()
		for enemy in spawned:
			if is_instance_valid(enemy):
				enemy._think(1.0 / 60.0)
		for proj in projectiles:
			if is_instance_valid(proj):
				proj._physics_process(1.0 / 60.0)
		var dt_us := Time.get_ticks_usec() - t0
		total_us += dt_us
		max_us = maxi(max_us, dt_us)

	var avg_ms := float(total_us) / 60000.0
	var max_ms := float(max_us) / 1000.0
	_check(avg_ms < 16.6, "el promedio por frame está dentro del presupuesto de 60 FPS (%.3f ms)" % avg_ms)

	for proj in projectiles:
		if is_instance_valid(proj):
			ProjectilePool.release(proj)
	var reused := ProjectilePool.acquire(null, root)
	_check(reused != null, "ProjectilePool reutiliza instancias liberadas")
	if reused != null:
		ProjectilePool.release(reused)
	ProjectilePool.clear()

	root.queue_free()
	player.queue_free()
	EnemyDatabase.clear()
	await get_tree().process_frame
	_finish(avg_ms, max_ms)


func _finish(avg_ms: float, max_ms: float) -> void:
	if errors.is_empty():
		print("PERF_STRESS_OK: avg=%.3fms max=%.3fms" % [avg_ms, max_ms])
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
