extends CanvasLayer
## HUD modular del juego.
##
## - Escucha `GameState.stats_changed` para vida/ecos (sin acoplarse al nivel).
## - Escucha `EventBus` para jefe, Game Over y Victoria.
## - Emite `retry_requested`, `restart_requested` y `menu_requested`; el nivel
##   decide cómo responder.
## - Todos los menús usan `process_mode = ALWAYS` y dan foco al primer botón
##   para que funcionen con mouse, teclado y gamepad.

signal retry_requested
signal restart_requested
signal menu_requested

enum UiState { PLAYING, PAUSED, GAME_OVER, VICTORY }

const COLOR_INK := Color("#0b0a12")
const COLOR_PANEL := Color("#141020", 0.92)
const COLOR_HP := Color("#d7263d")
const COLOR_BOSS := Color("#b93328")
const COLOR_CYAN := Color("#4ff0ff")
const COLOR_GOLD := Color("#ffd23f")
const COLOR_TEXT := Color("#f2f2f2")
const RhythmBarScript := preload("res://scripts/ui/rhythm_bar.gd")
const SlimProgressBarScript := preload("res://scripts/ui/slim_progress_bar.gd")

var _root: Control
var _hp_bar
var _hp_text: Label
var _echo_text: Label
var _item_text: Label
var _level_label: Label
var _rhythm_bar: RhythmBar
var _boss_panel: Control
var _boss_bar
var _boss_name: Label
var _boss_tween: Tween
var _pause_panel: Control
var _game_over_panel: Control
var _victory_panel: Control
var _resume_button: Button
var _retry_button: Button
var _state := UiState.PLAYING


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()
	_build_pause()
	_build_game_over()
	_build_victory()
	GameState.stats_changed.connect(_refresh_stats)
	EventBus.boss_engaged.connect(_on_boss_engaged)
	EventBus.boss_health_changed.connect(_on_boss_health)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.game_over.connect(show_game_over)
	EventBus.victory.connect(show_victory)
	_refresh_stats()


func set_level_title(text: String) -> void:
	if _level_label != null:
		_level_label.text = text


# --- Construcción ------------------------------------------------------------


func _build_hud() -> void:
	_hp_bar = _make_bar(Vector2(8, 7), Vector2(96, 5), COLOR_HP)
	_root.add_child(_hp_bar)

	_hp_text = _make_label("HP 100/100", 8, COLOR_TEXT)
	_hp_text.position = Vector2(8, 13)
	_root.add_child(_hp_text)

	_echo_text = _make_label("ECOS 0", 8, COLOR_CYAN)
	_echo_text.position = Vector2(8, 25)
	_root.add_child(_echo_text)

	_item_text = _make_label("OBJETOS 0/8", 8, COLOR_GOLD)
	_item_text.position = Vector2(8, 37)
	_root.add_child(_item_text)

	_level_label = _make_label("", 9, COLOR_TEXT)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level_label.anchor_left = 1.0
	_level_label.anchor_right = 1.0
	_level_label.offset_left = -138.0
	_level_label.offset_right = -8.0
	_level_label.offset_top = 24.0
	_level_label.offset_bottom = 38.0
	_root.add_child(_level_label)

	_rhythm_bar = RhythmBarScript.new()
	_rhythm_bar.name = "RhythmBar"
	_rhythm_bar.anchor_left = 0.5
	_rhythm_bar.anchor_right = 0.5
	_rhythm_bar.anchor_top = 0.0
	_rhythm_bar.anchor_bottom = 0.0
	_rhythm_bar.offset_left = -110.0
	_rhythm_bar.offset_right = 110.0
	_rhythm_bar.offset_top = 4.0
	_rhythm_bar.offset_bottom = 18.0
	_root.add_child(_rhythm_bar)

	# Barra del jefe: oculta hasta que se cruza el BossTrigger.
	_boss_panel = Control.new()
	_boss_panel.name = "BossPanel"
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -102.0
	_boss_panel.offset_right = 102.0
	_boss_panel.offset_top = 22.0
	_boss_panel.offset_bottom = 49.0
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	_root.add_child(_boss_panel)

	var boss_back := ColorRect.new()
	boss_back.color = Color("#0b0a12", 0.75)
	boss_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boss_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(boss_back)

	_boss_name = _make_label("JEFE", 9, COLOR_GOLD)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.offset_left = 6.0
	_boss_name.offset_right = 198.0
	_boss_name.offset_top = 2.0
	_boss_name.offset_bottom = 16.0
	_boss_panel.add_child(_boss_name)

	_boss_bar = _make_bar(Vector2(8, 19), Vector2(188, 6), COLOR_BOSS)
	_boss_panel.add_child(_boss_bar)


func _build_pause() -> void:
	_pause_panel = _make_overlay("PAUSA", 18, COLOR_CYAN)
	var box: VBoxContainer = _overlay_box(_pause_panel)
	_resume_button = _add_button(box, "REANUDAR", _close_pause)
	_add_button(box, "REINICIAR NIVEL", _request_restart)
	_add_button(box, "SALIR AL MENÚ", _request_menu)


func _build_game_over() -> void:
	_game_over_panel = _make_overlay("GAME OVER", 22, COLOR_HP)
	var box: VBoxContainer = _overlay_box(_game_over_panel)
	_retry_button = _add_button(box, "REINTENTAR DESDE CHECKPOINT", _request_retry)
	_add_button(box, "REINICIAR NIVEL", _request_restart)
	_add_button(box, "MENÚ PRINCIPAL", _request_menu)


func _build_victory() -> void:
	_victory_panel = _make_overlay("STAGE CLEAR", 22, COLOR_GOLD)
	var box: VBoxContainer = _overlay_box(_victory_panel)
	_add_button(box, "REINICIAR STAGE 1", _request_restart)
	_add_button(box, "MENÚ PRINCIPAL", _request_menu)


func _make_overlay(title: String, title_size: int, color: Color) -> Control:
	var overlay := Control.new()
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.name = "Buttons"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 7)
	center.add_child(box)

	var label := _make_label(title, title_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(260, 30)
	box.add_child(label)
	overlay.set_meta("title_label", label)
	return overlay


func _overlay_box(overlay: Control) -> VBoxContainer:
	return overlay.find_child("Buttons", true, false) as VBoxContainer


func _add_button(parent: VBoxContainer, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 22)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 9)
	button.add_theme_constant_override("outline_size", 0)
	_style_button(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _style_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#181426")
	normal.border_color = Color("#4a3f66")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)
	normal.content_margin_left = 8
	normal.content_margin_right = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#241d38")
	hover.border_color = COLOR_CYAN

	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color("#2a2140")
	focus.border_color = COLOR_GOLD
	focus.set_border_width_all(2)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#0f0b1a")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_CYAN)
	button.add_theme_color_override("font_focus_color", COLOR_GOLD)


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_bar(at: Vector2, dimensions: Vector2, fill_color: Color):
	var bar := SlimProgressBarScript.new()
	bar.position = at
	bar.size = dimensions
	bar.custom_minimum_size = dimensions
	bar.max_value = 100.0
	bar.value = 100.0
	bar.fill_color = fill_color
	return bar


# --- Estado ------------------------------------------------------------------


func _refresh_stats() -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = GameState.max_hp
	_hp_bar.value = GameState.hp
	_hp_text.text = "HP %d/%d" % [GameState.hp, GameState.max_hp]
	_echo_text.text = "ECOS %d" % GameState.echoes
	var unlocked := 0
	for ability in GameState.abilities:
		if GameState.abilities[ability]:
			unlocked += 1
	_item_text.text = "OBJETOS %d/%d" % [unlocked, GameState.abilities.size()]


func _on_boss_engaged(boss_name: String, maximum: float) -> void:
	_boss_name.text = boss_name
	_boss_bar.max_value = maxf(maximum, 1.0)
	_boss_bar.value = maxf(maximum, 1.0)
	_boss_panel.visible = true
	_boss_panel.modulate.a = 0.0
	if _boss_tween != null and _boss_tween.is_valid():
		_boss_tween.kill()
	_boss_tween = create_tween()
	_boss_tween.tween_property(_boss_panel, "modulate:a", 1.0, 0.45)


func _on_boss_health(current: float, maximum: float) -> void:
	_boss_bar.max_value = maxf(maximum, 1.0)
	_boss_bar.value = clampf(current, 0.0, maximum)


func _on_boss_defeated() -> void:
	if _boss_tween != null and _boss_tween.is_valid():
		_boss_tween.kill()
	_boss_tween = create_tween()
	_boss_tween.tween_property(_boss_panel, "modulate:a", 0.0, 0.5)
	_boss_tween.tween_callback(func() -> void: _boss_panel.visible = false)


func show_game_over() -> void:
	if _state == UiState.GAME_OVER or _state == UiState.VICTORY:
		return
	_hide_overlays()
	_state = UiState.GAME_OVER
	_game_over_panel.visible = true
	get_tree().paused = true
	_retry_button.grab_focus()


func show_victory() -> void:
	if _state == UiState.VICTORY:
		return
	_hide_overlays()
	_state = UiState.VICTORY
	_victory_panel.visible = true
	_boss_panel.visible = false
	get_tree().paused = true
	var first := _victory_panel.find_child("Buttons", true, false).get_child(1) as Button
	if first != null:
		first.grab_focus()


func toggle_pause() -> void:
	if _state == UiState.PLAYING:
		_open_pause()
	elif _state == UiState.PAUSED:
		_close_pause()


func dismiss_overlays() -> void:
	_hide_overlays()
	_state = UiState.PLAYING
	get_tree().paused = false
	get_viewport().gui_release_focus()


func _open_pause() -> void:
	_state = UiState.PAUSED
	_pause_panel.visible = true
	get_tree().paused = true
	_resume_button.grab_focus()


func _close_pause() -> void:
	_state = UiState.PLAYING
	_pause_panel.visible = false
	get_tree().paused = false
	get_viewport().gui_release_focus()


func _hide_overlays() -> void:
	if _pause_panel != null:
		_pause_panel.visible = false
	if _game_over_panel != null:
		_game_over_panel.visible = false
	if _victory_panel != null:
		_victory_panel.visible = false


func _request_retry() -> void:
	retry_requested.emit()


func _request_restart() -> void:
	restart_requested.emit()


func _request_menu() -> void:
	menu_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _is_pause_event(event):
		toggle_pause()
		get_viewport().set_input_as_handled()


func _is_pause_event(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_START
	return false
