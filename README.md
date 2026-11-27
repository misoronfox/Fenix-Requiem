# Réquiem de Acero — prototipo (Godot 4.3)

1. Abrir Godot 4.3 o superior → Importar → seleccionar `project.godot`.
2. Presionar F5.

Controles: A/D moverse · Espacio saltar · J ataque ligero · K ataque pesado · L (mantener) Tempo Lento · 1/2/3 comprar en el altar.

Golpea justo en el pulso de la música para obtener ¡PERFECTO!

## Cambiar la música por la del grupo
En `scripts/conductor.gd`, dentro de `_ready()`, reemplazar la pista provisoria:

    set_track(load("res://audio/tema_nivel1.ogg"), 140.0)   # BPM real de la canción

La canción debe empezar exactamente en el primer pulso (sin silencio al inicio).
