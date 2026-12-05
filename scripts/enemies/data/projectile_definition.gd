class_name ProjectileDefinition
extends Resource
## Proyectil reutilizable. Es la única fuente de datos del proyectil; los
## ataques de proyectil solo eligen cuántos lanzan y con qué dispersión.

enum Motion { LINEAR, SINE, HOMING, ARC }

@export var id: StringName
@export var scene: PackedScene
@export var speed: float = 100.0
@export var lifetime: float = 4.0
@export var motion: Motion = Motion.LINEAR
@export var damage: float = 8.0
@export var knockback: float = 80.0
@export var status_effect: StatusEffectDefinition
@export var max_pierces: int = 0
@export var radius: float = 4.0
@export var color: Color = Color("#d7263d")
@export var gravity: float = 0.0
@export var homing_strength: float = 0.0
@export var sine_amplitude: float = 0.0
@export var sine_frequency: float = 1.0
@export var despawn_on_wall: bool = true

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("ProjectileDefinition: id vacío")
	if speed <= 0.0:
		errors.append("%s: speed debe ser > 0" % id)
	if lifetime <= 0.0:
		errors.append("%s: lifetime debe ser > 0" % id)
	if damage < 0.0:
		errors.append("%s: damage negativo" % id)
	return errors
