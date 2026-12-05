class_name RewardService
extends RefCounted
## Entrega de recompensas de enemigos (F1-11).
##
## Centraliza echoes, desbloqueos de habilidad/mejora y mensajes de lore. Las
## recompensas `one_shot` se registran para no entregarse dos veces en la misma
## partida. `reset()` limpia ese registro (pruebas y nueva partida).

static var _delivered: Dictionary = {}


## Aplica `reward`. Devuelve `true` si se entregó en esta llamada.
## `player` es opcional; si falta, las recompensas de habilidad/mejora fallan
## con un aviso en vez de romper el combate.
static func grant(reward: RewardDefinition, player: Node = null) -> bool:
	if reward == null:
		return false
	var key := _key(reward)
	if reward.one_shot and _delivered.has(key):
		return false

	match reward.kind:
		RewardDefinition.Kind.ECHOES:
			GameState.add_echoes(reward.amount)
		RewardDefinition.Kind.ABILITY, RewardDefinition.Kind.UPGRADE:
			if player == null or not player.has_method("unlock_progression_reward"):
				push_warning("RewardService: recompensa '%s' sin jugador compatible" % key)
				return false
			player.unlock_progression_reward(String(reward.payload))
		RewardDefinition.Kind.LORE:
			if not reward.message.is_empty():
				GameState.message.emit(reward.message)

	if reward.one_shot:
		_delivered[key] = true
	return true


static func has_delivered(reward: RewardDefinition) -> bool:
	if reward == null:
		return false
	return _delivered.has(_key(reward))


static func delivered_count() -> int:
	return _delivered.size()


## Limpia el registro de recompensas one-shot.
static func reset() -> void:
	_delivered.clear()


static func _key(reward: RewardDefinition) -> String:
	if reward.id != &"":
		return String(reward.id)
	return "%d:%s:%d:%s" % [reward.kind, String(reward.payload), reward.amount, reward.message]
