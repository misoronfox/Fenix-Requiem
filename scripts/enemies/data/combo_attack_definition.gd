class_name ComboAttackDefinition
extends AttackDefinition
## Secuencia de ataques hijos con esperas en beats.
##
## El runner de combo (F1-07) ejecuta cada paso en orden. Los ataques hijos
## conservan su propia telegrafía y ventana activa; el combo solo los encadena.

@export var steps: Array[AttackStep] = []


func requires_hitbox() -> bool:
	return false


func validate() -> PackedStringArray:
	var errors := super.validate()
	if steps.is_empty():
		errors.append("%s: combo sin pasos" % id)
	for index in steps.size():
		var step := steps[index]
		if step == null or step.attack == null:
			errors.append("%s: paso %d sin ataque" % [id, index])
			continue
		if step.attack == self:
			errors.append("%s: combo recursivo en el paso %d" % [id, index])
			continue
		if step.delay_beats < 0.0:
			errors.append("%s: delay_beats negativo en el paso %d" % [id, index])
		errors.append_array(step.attack.validate())
	return errors
