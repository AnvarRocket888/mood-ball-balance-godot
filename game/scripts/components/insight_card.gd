class_name InsightCard
extends PanelContainer

var _label: Label
var _dot: ColorRect


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(10)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(10)))
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiScale.px(10)))
	margin.add_child(row)
	_dot = ColorRect.new()
	_dot.custom_minimum_size = Vector2(UiScale.px(10), UiScale.px(10))
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_dot)
	_label = Label.new()
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	_label.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	row.add_child(_label)


func setup(text_value: String, emotion: String = "") -> void:
	if _label == null:
		_ready()
	_dot.color = Emotion.color(emotion) if emotion != "" else AppColors.PRIMARY
	_label.text = text_value
