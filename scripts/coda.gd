extends Node
## Coda: enlace tactico activo de la Agente Fenix.
##
## Funciona desde ahora con los enemigos de la demo. Los contenidos futuros
## solo deben usar los grupos `heavy_enemies`, `minibosses`, `bosses` o
## `vulnerable_bosses` para recibir alertas especificas sin modificar este nodo.

signal tactical_alert(text: String)

var player: Node2D
var level: Node2D
var scan_timer := 0.0
var horde_alerted := false
var pressure_hint_ready := true
var seen_threats: Dictionary = {}
var priority_target: Node2D


func observe(target_player: Node2D, target_level: Node2D) -> void:
	if is_instance_valid(priority_target):
		priority_target.remove_from_group("coda_priority")
	player = target_player
	level = target_level
	horde_alerted = false
	pressure_hint_ready = true
	seen_threats.clear()
	priority_target = null


func _process(delta: float) -> void:
	scan_timer = maxf(scan_timer - delta, 0.0)
	if scan_timer > 0.0 or not is_instance_valid(player):
		return
	scan_timer = 0.35
	_scan_threats()


func _scan_threats() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	_mark_priority_target(enemies)
	if enemies.size() >= 4 and not horde_alerted:
		horde_alerted = true
		_alert("Coda: horda numerosa detectada")
	elif enemies.size() < 3:
		horde_alerted = false

	_scan_group("heavy_enemies", "Coda: unidad pesada entrando en escena")
	_scan_group("minibosses", "Coda: minijefe detectado")
	_scan_group("bosses", "Coda: jefe de acto detectado")
	_scan_group("vulnerable_bosses", "Coda: ventana vulnerable, usa Fenix Ascendente")

	var nearby := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) <= 82.0:
			nearby += 1
	var resources: Dictionary = player.get_combat_resources() if player.has_method("get_combat_resources") else {}
	if (
		nearby >= 3
		and resources.get("detonation_unlocked", false)
		and float(resources.get("detonation", 0.0)) >= float(resources.get("detonation_max", 100.0))
		and pressure_hint_ready
	):
		pressure_hint_ready = false
		_alert("Coda: estas rodeada, Detonacion Fenix recomendada [E]")
	elif nearby < 2:
		pressure_hint_ready = true


func _mark_priority_target(enemies: Array[Node]) -> void:
	var candidate: Node2D
	for group_name in ["bosses", "minibosses", "heavy_enemies"]:
		for threat in get_tree().get_nodes_in_group(group_name):
			if threat is Node2D and is_instance_valid(threat):
				candidate = threat
				break
		if candidate:
			break
	if candidate == null:
		var best_distance := INF
		for enemy in enemies:
			if enemy is not Node2D or not is_instance_valid(enemy):
				continue
			var distance: float = enemy.global_position.distance_to(player.global_position)
			if distance < best_distance:
				best_distance = distance
				candidate = enemy
	if priority_target == candidate:
		return
	if is_instance_valid(priority_target):
		priority_target.remove_from_group("coda_priority")
	priority_target = candidate
	if is_instance_valid(priority_target):
		priority_target.add_to_group("coda_priority")


func _scan_group(group_name: String, text: String) -> void:
	for threat in get_tree().get_nodes_in_group(group_name):
		if not is_instance_valid(threat):
			continue
		var threat_id := threat.get_instance_id()
		if seen_threats.has(threat_id):
			continue
		seen_threats[threat_id] = true
		_alert(text)


func _alert(text: String) -> void:
	GameState.message.emit(text)
	tactical_alert.emit(text)
