extends Node
## Coda: enlace tactico activo de la Agente Fenix.
##
## Funciona desde ahora con los enemigos de la demo y niveles basados en
## `LevelTemplate`. Los contenidos futuros solo deben usar los grupos
## `heavy_enemies`, `minibosses`, `bosses` o `vulnerable_bosses` para recibir
## alertas especificas y lineas de voz sin modificar este nodo.

signal tactical_alert(text: String)

const RADAR_RANGE := 380.0
const VOICE_COOLDOWN := 0.45
const SAME_VOICE_COOLDOWN := 1.2
const LOW_HP_RATIO := 0.30

const SFX_PATHS := {
	"confirmar": "res://assets/audio/coda/confirmar.wav",
	"entendido": "res://assets/audio/coda/entendido.wav",
	"alerta": "res://assets/audio/coda/alerta.wav",
	"objetivo": "res://assets/audio/coda/objetivo.wav",
	"cuidado": "res://assets/audio/coda/cuidado.wav",
	"ruta_libre": "res://assets/audio/coda/ruta_libre.wav",
	"senal_perdida": "res://assets/audio/coda/senal_perdida.wav",
	"buen_trabajo": "res://assets/audio/coda/buen_trabajo.wav",
}

const SFX_PRIORITY := {
	"entendido": 1,
	"confirmar": 1,
	"ruta_libre": 1,
	"objetivo": 2,
	"alerta": 2,
	"cuidado": 3,
	"buen_trabajo": 4,
	"senal_perdida": 4,
}

var player: Node2D
var level: Node2D
var scan_timer := 0.0
var horde_alerted := false
var pressure_hint_ready := true
var low_hp_alerted := false
var had_active_threats := false
var seen_threats: Dictionary = {}
var priority_target: Node2D
var sfx_player: AudioStreamPlayer
var coda_sfx: Dictionary = {}

var _voice_cd := 0.0
var _same_voice_cd := 0.0
var _last_voice_key := ""
var _last_priority := 0
var _last_known_hp := -1


func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "CodaSFX"
	sfx_player.volume_db = -2.0
	sfx_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx_player)
	for sfx_name in SFX_PATHS:
		var stream := _load_sfx(SFX_PATHS[sfx_name])
		if stream != null:
			coda_sfx[sfx_name] = stream
	_connect_global_signals()


func _exit_tree() -> void:
	_disconnect_player_signals()
	_disconnect_global_signals()
	if sfx_player != null:
		sfx_player.stop()
		sfx_player.stream = null
	coda_sfx.clear()


func _load_sfx(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	var global_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) or FileAccess.file_exists(global_path):
		return AudioStreamWAV.load_from_file(global_path)
	return null


func observe(target_player: Node2D, target_level: Node2D) -> void:
	_disconnect_player_signals()
	if is_instance_valid(priority_target):
		priority_target.remove_from_group("coda_priority")
	player = target_player
	level = target_level
	horde_alerted = false
	pressure_hint_ready = true
	low_hp_alerted = false
	had_active_threats = false
	seen_threats.clear()
	priority_target = null
	_last_known_hp = GameState.hp
	_connect_player_signals()


func _process(delta: float) -> void:
	_voice_cd = maxf(_voice_cd - delta, 0.0)
	_same_voice_cd = maxf(_same_voice_cd - delta, 0.0)
	if _voice_cd <= 0.0 and (sfx_player == null or not sfx_player.playing):
		_last_priority = 0
	scan_timer = maxf(scan_timer - delta, 0.0)
	if scan_timer > 0.0 or not is_instance_valid(player):
		return
	scan_timer = 0.35
	_scan_threats()


func _scan_threats() -> void:
	if not is_instance_valid(player):
		return
	var enemies := _get_active_threats_in_group("enemies")
	_mark_priority_target(enemies)
	if not enemies.is_empty():
		had_active_threats = true
	elif had_active_threats:
		had_active_threats = false
		horde_alerted = false
		_alert("Coda: amenazas neutralizadas, ruta libre", "ruta_libre")
		return

	if enemies.size() >= 4 and not horde_alerted:
		horde_alerted = true
		_alert("Coda: horda numerosa detectada", "alerta")
	elif enemies.size() < 3:
		horde_alerted = false

	_scan_group("heavy_enemies", "Coda: unidad pesada entrando en escena", "objetivo")
	_scan_group("minibosses", "Coda: minijefe detectado", "alerta")
	_scan_group("bosses", "Coda: jefe de acto detectado", "alerta")
	_scan_group("vulnerable_bosses", "Coda: ventana vulnerable, usa Fenix Ascendente", "objetivo")

	var nearby := 0
	for enemy in enemies:
		if enemy.global_position.distance_to(player.global_position) <= 82.0:
			nearby += 1
	var resources: Dictionary = player.get_combat_resources() if player.has_method("get_combat_resources") else {}
	if (
		nearby >= 3
		and resources.get("detonation_unlocked", false)
		and float(resources.get("detonation", 0.0)) >= float(resources.get("detonation_max", 100.0))
		and pressure_hint_ready
	):
		pressure_hint_ready = false
		_alert("Coda: estas rodeada, Detonacion Fenix recomendada [E]", "cuidado")
	elif nearby < 2:
		pressure_hint_ready = true


func _is_active_threat(node: Node) -> bool:
	if node is not Node2D or not is_instance_valid(node):
		return false
	var threat := node as Node2D
	if not threat.is_visible_in_tree() or threat.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if is_instance_valid(player) and threat.global_position.distance_to(player.global_position) > RADAR_RANGE:
		return false
	return true


func _get_active_threats_in_group(group_name: String) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group(group_name):
		if _is_active_threat(node):
			result.append(node as Node2D)
	return result


func _mark_priority_target(enemies: Array[Node2D]) -> void:
	var candidate: Node2D
	for group_name in ["bosses", "minibosses", "heavy_enemies"]:
		var threats := _get_active_threats_in_group(group_name)
		if not threats.is_empty():
			candidate = threats[0]
			break
	if candidate == null:
		var best_distance := INF
		for enemy in enemies:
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


func _scan_group(group_name: String, text: String, sfx_key: String) -> void:
	for threat in _get_active_threats_in_group(group_name):
		var threat_id := threat.get_instance_id()
		if seen_threats.has(threat_id):
			continue
		seen_threats[threat_id] = true
		_alert(text, sfx_key)


func _alert(text: String, sfx_key: String = "alerta") -> void:
	play_sfx(sfx_key)
	GameState.message.emit(text)
	tactical_alert.emit(text)


## Reproduce una linea de voz tactica de Coda respetando prioridad y antispam.
func play_sfx(sfx_key: String, force: bool = false) -> bool:
	if sfx_player == null or not coda_sfx.has(sfx_key):
		return false
	var stream: AudioStream = coda_sfx[sfx_key]
	if stream == null:
		return false
	var priority: int = int(SFX_PRIORITY.get(sfx_key, 1))
	if not force:
		if sfx_key == _last_voice_key and _same_voice_cd > 0.0:
			return false
		if _voice_cd > 0.0 and priority <= _last_priority:
			return false
	sfx_player.stream = stream
	sfx_player.play()
	_last_voice_key = sfx_key
	_last_priority = priority
	_voice_cd = VOICE_COOLDOWN
	_same_voice_cd = SAME_VOICE_COOLDOWN
	return true


func notify_checkpoint() -> void:
	play_sfx("confirmar")


func notify_revived() -> void:
	low_hp_alerted = false
	_last_known_hp = GameState.hp
	play_sfx("entendido")


func _connect_player_signals() -> void:
	if not is_instance_valid(player):
		return
	if player.has_signal("died") and not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	if player.has_signal("ability_unlocked") and not player.ability_unlocked.is_connected(_on_ability_unlocked):
		player.ability_unlocked.connect(_on_ability_unlocked)


func _disconnect_player_signals() -> void:
	if not is_instance_valid(player):
		return
	if player.has_signal("died") and player.died.is_connected(_on_player_died):
		player.died.disconnect(_on_player_died)
	if player.has_signal("ability_unlocked") and player.ability_unlocked.is_connected(_on_ability_unlocked):
		player.ability_unlocked.disconnect(_on_ability_unlocked)


func _connect_global_signals() -> void:
	if not GameState.message.is_connected(_on_game_message):
		GameState.message.connect(_on_game_message)
	if not GameState.stats_changed.is_connected(_on_stats_changed):
		GameState.stats_changed.connect(_on_stats_changed)
	if not EventBus.boss_engaged.is_connected(_on_boss_engaged):
		EventBus.boss_engaged.connect(_on_boss_engaged)
	if not EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.connect(_on_boss_defeated)
	if not EventBus.game_over.is_connected(_on_game_over):
		EventBus.game_over.connect(_on_game_over)


func _disconnect_global_signals() -> void:
	if GameState.message.is_connected(_on_game_message):
		GameState.message.disconnect(_on_game_message)
	if GameState.stats_changed.is_connected(_on_stats_changed):
		GameState.stats_changed.disconnect(_on_stats_changed)
	if EventBus.boss_engaged.is_connected(_on_boss_engaged):
		EventBus.boss_engaged.disconnect(_on_boss_engaged)
	if EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.disconnect(_on_boss_defeated)
	if EventBus.game_over.is_connected(_on_game_over):
		EventBus.game_over.disconnect(_on_game_over)


func _on_player_died() -> void:
	play_sfx("senal_perdida", true)


func _on_game_over() -> void:
	play_sfx("senal_perdida")


func _on_ability_unlocked(_ability: String) -> void:
	play_sfx("confirmar")


func _on_boss_engaged(_boss_name: String, _maximum: float) -> void:
	play_sfx("alerta")


func _on_boss_defeated() -> void:
	play_sfx("buen_trabajo", true)


func _on_stats_changed() -> void:
	var hp_now := GameState.hp
	var threshold := int(ceil(float(GameState.max_hp) * LOW_HP_RATIO))
	if hp_now > threshold:
		low_hp_alerted = false
	elif hp_now > 0 and (_last_known_hp < 0 or hp_now < _last_known_hp) and not low_hp_alerted:
		low_hp_alerted = true
		play_sfx("cuidado")
	_last_known_hp = hp_now


func _on_game_message(text: String) -> void:
	if text == "Coda: Detonacion Fenix lista [E]" or text == "Coda: Fenix Ascendente listo [R]":
		play_sfx("confirmar")
	elif text == "Coda: pulso de apoyo por combo perfecto":
		play_sfx("entendido")

