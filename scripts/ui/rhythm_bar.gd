class_name RhythmBar
extends Control
## Barra inferior sincronizada con Conductor. Los pulsos avanzan hacia el
## centro y las bandas muestran las ventanas GOOD y PERFECT.

const COLOR_INK := Color("#0b0a12", 0.82)
const COLOR_LINE := Color("#f2f2f2", 0.55)
const COLOR_GOOD := Color("#4ff0ff", 0.28)
const COLOR_PERFECT := Color("#ffd23f", 0.45)
const COLOR_STRONG := Color("#d7263d")

var beat_flash := 0.0
var grade_text := ""
var grade_color := Color.WHITE
var grade_timer := 0.0
var font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	if not Conductor.beat.is_connected(_on_beat):
		Conductor.beat.connect(_on_beat)
	if not GameState.grade_registered.is_connected(_on_grade):
		GameState.grade_registered.connect(_on_grade)
	queue_redraw()


func _process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	beat_flash = maxf(beat_flash - real_delta * 5.0, 0.0)
	grade_timer = maxf(grade_timer - real_delta, 0.0)
	queue_redraw()


func _on_beat(_index: int) -> void:
	beat_flash = 1.0


func _on_grade(grade: int) -> void:
	grade_text = ["FUERA", "BIEN", "PERFECTO"][grade]
	grade_color = [Color("#7a7a8c"), Color("#4ff0ff"), Color("#ffd23f")][grade]
	grade_timer = 0.6


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5 + 1.0)
	var half_width := maxf(size.x * 0.5 - 8.0, 40.0)
	draw_rect(Rect2(0, 0, size.x, size.y), COLOR_INK)
	draw_rect(Rect2(center.x - 14.0, 2.0, 28.0, size.y - 4.0), COLOR_GOOD)
	draw_rect(Rect2(center.x - 5.0, 2.0, 10.0, size.y - 4.0), COLOR_PERFECT)
	draw_line(Vector2(7, center.y), Vector2(size.x - 7, center.y), COLOR_LINE, 1.0)

	var spb := maxf(Conductor.sec_per_beat, 0.001)
	var next_beat := ceilf(Conductor.song_position / spb)
	for index in 3:
		var progress := ((next_beat + index) * spb - Conductor.song_position) / spb
		var offset := progress * minf(42.0, half_width / 3.0)
		var strong := int(next_beat + index) % 4 == 0
		var color := COLOR_STRONG if strong else Color("#f2f2f2")
		var height := 10.0 if strong else 6.0
		draw_rect(Rect2(center.x - offset - 1.0, center.y - height * 0.5, 2, height), color)
		draw_rect(Rect2(center.x + offset - 1.0, center.y - height * 0.5, 2, height), color)

	var radius := 5.0 + beat_flash * 2.0
	draw_circle(center, radius, Color(0.84, 0.15, 0.24, 0.32 + beat_flash * 0.45))
	draw_arc(center, 5.0, 0.0, TAU, 16, Color("#f2f2f2"), 1.0)
	if grade_timer > 0.0:
		draw_string(font, Vector2(center.x - 35.0, -2.0), grade_text,
			HORIZONTAL_ALIGNMENT_CENTER, 70.0, 8, Color(grade_color, grade_timer / 0.6))
