class_name ProjectileAttackDefinition
extends AttackDefinition
## Disparo de uno o varios proyectiles.
##
## No duplica los datos del proyectil: `projectile` contiene escena, velocidad,
## daño, movimiento y estado. Aquí solo se define el patrón de disparo.

enum SpreadMode { EVEN, RANDOM }

@export var projectile: ProjectileDefinition
@export var projectile_count: int = 1
@export var spread_degrees: float = 0.0
@export var spread_mode: SpreadMode = SpreadMode.EVEN
@export var spawn_offset: Vector2 = Vector2(10, -6)
@export var inherit_velocity: bool = false


func requires_hitbox() -> bool:
	return false


func validate() -> PackedStringArray:
	var errors := super.validate()
	if projectile == null:
		errors.append("%s: projectile nulo" % id)
	else:
		errors.append_array(projectile.validate())
	if projectile_count < 1:
		errors.append("%s: projectile_count debe ser >= 1" % id)
	if spread_degrees < 0.0:
		errors.append("%s: spread_degrees negativo" % id)
	return errors
