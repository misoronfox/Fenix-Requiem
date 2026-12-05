class_name MinibossEnemy
extends BossEnemy
## Minijefe de un solo encuentro (F1-10).
##
## Reutiliza toda la infraestructura de `BossEnemy` pero no cambia de fase.
## La definición de un minijefe no declara `phases`; `BossEnemy` sintetiza una
## fase única con `definition.attacks` y sus valores por defecto.

func _can_transition() -> bool:
	return false
