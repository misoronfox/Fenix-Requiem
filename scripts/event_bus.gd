extends Node
## Bus de eventos ligero para desacoplar gameplay y GUI.
##
## Regla: el nivel/jefe emiten aquí; el HUD solo escucha. Las acciones de la
## GUI (reintentar, reiniciar, salir) viajan como señales del propio HUD hacia
## el nivel, de modo que ninguno de los dos conoce la implementación del otro.

signal boss_engaged(boss_name: String, maximum: float)
signal boss_health_changed(current: float, maximum: float)
signal boss_defeated
signal game_over
signal victory
