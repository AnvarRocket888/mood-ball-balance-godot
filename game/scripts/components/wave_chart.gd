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


func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if points.size() < 2:
		return points
	for i in points.size() - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, points.size() - 1)]
		for step in 12:
			var t := float(step) / 12.0
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(points[points.size() - 1])
	return out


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
		var smooth := _smooth(poly)
		var colors := PackedColorArray()
		for i in smooth.size():
			var source: Dictionary = points[mini(int(float(i) / smooth.size() * points.size()), points.size() - 1)]
			colors.append(source.color)
		draw_polyline_colors(smooth, colors, 4.0, true)
		var fill := smooth.duplicate()
		fill.append(Vector2(smooth[smooth.size() - 1].x, height - pad))
		fill.append(Vector2(smooth[0].x, height - pad))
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
