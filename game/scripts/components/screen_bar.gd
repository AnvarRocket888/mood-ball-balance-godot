class_name ScreenBar
extends HBoxContainer

signal back_pressed

var title := ""
var _title_label: Label
var _trailing_host: Control


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(48))
	if _title_label != null:
		return
	var back := Button.new()
	back.text = "‹"
	back.flat = true
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(UiScale.px(40), 0)
	back.add_theme_font_size_override("font_size", AppTextStyles.SIZE_LARGE_TITLE)
	back.add_theme_color_override("font_color", AppColors.PRIMARY)
	back.pressed.connect(func(): back_pressed.emit())
	add_child(back)
	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_title_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	add_child(_title_label)
	_trailing_host = Control.new()
	_trailing_host.custom_minimum_size = Vector2(UiScale.px(40), 0)
	add_child(_trailing_host)


func setup(title_text: String, trailing: Control = null) -> void:
	title = title_text
	if _title_label == null:
		_ready()
	_title_label.text = title_text
	if trailing != null:
		_trailing_host.add_child(trailing)
