class_name StardustBadge
extends HBoxContainer

var _label: Label


func _ready() -> void:
	add_theme_constant_override("separation", int(UiScale.px(4)))
	var icon := IconLabel.new()
	icon.setup(Icons.SPARKLES, AppTextStyles.SIZE_CAPTION, AppColors.GRADIENT_END)
	add_child(icon)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	add_child(_label)


func setup(total: int) -> void:
	if _label == null:
		_ready()
	_label.text = str(total)
