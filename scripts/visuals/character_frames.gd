extends SpriteFrames
## Metadatos de un set de animaciones de personaje.
##
## `SpriteFrames` no permite offsets por animación, así que este recurso guarda
## el desplazamiento necesario para que el pivote de los pies quede en el origen
## del nodo aunque cada animación use un tamaño de cuadro distinto.
##
## - `offsets`: animación -> desplazamiento en píxeles aplicado a
##   `AnimatedSprite2D.offset`.
## - `source_pivots`: animación -> pivote original (píxeles desde la esquina
##   superior izquierda del cuadro). Se conserva para poder recalcular offsets.
## - `art_faces_right`: `true` si el arte base mira a la derecha (Fénix);
##   `false` si mira a la izquierda (enemigos del Acto I).

@export var offsets: Dictionary = {}
@export var source_pivots: Dictionary = {}
@export var art_faces_right := true
