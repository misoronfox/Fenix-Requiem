class_name StatusEffectDefinition
extends Resource
## Estado alterado que un ataque o proyectil puede aplicar al jugador.
##
## El enemigo llama `player.apply_status(effect)` si existe. Si el jugador no
## implementa esa API, solo se aplica el daño y se registra una advertencia una
## vez por enemigo.

enum Kind { SLOW, POISON, DISORIENT, PULL, BURN }

@export var id: StringName
@export var kind: Kind = Kind.SLOW
@export var duration: float = 1.5
@export var magnitude: float = 0.4
@export var max_stacks: int = 1
@export var tick_interval: float = 0.5
@export var damage_per_tick: float = 0.0
@export var color: Color = Color.WHITE
@export var icon: Texture2D
