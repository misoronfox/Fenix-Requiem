extends AnimatedSprite2D
## Componente visual reutilizable para personajes con sprites.
##
## Responsabilidades:
## - Aplicar el offset correcto de cada animación para alinear los pies con el
##   origen del nodo (los cuadros pueden medir distinto).
## - Espejar el arte según la dirección (`flip_h`) sin romper el pivote.
## - Reproducir estados en bucle (`play_state`) y acciones de una sola vez
##   (`play_action`). Mientras una acción está bloqueada, `play_state` no la
##   interrumpe: idle/run no pisan ataque, daño ni muerte.
## - Emitir `one_shot_finished` al terminar una acción.

signal one_shot_finished(anim: StringName)

const CharacterFramesScript := preload("res://scripts/visuals/character_frames.gd")

## `true` si el arte base mira a la derecha (Fénix). Los enemigos del Acto I
## miran a la izquierda y usan `false`.
@export var art_faces_right := true
## Color con el que se tiñe el sprite durante el destello de impacto.
@export var flash_modulate := Color(2.6, 2.6, 2.6, 1.0)

var _offsets: Dictionary = {}
var _locked := false
var _facing := 1.0


func _ready() -> void:
	centered = true
	if not animation_finished.is_connected(_on_animation_finished):
		animation_finished.connect(_on_animation_finished)
	_read_frames_metadata()
	set_facing(_facing)


## Asigna el set de animaciones. Se puede llamar después de `add_child`.
func setup(frames: SpriteFrames, faces_right := true) -> void:
	sprite_frames = frames
	art_faces_right = faces_right
	_read_frames_metadata()
	set_facing(_facing)
	if animation != &"":
		_apply_offset(animation)


func has_anim(anim: StringName) -> bool:
	return sprite_frames != null and sprite_frames.has_animation(anim)


## Duración en segundos de la animación a su FPS nativo.
func animation_length(anim: StringName) -> float:
	if not has_anim(anim):
		return 0.0
	var count := sprite_frames.get_frame_count(anim)
	var fps := maxf(sprite_frames.get_animation_speed(anim), 0.01)
	return count / fps


## Altura visible del cuadro actual (útil para colocar barras de vida).
func visual_height() -> float:
	if sprite_frames == null or animation == &"":
		return 0.0
	var texture := sprite_frames.get_frame_texture(animation, 0)
	if texture == null:
		return 0.0
	return absf(scale.y) * texture.get_height()


## Reproduce un estado en bucle. Devuelve `false` si la acción bloqueada manda
## o si la animación no existe. Si ya está en esa animación la mantiene.
func play_state(anim: StringName, restart := false) -> bool:
	if not has_anim(anim):
		return false
	if _locked:
		return false
	speed_scale = 1.0
	if animation == anim and not restart:
		return true
	_begin(anim, restart)
	return true


## Reproduce una acción de una sola vez y bloquea estados hasta que termina.
## `speed` <= 0 usa velocidad 1.0. Devuelve la duración resultante en segundos.
func play_action(anim: StringName, speed := -1.0) -> float:
	if not has_anim(anim):
		return 0.0
	var resolved := speed if speed > 0.0 else 1.0
	_begin(anim, true)
	speed_scale = resolved
	_locked = not sprite_frames.get_animation_loop(anim)
	return animation_length(anim) / maxf(resolved, 0.01)


## Libera el bloqueo de acción (por ejemplo al revivir a la jugadora).
func release() -> void:
	_locked = false


func is_locked() -> bool:
	return _locked


## Orienta el sprite. `facing` es -1 (izquierda) o 1 (derecha).
func set_facing(facing: float) -> void:
	if not is_zero_approx(facing):
		_facing = signf(facing)
	flip_h = (_facing < 0.0) if art_faces_right else (_facing > 0.0)
	_apply_offset(animation)


## Destello de impacto sin shaders.
func set_flash(active: bool) -> void:
	modulate = flash_modulate if active else Color.WHITE


func _read_frames_metadata() -> void:
	if sprite_frames == null:
		return
	if sprite_frames.get_script() == CharacterFramesScript:
		var meta = sprite_frames
		_offsets = meta.offsets
		art_faces_right = meta.art_faces_right


func _begin(anim: StringName, restart: bool) -> void:
	var same := animation == anim
	animation = anim
	if restart and same:
		set_frame_and_progress(0, 0.0)
	play(anim)
	if restart:
		set_frame_and_progress(0, 0.0)
	_apply_offset(anim)


func _apply_offset(anim: StringName) -> void:
	var base: Vector2 = _offsets.get(String(anim), Vector2.ZERO)
	var mirror := -1.0 if flip_h else 1.0
	offset = Vector2(base.x * mirror, base.y)


func _on_animation_finished() -> void:
	if not _locked:
		return
	_locked = false
	one_shot_finished.emit(animation)
