class_name StardustBadge
extends PanelContainer

var _label: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", AppTheme.pill_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiScale.px(4)))
	add_child(row)
	var icon := IconLabel.new()
	icon.setup(Icons.SPARKLES, AppTextStyles.SIZE_CAPTION, AppColors.GRADIENT_END)
	row.add_child(icon)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	row.add_child(_label)


func setup(total: int) -> void:
	if _label == null:
		_ready()
	_label.text = str(total)
