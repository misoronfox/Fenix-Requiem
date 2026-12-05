class_name TelegraphDefinition
extends Resource
## Forma y estilo de la telegrafía previa a un ataque.
##
## Convención de tamaños:
## - ARC / CIRCLE / CONE: `size.x` es el radio.
## - RECT / LINE: `size` es ancho × alto (LINE usa `size.x` como largo).
## - `offset` se expresa en espacio local del atacante.
##
## El ataque muestra esta forma durante todo el `windup` y la oculta al entrar
## en la ventana activa.

enum Shape { ARC, RECT, CIRCLE, CONE, LINE }

@export var shape: Shape = Shape.ARC
@export var color: Color = Color.WHITE
@export var size: Vector2 = Vector2(40, 20)
@export var offset: Vector2 = Vector2.ZERO
@export_range(1.0, 360.0) var arc_degrees: float = 90.0
@export var pulses_with_beat: bool = true
@export_range(0.0, 1.0) var fill_alpha: float = 0.25
@export_range(0.0, 1.0) var outline_alpha: float = 0.8
@export var follow_attacker: bool = true
