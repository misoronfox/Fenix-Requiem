class_name AttackDefinition
extends Resource
## Datos comunes de un ataque enemigo.
##
## Los tiempos se expresan en beats y se convierten a segundos con
## `Conductor.sec_per_beat`. La clase `AttackBase` (F1-05) ejecuta esta
## definición; aquí solo viven los datos reutilizables.
##
## `runner_scene` selecciona el runner polimórfico. Si es `null`, el enemigo
## puede usar un runner por defecto según el tipo de definición (F1-05).

enum Aim { TARGET, FACING, SELF }

@export var id: StringName
@export var display_name: String = ""
@export var runner_scene: PackedScene

@export_group("Tiempos en beats")
@export var windup_beats: float = 1.0
@export var active_beats: float = 0.25
@export var recover_beats: float = 1.0
@export var cooldown_beats: float = 2.0

@export_group("Impacto")
@export var damage: float = 5.0
@export var knockback: float = 80.0
@export var heavy: bool = false
@export var status_effect: StatusEffectDefinition
@export var hitbox: HitboxDefinition

@export_group("Rango y selección")
@export var aim: Aim = Aim.TARGET
@export var range_min: float = 0.0
@export var range_max: float = 40.0
@export_range(0.0, 100.0) var weight: float = 1.0

@export_group("Presentación")
@export var telegraph: TelegraphDefinition
@export var sfx: AudioStream
@export var vfx_scene: PackedScene


func total_beats() -> float:
	return maxf(windup_beats, 0.0) + maxf(active_beats, 0.0) + maxf(recover_beats, 0.0)


func active_start_beat() -> float:
	return maxf(windup_beats, 0.0)


func active_end_beat() -> float:
	return active_start_beat() + maxf(active_beats, 0.0)


func is_in_range(distance: float) -> bool:
	return distance >= range_min and distance <= range_max


## Validación básica compartida. Las subclases añaden sus propias reglas.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("AttackDefinition: id vacío")
	if display_name.is_empty():
		errors.append("%s: display_name vacío" % id)
	if runner_scene == null:
		errors.append("%s: runner_scene nulo" % id)
	if total_beats() <= 0.0:
		errors.append("%s: total_beats debe ser > 0" % id)
	if range_max < range_min:
		errors.append("%s: range_max < range_min" % id)
	if damage < 0.0:
		errors.append("%s: damage negativo" % id)
	if cooldown_beats < 0.0:
		errors.append("%s: cooldown_beats negativo" % id)
	if telegraph == null:
		errors.append("%s: telegraph nulo" % id)
	if hitbox == null and requires_hitbox():
		errors.append("%s: hitbox nulo" % id)
	return errors


## Las subclases sin hitbox propio (proyectiles) lo sobrescriben.
func requires_hitbox() -> bool:
	return true
