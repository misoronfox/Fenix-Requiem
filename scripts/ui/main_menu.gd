extends Control
## Menú principal básico del Stage 1.
##
## Fondo dibujado por código (ciudad/neón), título y botones con foco inicial
## para teclado y gamepad. `Jugar` reinicia el estado de partida y carga el
## Stage 1; `Salir` cierra la aplicación.

const STAGE_1 := "res://scenes/levels/stage_1.tscn"
const COLOR_INK := Color("#07060d")
const COLOR_TEXT := Color("#f2f2f2")
const COLOR_CYAN := Color("#4ff0ff")
const COLOR_GOLD := Color("#ffd23f")
const COLOR_RED := Color("#d7263d")

var _play_button: Button
var _quit_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_build()
	call_deferred("_focus_play")


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, COLOR_INK)
	# Cielo degradado en bandas (estética 16 bits, sin assets obligatorios).
	for i in 9:
		var t := float(i) / 8.0
		draw_rect(
			Rect2(0, size.y * 0.42 * t, size.x, size.y * 0.42 / 8.0 + 1.0),
			COLOR_INK.lerp(Color("#231b3a"), t * 0.65)
		)
	# Siluetas de la ciudad portuaria.
	var base_y := size.y * 0.72
	for i in 14:
		var w := 18.0 + float((i * 37) % 26)
		var h := 34.0 + float((i * 53) % 70)
		var x := float(i) * (size.x / 13.0) - 10.0
		draw_rect(Rect2(x, base_y - h, w, h), Color("#120f1d"))
		for win in int(h / 14.0):
			draw_rect(Rect2(x + 5, base_y - h + 6 + win * 14, 3, 4), Color("#ffd23f", 0.16))
	# Muelle y línea de neón.
	draw_rect(Rect2(0, base_y, size.x, size.y - base_y), Color("#0b0913"))
	draw_rect(Rect2(0, base_y, size.x, 2), Color(COLOR_RED, 0.85))
	draw_rect(Rect2(0, base_y + 4, size.x, 1), Color(COLOR_CYAN, 0.35))


func _build() -> void:
	var title := _label("REQUIEM DE ACERO", 26, COLOR_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 44.0
	title.offset_bottom = 78.0
	add_child(title)

	var subtitle := _label("FÉNIX: RÉQUIEM  ·  ACTO I  ·  EL PUERTO", 9, COLOR_GOLD)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.anchor_left = 0.0
	subtitle.anchor_right = 1.0
	subtitle.offset_top = 78.0
	subtitle.offset_bottom = 92.0
	add_child(subtitle)

	var center := CenterContainer.new()
	center.anchor_left = 0.0
	center.anchor_right = 1.0
	center.anchor_top = 0.35
	center.anchor_bottom = 0.95
	add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)

	_play_button = _button("JUGAR", _on_play)
	box.add_child(_play_button)
	_quit_button = _button("SALIR", _on_quit)
	box.add_child(_quit_button)

	var hint := _label("WASD / Flechas · J atacar · K pesado · Q emboscada · R ascendente", 7, Color("#7a7a8c"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.offset_top = 232.0
	hint.offset_bottom = 244.0
	add_child(hint)

	var footer := _label("Godot 4.7 · 480x270", 7, Color("#4a3f66"))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.anchor_left = 1.0
	footer.anchor_right = 1.0
	footer.offset_left = -120.0
	footer.offset_right = -8.0
	footer.offset_top = 254.0
	footer.offset_bottom = 266.0
	add_child(footer)


func _focus_play() -> void:
	if _play_button != null:
		_play_button.grab_focus()


func _on_play() -> void:
	GameState.hp = GameState.max_hp
	GameState.combo = 0
	GameState.near_altar = false
	Conductor.set_speed(1.0)
	get_tree().paused = false
	get_tree().change_scene_to_file(STAGE_1)


func _on_quit() -> void:
	get_tree().quit(0)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 24)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_CYAN)
	button.add_theme_color_override("font_focus_color", COLOR_GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#181426")
	normal.border_color = Color("#4a3f66")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#241d38")
	hover.border_color = COLOR_CYAN
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color("#2a2140")
	focus.border_color = COLOR_GOLD
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("pressed", normal)
	button.pressed.connect(callback)
	return button
