class_name LineAttackDefinition
extends AttackDefinition
## Ataque en línea recta (barrido, aliento, látigo largo).
##
## Las dimensiones se leen de `hitbox.size`: `x` es el largo y `y` el grosor.
## `pull_force` arrastra al objetivo hacia el atacante; `pierce_walls` decide si
## la línea se recorta con un raycast.

@export var pull_force: float = 0.0
@export var pierce_walls: bool = false


func line_length() -> float:
	return hitbox.size.x if hitbox else 0.0


func line_width() -> float:
	return hitbox.size.y if hitbox else 0.0


func validate() -> PackedStringArray:
	var errors := super.validate()
	if hitbox and (hitbox.size.x <= 0.0 or hitbox.size.y <= 0.0):
		errors.append("%s: hitbox.size debe ser positiva" % id)
	if pull_force < 0.0:
		errors.append("%s: pull_force negativo" % id)
	return errors
