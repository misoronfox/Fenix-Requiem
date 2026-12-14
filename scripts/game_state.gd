extends Node
## Estado global: atributos ARPG de la Agente, habilidades desbloqueadas y controles.

signal stats_changed
signal message(text: String)
signal grade_registered(grade: int)

var max_hp := 100
var hp := 100
var damage := 10.0
var timing_bonus := 0.0      # amplía la ventana de acierto (segundos)
var slow_max := 2.5          # segundos de "Tempo Lento" disponibles
var slow_energy := 2.5
var echoes := 0              # monedas de oro del submundo (moneda de mejora)
var combo := 0
var abilities := {
	"double_jump": false,
	"detonation": false,
	"tactical_headphones": false,
	"propulsor_boots": false,
	"reinforced_suit": false,
	"resonant_dagger": false,
	"fireproof_bracers": false,
	"phoenix_overload": false,
}
var near_altar := false
var reduced_flash := false   # accesibilidad: atenúa destellos y pulsos intensos (F6-03)

const UPGRADES := {
	"damage": {"name": "Filo: +5 de daño", "cost": 30},
	"timing": {"name": "Oído absoluto: ventana de ritmo más amplia", "cost": 30},
	"slow": {"name": "Tempo Lento: +1 s de ralentización", "cost": 30},
}


func _ready() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind("block", [KEY_DOWN])
	_bind("attack", [KEY_J, KEY_Z])
	_bind("heavy", [KEY_K, KEY_X])
	_bind("slow", [KEY_L, KEY_SHIFT])
	_bind("dash", [KEY_Q])
	_bind("detonation", [KEY_E])
	_bind("ultimate", [KEY_R])
	_bind("buy_1", [KEY_1])
	_bind("buy_2", [KEY_2])
	_bind("buy_3", [KEY_3])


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


## Cuatro niveles de adrenalina, uno por cada tres golpes ritmicos encadenados.
func adrenaline_level() -> int:
	return mini(int(combo / 3.0), 4)


func is_max_adrenaline() -> bool:
	return adrenaline_level() >= 4


func add_echoes(amount: int) -> void:
	echoes += amount
	stats_changed.emit()


func damage_player(amount: int) -> void:
	hp = max(hp - amount, 0)
	if abilities.reinforced_suit:
		combo = maxi(combo - 3, 0)
	else:
		combo = 0
	stats_changed.emit()


func buy(key: String) -> void:
	var up: Dictionary = UPGRADES[key]
	if echoes < up.cost:
		message.emit("No tienes oro suficiente (%d)" % up.cost)
		return
	echoes -= up.cost
	match key:
		"damage":
			damage += 5.0
		"timing":
			timing_bonus += 0.03
		"slow":
			slow_max += 1.0
			slow_energy = slow_max
	hp = max_hp
	message.emit("Mejora obtenida: " + up.name)
	stats_changed.emit()
