extends Node
## Prueba de humo de `StatusEffect` (F1-08): slow, veneno, pull, desorientación,
## acumulaciones y adaptador del jugador.

var errors: PackedStringArray = []


func _ready() -> void:
	_test_slow_and_expiry()
	_test_stacking()
	_test_poison()
	_test_pull()
	_test_disoriented()
	await _test_player_adapter()

	if errors.is_empty():
		print("STATUS_EFFECT_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _test_slow_and_expiry() -> void:
	var target := _spawn_target(Vector2.ZERO)
	var effect := StatusEffect.apply_to(target, _definition(StatusEffectDefinition.Kind.SLOW, 0.2, 0.4))
	_check(effect != null, "apply_to crea el estado")
	_check(effect.stacks == 1, "el estado empieza con una acumulación")
	_check(is_equal_approx(target.speed_scale, 0.6), "SLOW reduce la velocidad a 0.6")

	effect.step(0.1)
	_check(is_equal_approx(target.speed_scale, 0.6), "SLOW sigue activo antes de expirar")
	effect.step(0.2)
	_check(is_equal_approx(target.speed_scale, 1.0), "al expirar SLOW restaura la velocidad")
	_check(effect.is_expired(), "el estado queda marcado como expirado")
	_cleanup(target)


func _test_stacking() -> void:
	var target := _spawn_target(Vector2.ZERO)
	var def := _definition(StatusEffectDefinition.Kind.SLOW, 3.0, 0.4)
	def.max_stacks = 2
	var effect := StatusEffect.apply_to(target, def)
	StatusEffect.apply_to(target, def)
	_check(effect.stacks == 2, "aplicar dos veces acumula hasta max_stacks")
	_check(is_equal_approx(target.speed_scale, 0.2), "dos acumulaciones de SLOW reducen más")
	StatusEffect.apply_to(target, def)
	_check(effect.stacks == 2, "max_stacks limita las acumulaciones")
	effect.step(4.0)
	_check(is_equal_approx(target.speed_scale, 1.0), "la acumulación expira y restaura la velocidad")
	_cleanup(target)


func _test_poison() -> void:
	var target := _spawn_target(Vector2.ZERO)
	var def := _definition(StatusEffectDefinition.Kind.POISON, 0.35, 0.0)
	def.damage_per_tick = 2.0
	def.tick_interval = 0.1
	var effect := StatusEffect.apply_to(target, def)
	effect.step(0.1)
	effect.step(0.1)
	effect.step(0.1)
	_check(is_equal_approx(target.damage_taken, 6.0), "POISON aplica daño por tick (%.1f)" % target.damage_taken)
	effect.step(0.1)
	_check(is_equal_approx(target.damage_taken, 6.0), "POISON deja de hacer daño al expirar")
	_cleanup(target)


func _test_pull() -> void:
	var source := _spawn_target(Vector2(100, 0))
	var target := _spawn_target(Vector2.ZERO)
	var def := _definition(StatusEffectDefinition.Kind.PULL, 0.5, 1.0)
	var effect := StatusEffect.apply_to(target, def, source)
	_check(target.pull.x > 0.0, "PULL empuja hacia la fuente")
	_check(target.pull.y == 0.0, "PULL no desplaza en vertical si la fuente está alineada")
	effect.step(0.6)
	_check(target.pull == Vector2.ZERO, "al expirar PULL deja de arrastrar")
	_cleanup(source)
	_cleanup(target)


func _test_disoriented() -> void:
	var target := _spawn_target(Vector2.ZERO)
	var effect := StatusEffect.apply_to(target, _definition(StatusEffectDefinition.Kind.DISORIENT, 0.2, 0.0))
	_check(target.disoriented, "DISORIENT activa la bandera")
	effect.step(0.3)
	_check(not target.disoriented, "DISORIENT se limpia al expirar")
	_cleanup(target)


func _test_player_adapter() -> void:
	var player := preload("res://scripts/player.gd").new()
	add_child(player)
	var effect := player.apply_status(_definition(StatusEffectDefinition.Kind.SLOW, 0.5, 0.5))
	_check(effect != null, "el jugador expone apply_status")
	_check(is_equal_approx(player.status_speed_scale, 0.5), "el adaptador del jugador aplica SLOW")
	effect.step(0.6)
	_check(is_equal_approx(player.status_speed_scale, 1.0), "el adaptador del jugador restaura la velocidad")
	_cleanup(player)
	await get_tree().process_frame


func _definition(kind: StatusEffectDefinition.Kind, duration: float, magnitude: float) -> StatusEffectDefinition:
	var def := StatusEffectDefinition.new()
	def.id = StringName("test_%d" % kind)
	def.kind = kind
	def.duration = duration
	def.magnitude = magnitude
	def.max_stacks = 1
	def.tick_interval = 0.1
	return def


func _spawn_target(at: Vector2) -> Node2D:
	var target := preload("res://tests/status_probe.gd").new()
	target.position = at
	add_child(target)
	return target


func _cleanup(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
