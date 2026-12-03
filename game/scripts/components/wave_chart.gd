class_name WaveChart
extends Control

var points: Array = []
var labels: Array = ["12AM", "6AM", "12PM", "6PM", "12AM"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_points(value: Array, label_values: Array = []) -> void:
	points = value
	if not label_values.is_empty():
		labels = label_values
	queue_redraw()


func _draw() -> void:
	var width := size.x
	var height := size.y
	var pad := UiScale.px(12)
	var mid_y := height / 2.0

	for i in range(1, 4):
		var y := pad + (height - pad * 2.0) * i / 4.0
		var x := 0.0
		while x < width:
			draw_line(Vector2(x, y), Vector2(minf(x + UiScale.px(6), width), y), Color(AppColors.BORDER, 0.5), 1.0)
			x += UiScale.px(12)
	draw_line(Vector2(0, mid_y), Vector2(width, mid_y), Color(AppColors.BORDER, 0.8), 1.0)

	if points.is_empty():
		return

	var poly := PackedVector2Array()
	for point in points:
		poly.append(Vector2(point.x * width, (1.0 - (point.y + 1.0) / 2.0) * (height - pad * 2.0) + pad))
	if poly.size() > 1:
		draw_polyline(poly, AppColors.GRADIENT_END, 3.0, true)
		var fill := poly.duplicate()
		fill.append(Vector2(poly[poly.size() - 1].x, height - pad))
		fill.append(Vector2(poly[0].x, height - pad))
		draw_colored_polygon(fill, Color(AppColors.GRADIENT_MID, 0.22))
	for i in points.size():
		draw_circle(poly[i], UiScale.px(4), points[i].color)

	for i in labels.size():
		var x := width * i / float(labels.size() - 1) if labels.size() > 1 else 0.0
		draw_string(
			ThemeDB.fallback_font,
			Vector2(clampf(x - UiScale.px(12), 0.0, width - UiScale.px(40)), height - UiScale.px(2)),
			str(labels[i]),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			AppTextStyles.SIZE_TAB,
			AppColors.TEXT_TERTIARY,
		)
