class_name ProjectileAttack
extends AttackBase
## Ataque de proyectiles (F1-06).
##
## En el primer instante de la fase `ACTIVE` dispara
## `ProjectileAttackDefinition.projectile_count` proyectiles con la dispersión
## configurada. No usa hitbox propio: `requires_hitbox()` es falso en los datos.
##
## Los proyectiles sobreviven al runner; por eso este ataque no los libera en
## `_cleanup()`.

signal projectiles_fired(projectiles: Array)

var _fired := false


func _spawn_hitbox() -> void:
	# Sin hitbox: el daño viaja en los proyectiles.
	pass


func _on_active_start() -> void:
	if _fired:
		return
	_fired = true
	fire()


## Dispara el patrón completo. Devuelve los proyectiles creados.
func fire() -> Array[Projectile]:
	var fired: Array[Projectile] = []
	var projectile_def := _projectile_definition()
	if projectile_def == null or attacker == null:
		return fired
	var parent := _projectile_parent()
	if parent == null:
		return fired

	var base := _base_direction()
	var attack_def := _projectile_attack_definition()
	var offset := attack_def.spawn_offset if attack_def != null else Vector2.ZERO
	var spawn := attacker.global_position + Vector2(offset.x * facing, offset.y)

	for index in attack_def.projectile_count:
		var angle := _spread_angle(_projectile_attack_definition(), index)
		var projectile := ProjectilePool.acquire(projectile_def.scene, parent)
		if projectile == null:
			continue
		projectile.configure(
			projectile_def,
			CollisionLayers.Team.ENEMY,
			base.rotated(angle),
			attacker,
			target
		)
		projectile.global_position = spawn
		projectile.damage_multiplier = damage_multiplier
		if _inherits_velocity() and attacker is CharacterBody2D:
			projectile.add_inherited_velocity((attacker as CharacterBody2D).velocity)
		fired.append(projectile)

	projectiles_fired.emit(fired)
	return fired


func _projectile_definition() -> ProjectileDefinition:
	var attack := _projectile_attack_definition()
	return attack.projectile if attack != null else null


func _projectile_attack_definition() -> ProjectileAttackDefinition:
	return definition as ProjectileAttackDefinition


func _inherits_velocity() -> bool:
	var attack := _projectile_attack_definition()
	return attack != null and attack.inherit_velocity


func _projectile_parent() -> Node:
	if attacker == null:
		return null
	return attacker.get_parent() if attacker.get_parent() != null else attacker


func _base_direction() -> Vector2:
	if definition != null and definition.aim == AttackDefinition.Aim.TARGET and target != null:
		var toward := target.global_position - attacker.global_position
		if toward.length_squared() > 0.0001:
			return toward.normalized()
	if definition != null and definition.aim == AttackDefinition.Aim.SELF:
		return Vector2.UP
	return Vector2(facing, 0.0)


func _spread_angle(attack: ProjectileAttackDefinition, index: int) -> float:
	if attack == null or attack.projectile_count <= 1 or attack.spread_degrees <= 0.0:
		return 0.0
	var spread := deg_to_rad(attack.spread_degrees)
	if attack.spread_mode == ProjectileAttackDefinition.SpreadMode.RANDOM:
		return randf_range(-spread * 0.5, spread * 0.5)
	var step := spread / float(attack.projectile_count - 1)
	return -spread * 0.5 + step * float(index)
