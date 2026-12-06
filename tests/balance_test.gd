extends Node
## Auditoría de balance por acto para los 36 enemigos (F6-01).

var errors: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		push_error("TIMEOUT en balance_test")
		get_tree().quit(1)
	)
	var catalog := load("res://data/enemies/catalog.tres") as EnemyCatalog
	_check(catalog != null, "el catálogo se carga")
	if catalog == null:
		_finish()
		return
	_check(catalog.enemies.size() == 36, "el catálogo tiene 36 enemigos")

	var act_common_hp := {}
	var act_miniboss_hp := {}
	var act_boss_hp := {}

	for def in catalog.enemies:
		if def == null:
			continue
		var attacks := _collect_attacks(def)
		_check(not attacks.is_empty(), "%s tiene ataques" % def.id)
		for atk in attacks:
			var windup := atk.windup_beats
			var recover := atk.recover_beats
			if atk is ComboAttackDefinition:
				var combo := atk as ComboAttackDefinition
				if not combo.steps.is_empty():
					if combo.steps[0].attack != null:
						windup = maxf(windup, combo.steps[0].attack.windup_beats)
					var last_step := combo.steps[combo.steps.size() - 1]
					if last_step.attack != null:
						recover = maxf(recover, last_step.attack.recover_beats)
			_check(windup >= 0.35, "%s.%s tiene windup >= 0.35 beats (%.2f)" % [def.id, atk.id, windup])
			_check(recover >= 0.5, "%s.%s tiene ventana de castigo >= 0.5 beats (%.2f)" % [def.id, atk.id, recover])
			if def.role == EnemyDefinition.Role.COMMON and def.act == 1:
				_check(atk.damage <= 20.0, "Acto I común %s no mata de un golpe (dmg=%.1f)" % [def.id, atk.damage])

		if def.role == EnemyDefinition.Role.COMMON:
			if not act_common_hp.has(def.act):
				act_common_hp[def.act] = []
			act_common_hp[def.act].append(def.max_hp)
		elif def.role == EnemyDefinition.Role.MINIBOSS:
			act_miniboss_hp[def.act] = def.max_hp
		elif def.role == EnemyDefinition.Role.BOSS:
			act_boss_hp[def.act] = def.max_hp

	for act in range(1, 7):
		_check(act_common_hp.has(act) and act_common_hp[act].size() == 4, "Acto %d tiene 4 comunes" % act)
		_check(act_miniboss_hp.has(act), "Acto %d tiene minijefe" % act)
		_check(act_boss_hp.has(act), "Acto %d tiene jefe" % act)
		if act_miniboss_hp.has(act) and act_boss_hp.has(act):
			_check(act_boss_hp[act] > act_miniboss_hp[act], "Acto %d: jefe tiene más HP que minijefe" % act)

	_check(act_boss_hp.get(6, 0.0) > act_boss_hp.get(1, 0.0), "Randall Flagg tiene más HP que Krampus")
	_finish()


func _collect_attacks(def: EnemyDefinition) -> Array[AttackDefinition]:
	var result: Array[AttackDefinition] = []
	for atk in def.attacks:
		if atk != null:
			result.append(atk)
	for phase in def.phases:
		if phase == null:
			continue
		for atk in phase.attacks:
			if atk != null and not result.has(atk):
				result.append(atk)
	return result


func _finish() -> void:
	if errors.is_empty():
		print("BALANCE_TESTS_OK")
		get_tree().quit(0)
	else:
		for error in errors:
			push_error(error)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
