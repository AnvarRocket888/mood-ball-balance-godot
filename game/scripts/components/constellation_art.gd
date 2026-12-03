class_name ConstellationArt
extends Control

var seed_value := 0
var unlocked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(value: int, is_unlocked: bool) -> void:
	seed_value = value
	unlocked = is_unlocked
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := 7
	var points: Array[Vector2] = []
	for i in count:
		points.append(Vector2(
			size.x * (0.12 + rng.randf() * 0.76),
			size.y * (0.12 + rng.randf() * 0.76),
		))
	var color := AppColors.GRADIENT_END if unlocked else AppColors.TEXT_DISABLED
	for i in points.size() - 1:
		draw_line(points[i], points[i + 1], Color(color, 0.5), 2.0)
	for point in points:
		draw_circle(point, UiScale.px(4), color)
		draw_circle(point, UiScale.px(8), Color(color, 0.18))
