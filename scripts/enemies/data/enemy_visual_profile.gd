class_name EnemyVisualProfile
extends Resource
## Apariencia provisional de un enemigo.
##
## `silhouette` elige una silueta procedural cuando no hay sprites. Si
## `sprite_frames` está asignado, `EnemyBase` usa `AnimatedSprite2D` y deja de
## dibujar la silueta placeholder sin tocar la lógica de combate.

@export var silhouette: StringName = &"humanoid"
@export var primary_color: Color = Color("#22222c")
@export var accent_color: Color = Color("#d7263d")
@export var outline_color: Color = Color("#0b0a12")
@export var glow_color: Color = Color("#d7263d")
@export var scale: Vector2 = Vector2.ONE
@export var draw_script: Script

@export_group("Sprites")
## Set de animaciones generado por `tools/build_content.gd`.
@export var sprite_frames: SpriteFrames
## `true` si el arte base mira a la derecha. Los enemigos del Acto I miran a la
## izquierda, por eso el valor por defecto es `false`.
@export var art_faces_right := false
## Ajuste fino de posición del sprite respecto al pie del collider.
@export var sprite_offset := Vector2.ZERO
