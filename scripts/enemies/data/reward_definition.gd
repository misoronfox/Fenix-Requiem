class_name RewardDefinition
extends Resource
## Recompensa que entrega un enemigo al morir.
##
## Para ABILITY/UPGRADE, `payload` debe coincidir con una clave de
## `GameState.abilities` (por ejemplo `tactical_headphones`). El servicio de
## recompensas busca al jugador y llama `unlock_progression_reward(payload)`.

enum Kind { ECHOES, ABILITY, UPGRADE, LORE }

@export var id: StringName
@export var kind: Kind = Kind.ECHOES
@export var amount: int = 0
@export var payload: StringName
@export var message: String = ""
@export var one_shot: bool = true
