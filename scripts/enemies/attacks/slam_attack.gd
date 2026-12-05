class_name SlamAttack
extends AttackBase
## Golpe sísmico circular alrededor del punto de impacto.
##
## El radio sale de `SlamAttackDefinition.radius`, no del hitbox genérico. La
## onda de choque (`shockwave_scene`) se conectará en una tarea posterior; por
## ahora `shockwave_damage_multiplier` no se usa.

func configure_hitbox(hitbox: Hitbox) -> void:
	var slam := definition as SlamAttackDefinition
	var radius := slam.radius if slam != null else 20.0
	hitbox.position = Vector2.ZERO
	var circle := CircleShape2D.new()
	circle.radius = radius
	_attach_shape(hitbox, circle)
