class_name StatusEffect
extends Node
## Estado alterado activo sobre un objetivo (F1-08).
##
## Se crea con `StatusEffect.apply_to(target, definition, source)`. El nodo vive
## como hijo del objetivo y controla duración, acumulaciones, daño periódico y
## modificadores de movimiento.
##
## Los modificadores se aplican por una API opcional que el objetivo puede
## implementar:
## - `set_status_speed_scale(value: float)`
## - `set_status_pull(velocity: Vector2)`
## - `set_status_disoriented(value: bool)`
##
## Si el objetivo no expone esos métodos, el estado alterado solo hace daño
## (o no hace nada visible), sin romper el combate.

signal expired(effect: StatusEffect)
signal ticked(effect: StatusEffect, damage: float)

const PULL_SPEED_SCALE := 120.0

var definition: StatusEffectDefinition
var source: Node2D
var stacks := 1
var remaining := 0.0

var _tick_left := 0.0


## Aplica o refresca un estado sobre `target`. Reutiliza uno existente con el
## mismo `id` y suma una acumulación hasta `max_stacks`.
static func apply_to(target: Node, def: StatusEffectDefinition, status_source: Node2D = null) -> StatusEffect:
	if target == null or def == null or not is_instance_valid(target):
		return null
	for child in target.get_children():
		if child is StatusEffect and child.definition != null and child.definition.id == def.id:
			(child as StatusEffect).add_stack(def)
			return child as StatusEffect
	var effect := StatusEffect.new()
	effect.definition = def
	effect.source = status_source
	effect.name = "Status_%s" % (String(def.id) if def.id != &"" else str(def.get_instance_id()))
	target.add_child(effect)
	return effect


func _ready() -> void:
	if definition == null:
		queue_free()
		return
	remaining = maxf(definition.duration, 0.01)
	_tick_left = maxf(definition.tick_interval, 0.05)
	_refresh_effects()


func _physics_process(delta: float) -> void:
	step(delta)


## Avanza el estado. Público para pruebas deterministas.
func step(delta: float) -> void:
	if definition == null:
		_expire()
		return
	remaining -= delta
	if remaining <= 0.0:
		_expire()
		return
	_tick(delta)
	_refresh_effects()


func add_stack(def: StatusEffectDefinition) -> void:
	if def == null:
		return
	stacks = mini(stacks + 1, maxi(def.max_stacks, 1))
	remaining = maxf(def.duration, 0.01)
	_refresh_effects()


func is_expired() -> bool:
	return remaining <= 0.0


func _tick(delta: float) -> void:
	if definition.kind != StatusEffectDefinition.Kind.POISON and definition.kind != StatusEffectDefinition.Kind.BURN:
		return
	if definition.damage_per_tick <= 0.0:
		return
	_tick_left -= delta
	while _tick_left <= 0.0:
		_tick_left += maxf(definition.tick_interval, 0.05)
		_deal_tick_damage()


func _deal_tick_damage() -> void:
	var damage := definition.damage_per_tick * stacks
	var target := get_parent()
	if target == null or not is_instance_valid(target):
		return
	if target.has_method("take_damage"):
		target.take_damage(int(round(damage)))
	elif target.has_method("hit"):
		target.hit(damage, 0.0, false)
	ticked.emit(self, damage)


func _refresh_effects() -> void:
	var target := get_parent()
	if target == null or not is_instance_valid(target):
		return
	var speed_scale := 1.0
	var pull := Vector2.ZERO
	var disoriented := false

	match definition.kind:
		StatusEffectDefinition.Kind.SLOW:
			speed_scale = 1.0 - clampf(definition.magnitude * float(stacks), 0.0, 0.9)
		StatusEffectDefinition.Kind.PULL:
			if source != null and is_instance_valid(source) and target is Node2D:
				var direction := source.global_position - (target as Node2D).global_position
				if direction.length_squared() > 0.0001:
					pull = direction.normalized() * definition.magnitude * PULL_SPEED_SCALE
		StatusEffectDefinition.Kind.DISORIENT:
			disoriented = true

	_set_speed_scale(target, speed_scale)
	_set_pull(target, pull)
	_set_disoriented(target, disoriented)


func _set_speed_scale(target: Node, value: float) -> void:
	if target.has_method("set_status_speed_scale"):
		target.set_status_speed_scale(value)


func _set_pull(target: Node, value: Vector2) -> void:
	if target.has_method("set_status_pull"):
		target.set_status_pull(value)


func _set_disoriented(target: Node, value: bool) -> void:
	if target.has_method("set_status_disoriented"):
		target.set_status_disoriented(value)


func _expire() -> void:
	remaining = 0.0
	var target := get_parent()
	if target != null and is_instance_valid(target):
		_set_speed_scale(target, 1.0)
		_set_pull(target, Vector2.ZERO)
		_set_disoriented(target, false)
	expired.emit(self)
	queue_free()
