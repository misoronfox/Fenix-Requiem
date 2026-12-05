class_name EnemyVisualProfile
extends Resource
## Apariencia provisional de un enemigo.
##
## `silhouette` elige una silueta procedural en el prototipo. El arte final se
## conecta después con Sprite2D/AnimatedSprite2D sin tocar la lógica de combate.

@export var silhouette: StringName = &"humanoid"
@export var primary_color: Color = Color("#22222c")
@export var accent_color: Color = Color("#d7263d")
@export var outline_color: Color = Color("#0b0a12")
@export var glow_color: Color = Color("#d7263d")
@export var scale: Vector2 = Vector2.ONE
@export var draw_script: Script
