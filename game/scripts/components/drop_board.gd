class_name DropBoard
extends Control

## Доска drop: звёздные пеги, корзины, шар.

var path: Array[int] = []
var progress := 0.0
var bin_index := 4
var ball_texture: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(steps: Array, final_bin: int) -> void:
	path.clear()
	for step in steps:
		path.append(int(step))
	bin_index = final_bin
	queue_redraw()


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var width := size.x
	var height := size.y
	var bin_height := UiScale.px(70)
	var board_height := height - bin_height
	var row_height := board_height / 8.0
	var peg_color := Color(AppColors.BORDER, 0.8)
	for row in 8:
		if row > int(progress * 8.0) + 1:
			continue
		for col in 5:
			var pos := Vector2(width * (col + 0.5) / 5.0, row_height * (row + 0.5))
			draw_circle(pos, UiScale.px(2), peg_color)

	var bin_width := width / 9.0
	for i in 9:
		var x := bin_width * i
		if i > 0:
			draw_line(Vector2(x, board_height), Vector2(x, height), peg_color, 1.0)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(x + bin_width / 2.0 - UiScale.px(8), board_height + UiScale.px(30)),
			str(DropModel.REWARDS[i]),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			AppTextStyles.SIZE_CAPTION,
			AppColors.TEXT_TERTIARY,
		)

	var steps := mini(int(progress * 8.0), path.size())
	var x := width / 2.0
	for i in steps:
		x += (1.0 if path[i] == 1 else -1.0) * (bin_width / 2.0)
	var y := lerpf(row_height * 0.5, board_height - UiScale.px(24), progress)
	var ball := Vector2(clampf(x, bin_width / 2.0, width - bin_width / 2.0), y)

	draw_circle(ball, UiScale.px(22), Color(AppColors.PRIMARY, 0.25))
	if ball_texture != null:
		var size := UiScale.px(42)
		draw_texture_rect(ball_texture, Rect2(ball - Vector2(size, size) / 2.0, Vector2(size, size)), false)
	if progress > 0.0:
		for i in steps:
			var trail_x := width / 2.0
			for j in i:
				trail_x += (1.0 if path[j] == 1 else -1.0) * (bin_width / 2.0)
			var trail_y := row_height * (i + 0.5)
			draw_circle(Vector2(trail_x, trail_y), UiScale.px(2), Color(AppColors.GRADIENT_END, 0.5))
