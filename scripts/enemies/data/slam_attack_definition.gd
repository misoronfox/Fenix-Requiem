class_name SlamAttackDefinition
extends AttackDefinition
## Golpe sísmico en área alrededor del punto de impacto.
##
## La onda es opcional. Si `shockwave_scene` no es nulo, el runner la instancia
## en `shockwave_delay_beats`; si `shockwave_damage_multiplier > 0`, la onda
## también hace daño y debe estar telegrafiada.

@export var radius: float = 40.0
@export var shockwave_scene: PackedScene
@export var shockwave_delay_beats: float = 0.25
@export_range(0.0, 4.0) var shockwave_damage_multiplier: float = 0.0


func validate() -> PackedStringArray:
	var errors := super.validate()
	if radius <= 0.0:
		errors.append("%s: radius debe ser > 0" % id)
	if shockwave_delay_beats < 0.0:
		errors.append("%s: shockwave_delay_beats negativo" % id)
	return errors
