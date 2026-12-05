class_name BossPhase
extends Resource
## Fase de un jefe o minijefe.
##
## Las fases se ordenan de mayor a menor `hp_threshold`. El jefe cambia cuando
## `hp / max_hp <= hp_threshold`. `max_repeats` limita cuántas veces seguidas
## puede salir el mismo ataque.

@export var display_name: String = ""
@export_range(0.0, 1.0) var hp_threshold: float = 1.0
@export var attacks: Array[AttackDefinition] = []
@export var move_speed_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var cooldown_multiplier: float = 1.0
@export var transition_beats: float = 2.0
@export var invulnerable_during_transition: bool = true
@export var music_intensity: float = 1.0
@export var telegraph_color_override: Color = Color.TRANSPARENT
@export_range(1, 8) var max_repeats: int = 2


func validate(phase_index: int) -> PackedStringArray:
	var errors := PackedStringArray()
	var label := "BossPhase[%d]" % phase_index
	if hp_threshold < 0.0 or hp_threshold > 1.0:
		errors.append("%s: hp_threshold fuera de [0, 1]" % label)
	if attacks.is_empty():
		errors.append("%s: sin ataques" % label)
	if move_speed_multiplier <= 0.0 or damage_multiplier <= 0.0 or cooldown_multiplier <= 0.0:
		errors.append("%s: multiplicadores deben ser > 0" % label)
	if transition_beats < 0.0:
		errors.append("%s: transition_beats negativo" % label)
	for attack in attacks:
		if attack == null:
			errors.append("%s: ataque nulo" % label)
		else:
			errors.append_array(attack.validate())
	return errors
