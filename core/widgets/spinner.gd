extends Control

## Простой нативный спиннер: рисует вращающуюся дугу. Без ассетов.

var color := Color.WHITE
var thickness := 8.0
var speed := 3.0

var _angle := 0.0
var _sweep := 240.0

func _process(delta: float) -> void:
	_angle = fmod(_angle + delta * speed, TAU)
	queue_redraw()

func _draw() -> void:
	var radius: float = minf(size.x, size.y) * 0.5 - thickness
	var center := size * 0.5
	draw_arc(center, radius, _angle, _angle + deg_to_rad(_sweep), 48, color, thickness, true)
