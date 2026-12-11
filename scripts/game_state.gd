extends Node
## Estado global: atributos ARPG de la Agente, habilidades desbloqueadas y controles.

signal stats_changed
signal message(text: String)
signal grade_registered(grade: int)

var max_hp := 100
var hp := 100
var damage := 10.0
var timing_bonus := 0.0      # amplía la ventana de acierto (segundos)
var echoes := 0              # recompensa interna usada por enemigos y jefes
var combo := 0
var abilities := {
	# Excepcion temporal: se obtiene con el punto amarillo de la demo.
	"double_jump": false,
	"detonation": false,
	"tactical_headphones": false,
	"propulsor_boots": false,
	"reinforced_suit": false,
	"resonant_dagger": false,
	"fireproof_bracers": false,
	"phoenix_overload": false,
}
var reduced_flash := false   # accesibilidad: atenúa destellos y pulsos intensos (F6-03)

const ADRENALINE_HITS_PER_LEVEL := 3
const ADRENALINE_MAX_COMBO := 12


func _ready() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind("attack", [KEY_J, KEY_Z])
	_bind("dash", [KEY_Q])
	_bind("detonation", [KEY_E])
	_bind("ultimate", [KEY_R])


func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func register_grade(grade: int) -> void:
	if grade == Conductor.Grade.MISS:
		combo = 0
	else:
		combo += 1
	grade_registered.emit(grade)
	stats_changed.emit()


## La racha ritmica representa la adrenalina descrita en el documento.
func adrenaline_level() -> int:
	return mini(int(combo / float(ADRENALINE_HITS_PER_LEVEL)), int(ADRENALINE_MAX_COMBO / ADRENALINE_HITS_PER_LEVEL))


func adrenaline_ratio() -> float:
	return clampf(float(combo) / ADRENALINE_MAX_COMBO, 0.0, 1.0)


func is_max_adrenaline() -> bool:
	return combo >= ADRENALINE_MAX_COMBO


func add_echoes(amount: int) -> void:
	echoes += amount
	stats_changed.emit()


func damage_player(amount: int) -> void:
	hp = max(hp - amount, 0)
	if abilities.reinforced_suit:
		combo = maxi(combo - ADRENALINE_HITS_PER_LEVEL, 0)
	else:
		combo = 0
	stats_changed.emit()
