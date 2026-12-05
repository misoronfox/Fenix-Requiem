class_name AttackFactory
extends RefCounted
## Resuelve el runner polimórfico de una `AttackDefinition` (F1-07).
##
## Se separa de `AttackBase` para evitar referencias cíclicas entre una clase y
## sus subclases. Si `runner_scene` está definido, se respeta; si no, se elige
## la subclase según el tipo de definición.


static func create(attack: AttackDefinition) -> AttackBase:
	if attack == null:
		return null
	if attack.runner_scene != null:
		var node := attack.runner_scene.instantiate()
		if node is AttackBase:
			return node as AttackBase
		push_warning("%s: runner_scene no es AttackBase" % attack.id)
		node.queue_free()
		return null
	if attack is MeleeArcAttackDefinition:
		return MeleeArcAttack.new()
	if attack is SlamAttackDefinition:
		return SlamAttack.new()
	if attack is LineAttackDefinition:
		return LineAttack.new()
	if attack is ProjectileAttackDefinition:
		return ProjectileAttack.new()
	if attack is DashAttackDefinition:
		return DashAttack.new()
	if attack is ComboAttackDefinition:
		return ComboAttack.new()
	if attack is TeleportAttackDefinition:
		return TeleportAttack.new()
	push_warning("%s: sin runner para este tipo de ataque" % attack.id)
	return null
