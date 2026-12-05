class_name DashAttackDefinition
extends AttackDefinition
## Embestida o picada con desplazamiento.
##
## El hitbox heredado se mantiene activo solo durante el desplazamiento. Si
## `stop_on_wall` es verdadero, el cuerpo se detiene al chocar; si no, el dash
## usa `move_and_collide` sin respuesta física.

@export var dash_distance: float = 120.0
@export var dash_duration_beats: float = 0.5
@export var stop_on_wall: bool = true
@export var diagonal: bool = false
@export var landing_telegraph: TelegraphDefinition


func validate() -> PackedStringArray:
	var errors := super.validate()
	if dash_distance <= 0.0:
		errors.append("%s: dash_distance debe ser > 0" % id)
	if dash_duration_beats <= 0.0:
		errors.append("%s: dash_duration_beats debe ser > 0" % id)
	return errors
