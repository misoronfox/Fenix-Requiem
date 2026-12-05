class_name HitboxDefinition
extends Resource
## Zona de daño de un ataque.
##
## `active_from_beats` y `active_to_beats` son relativos al inicio de la ventana
## activa del ataque. Si `active_to_beats <= active_from_beats`, el hitbox usa
## toda la ventana activa.
##
## `max_targets = 0` significa sin límite. `hit_once_per_target` evita que un
## ataque de varios beats golpee al mismo objetivo en cada frame.

enum ShapeKind { RECT, CIRCLE, CAPSULE }

@export var shape_kind: ShapeKind = ShapeKind.RECT
@export var size: Vector2 = Vector2(24, 16)
@export var radius: float = 16.0
@export var offset: Vector2 = Vector2.ZERO
@export var active_from_beats: float = 0.0
@export var active_to_beats: float = 0.25
@export var max_targets: int = 1
@export var hit_once_per_target: bool = true
