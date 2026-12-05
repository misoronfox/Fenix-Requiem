class_name AttackStep
extends Resource
## Paso de un combo: ataque hijo, espera y repeticiones.

@export var attack: AttackDefinition
@export var delay_beats: float = 0.0
@export_range(1, 8) var repeat: int = 1
