class_name HeavyEnemy
extends MeleeEnemy
## Variante pesada del cuerpo a cuerpo. No necesita IA propia: la diferencia
## vive en los datos (`move_speed` baja, `max_hp` alto, `stagger_resistance`
## alta, `knockback_resistance` alta y tiempos de ataque largos).
##
## Regla de superarmadura implementada en `EnemyBase`: los golpes ligeros solo
## interrumpen si `stagger_resistance < 0.5`; los pesados siempre interrumpen.
