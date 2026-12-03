class_name LandscapeView
extends Control

var palette: Array[Color] = AppColors.LANDSCAPE_CLASSIC
var values: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(palette_values: Array[Color], week_values: Array) -> void:
	palette = palette_values
	values = week_values
	queue_redraw()


func _draw() -> void:
	var width := size.x
	var height := size.y
	var mid := height * 0.55
	draw_line(Vector2(0, mid), Vector2(width, mid), Color(AppColors.BORDER, 0.6), 1.0)
	if values.is_empty():
		return
	var points := PackedVector2Array()
	for i in values.size():
		var value: float = 0.0 if values[i] == null else values[i]
		var x := width * i / float(values.size() - 1)
		var y := mid - value * height * 0.35
		points.append(Vector2(x, y))
	if points.size() < 2:
		return
	var fill := points.duplicate()
	fill.append(Vector2(width, height))
	fill.append(Vector2(0, height))
	var top: Color = palette[0]
	var bottom: Color = palette[2]
	draw_colored_polygon(fill, Color(top, 0.35))
	draw_polyline(points, bottom, 4.0, true)
	for point in points:
		draw_circle(point, UiScale.px(3), palette[1])
