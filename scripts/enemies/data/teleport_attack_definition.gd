class_name TeleportAttackDefinition
extends AttackDefinition
## Ataque con teletransporte previo.
##
## El runner (F1-07) elige un destino detrás del objetivo, respeta los límites
## de la arena y aparece con la orientación correcta. El hitbox heredado se
## activa después de la reaparición.

@export var teleport_behind_target: bool = true
@export var teleport_distance: float = 32.0
@export var max_offset: float = 96.0
@export var invulnerable_during_teleport: bool = true


func validate() -> PackedStringArray:
	var errors := super.validate()
	if teleport_distance <= 0.0:
		errors.append("%s: teleport_distance debe ser > 0" % id)
	if max_offset < teleport_distance:
		errors.append("%s: max_offset debe ser >= teleport_distance" % id)
	return errors
