extends Node2D

## Круг для фона фантика. Рисуется кодом, чтобы не тащить ассеты.

var color := Color(1, 1, 1, 0.1)
var radius := 60.0

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
