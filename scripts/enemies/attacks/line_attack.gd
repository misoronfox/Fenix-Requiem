class_name LineAttack
extends AttackBase
## Ataque en línea recta que sale del atacante hacia delante.
##
## `hitbox.size.x` es el largo y `hitbox.size.y` el grosor. El rectángulo se
## centra a media longitud en la dirección `facing`, de modo que nace en el
## atacante y no en su centro.

func configure_hitbox(hitbox: Hitbox) -> void:
	var hitbox_def := definition.hitbox
	if hitbox_def == null:
		return
	var length := hitbox_def.size.x
	var width := hitbox_def.size.y
	hitbox.position = Vector2(length * 0.5 * facing, hitbox_def.offset.y)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, width)
	_attach_shape(hitbox, rect)


func line_length() -> float:
	var line := definition as LineAttackDefinition
	return line.line_length() if line != null else 0.0
