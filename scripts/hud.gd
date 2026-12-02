extends Control
## HUD: vida, Tempo, recursos del kit Fenix, oro, combo y barra de ritmo.

var grade_text := ""
var grade_color := Color.WHITE
var grade_timer := 0.0
var msg := ""
var msg_timer := 0.0
var level_name := ""
var beat_flash := 0.0
var font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	GameState.grade_registered.connect(_on_grade)
	GameState.message.connect(show_message)
	Conductor.beat.connect(func(_b): beat_flash = 1.0)


func show_message(text: String) -> void:
	msg = text
	msg_timer = 3.0


func _on_grade(grade: int) -> void:
	grade_text = ["FUERA DE RITMO", "BIEN", "¡PERFECTO!"][grade]
	grade_color = [Color("#7a7a8c"), Color("#f2f2f2"), Color("#ffd23f")][grade]
	grade_timer = 0.6


func _process(delta: float) -> void:
	var real := delta / Engine.time_scale
	grade_timer = maxf(grade_timer - real, 0.0)
	msg_timer = maxf(msg_timer - real, 0.0)
	beat_flash = maxf(beat_flash - real * 5.0, 0.0)
	queue_redraw()


func _text(pos: Vector2, t: String, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(font, pos + Vector2(1, 1), t, align, w, size, Color(0, 0, 0, c.a))
	draw_string(font, pos, t, align, w, size, c)


func _draw() -> void:
	var vw := get_viewport_rect().size.x
	var vh := get_viewport_rect().size.y
	# Vida y Tempo Lento
	draw_rect(Rect2(8, 8, 102, 8), Color("#0b0a12"))
	draw_rect(Rect2(9, 9, 100.0 * GameState.hp / GameState.max_hp, 6), Color("#d7263d"))
	draw_rect(Rect2(8, 18, 102, 5), Color("#0b0a12"))
	draw_rect(Rect2(9, 19, 100.0 * GameState.slow_energy / GameState.slow_max, 3), Color("#4ff0ff"))
	_text(Vector2(8, 34), "Oro: %d" % GameState.echoes, 10, Color("#4ff0ff"))
	_text(Vector2(8, 46), "Adrenalina", 8, Color("#ffd23f"))
	for level in 4:
		var active := level < GameState.adrenaline_level()
		draw_rect(Rect2(67 + level * 11, 39, 9, 5), Color("#ff8a3d") if active else Color("#302638"))
	_text(Vector2(vw - 208, 16), level_name, 10, Color("#f2f2f2"), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	if Conductor.speed < 1.0:
		_text(Vector2(8, 70), "TEMPO LENTO", 8, Color("#4ff0ff"))
	if GameState.combo > 1:
		_text(Vector2(vw - 208, 32), "Combo x%d" % GameState.combo, 12, Color("#ffd23f"), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_combat_resources"):
		var resources: Dictionary = player.get_combat_resources()
		var ultimate_ratio: float = resources.ultimate / resources.ultimate_max
		_text(Vector2(vw - 208, 46), "[R] Fenix %d%%" % int(ultimate_ratio * 100.0), 9, Color("#ff8a3d"), HORIZONTAL_ALIGNMENT_RIGHT, 200)
		draw_rect(Rect2(vw - 108, 49, 100, 3), Color("#0b0a12"))
		draw_rect(Rect2(vw - 107, 50, 98.0 * ultimate_ratio, 1), Color("#ff8a3d"))
		if resources.detonation_unlocked:
			var detonation_ratio: float = resources.detonation / resources.detonation_max
			_text(Vector2(vw - 208, 59), "[E] Detonacion %d%%" % int(detonation_ratio * 100.0), 9, Color("#ffd23f"), HORIZONTAL_ALIGNMENT_RIGHT, 200)
		else:
			_text(Vector2(vw - 208, 59), "[E] Detonacion bloqueada", 8, Color("#7a7a8c"), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_text(Vector2(8, 58), "[J] Combo  [Q] Emboscada", 8, Color("#f2f2f2"))

	# Barra de ritmo: los pulsos se acercan al centro desde ambos lados
	var cx := vw * 0.5
	var by := vh - 22.0
	draw_rect(Rect2(cx - 130, by - 1, 260, 2), Color(1, 1, 1, 0.25))
	var spb := Conductor.sec_per_beat
	var next_beat := ceilf(Conductor.song_position / spb)
	for k in 3:
		var t := ((next_beat + k) * spb - Conductor.song_position) / spb
		var off := t * 40.0
		var strong := int(next_beat + k) % 4 == 0
		var mc := Color("#d7263d") if strong else Color("#f2f2f2")
		var mh := 10.0 if strong else 6.0
		draw_rect(Rect2(cx - off - 1, by - mh * 0.5, 2, mh), mc)
		draw_rect(Rect2(cx + off - 1, by - mh * 0.5, 2, mh), mc)
	var r := 6.0 + beat_flash * 3.0
	draw_circle(Vector2(cx, by), r, Color(0.84, 0.15, 0.24, 0.35 + beat_flash * 0.5))
	draw_arc(Vector2(cx, by), 6.0, 0, TAU, 16, Color("#f2f2f2"), 1.0)

	if grade_timer > 0.0:
		_text(Vector2(cx - 100, by - 14), grade_text, 12, Color(grade_color, grade_timer / 0.6), HORIZONTAL_ALIGNMENT_CENTER, 200)
	if msg_timer > 0.0:
		_text(Vector2(cx - 220, 72), msg, 11, Color(1, 1, 1, minf(msg_timer, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, 440)

	# Menú del armero (componente ARPG)
	if GameState.near_altar:
		draw_rect(Rect2(cx - 150, 84, 300, 66), Color(0.04, 0.04, 0.07, 0.85))
		_text(Vector2(cx - 140, 98), "ARMERO  (Oro: %d)" % GameState.echoes, 10, Color("#4ff0ff"))
		var i := 1
		for key in GameState.UPGRADES:
			var up: Dictionary = GameState.UPGRADES[key]
			_text(Vector2(cx - 140, 98 + i * 14), "[%d] %s  — %d" % [i, up.name, up.cost], 10, Color("#f2f2f2"))
			i += 1
