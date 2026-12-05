class_name EnemyDebugOverlay
extends CanvasLayer
## Overlay de depuración para enemigos (F1-12).
##
## Muestra ID, HP, estado, ataque actual, cooldown, posición y fase de jefe del
## enemigo seleccionado. Se puede fijar un objetivo o ciclar entre los enemigos
## del grupo `enemies`.

signal target_changed(enemy: EnemyBase)

const REFRESH_INTERVAL := 0.2

var target: EnemyBase

var _root: Control
var _label: Label
var _timer := 0.0


func _ready() -> void:
	layer = 21
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var panel := ColorRect.new()
	panel.position = Vector2(268, 8)
	panel.size = Vector2(204, 74)
	panel.color = Color(0.02, 0.02, 0.04, 0.78)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)

	_label = Label.new()
	_label.position = Vector2(273, 12)
	_label.size = Vector2(194, 66)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color("#9fe8ff"))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_label)
	_refresh()


func _process(delta: float) -> void:
	if _root == null or not _root.visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_INTERVAL
		_refresh()


func select(enemy: EnemyBase) -> void:
	target = enemy
	_refresh()
	target_changed.emit(target)


## Cicla al siguiente enemigo del grupo `enemies`.
func cycle_target() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		select(null)
		return
	var index := enemies.find(target)
	select(enemies[(index + 1) % enemies.size()] as EnemyBase)


func toggle() -> void:
	if _root != null:
		_root.visible = not _root.visible


func is_shown() -> bool:
	return _root != null and _root.visible


func current_text() -> String:
	return _label.text if _label != null else ""


func _refresh() -> void:
	if _label == null:
		return
	if target == null or not is_instance_valid(target):
		target = _first_enemy()
	if target == null:
		_label.text = "SIN OBJETIVO\nF5: siguiente enemigo\nF6: ocultar overlay"
		return

	var def := target.definition
	var id := String(def.id) if def != null else String(target.name)
	var lines := PackedStringArray()
	lines.append("%s [%s]" % [id, target.state_label()])
	lines.append("HP %.0f/%.0f  pos (%.0f, %.0f)" % [
		target.hp, target.max_hp, target.global_position.x, target.global_position.y
	])
	var attack := target.current_attack
	var attack_name := String(attack.id) if attack != null else "—"
	lines.append("Ataque: %s  cd %.2fs" % [attack_name, target.cooldown_left(attack)])
	if target is BossEnemy:
		var boss := target as BossEnemy
		lines.append("Fase %d/%d · %s%s" % [
			boss.phase_index + 1,
			boss.phase_count(),
			boss.phase_label(),
			" · INVULNERABLE" if boss.invulnerable else "",
		])
	else:
		lines.append("F5: siguiente · F6: ocultar")
	_label.text = "\n".join(lines)


func _first_enemy() -> EnemyBase:
	return get_tree().get_first_node_in_group("enemies") as EnemyBase
