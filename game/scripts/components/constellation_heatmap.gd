class_name ConstellationHeatmap
extends Control

var days: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(entries: Array, count: int = 28) -> void:
	days.clear()
	var now := Time.get_datetime_dict_from_system()
	for offset in range(count - 1, -1, -1):
		var day := DateUtils.add_days(now, -offset)
		var sums := 0.0
		var total := 0
		for entry in entries:
			if DateUtils.is_same_day(entry.timestamp, DateUtils.to_iso(day)):
				sums += entry.signed_value()
				total += 1
		days.append({"day": day, "avg": 0.0 if total == 0 else sums / total, "has": total > 0})
	queue_redraw()


func _draw() -> void:
	if days.is_empty():
		return
	var columns := 7
	var rows := ceili(days.size() / float(columns))
	var cell := Vector2(size.x / columns, size.y / rows)
	for i in days.size():
		var col := i % columns
		var row := i / columns
		var center := Vector2(cell.x * (col + 0.5), cell.y * (row + 0.5))
		var radius := minf(cell.x, cell.y) * 0.32
		var color := Color(AppColors.BORDER, 0.5)
		if days[i].has:
			color = AppColors.JOY if days[i].avg >= 0 else AppColors.SADNESS
			color = Color(color, 0.85)
		draw_colored_polygon(StarPath.build(center, radius), color)
