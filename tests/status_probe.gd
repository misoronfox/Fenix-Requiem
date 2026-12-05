extends Node2D
## Objetivo de prueba para estados alterados (F1-08).

var damage_taken := 0.0
var speed_scale := 1.0
var pull := Vector2.ZERO
var disoriented := false


func take_damage(amount: int) -> void:
	damage_taken += amount


func set_status_speed_scale(value: float) -> void:
	speed_scale = value


func set_status_pull(velocity: Vector2) -> void:
	pull = velocity


func set_status_disoriented(value: bool) -> void:
	disoriented = value
