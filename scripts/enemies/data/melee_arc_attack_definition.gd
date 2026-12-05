class_name MeleeArcAttackDefinition
extends AttackDefinition
## Ataque cuerpo a cuerpo en arco delante del enemigo.
##
## El runner (F1-05) usa `arc_degrees` para orientar y dibujar el área; el
## tamaño y el desplazamiento salen de `hitbox`.

@export_range(1.0, 360.0) var arc_degrees: float = 90.0


func validate() -> PackedStringArray:
	var errors := super.validate()
	if arc_degrees <= 0.0 or arc_degrees > 360.0:
		errors.append("%s: arc_degrees fuera de (0, 360]" % id)
	return errors
