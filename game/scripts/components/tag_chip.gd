class_name TagChip
extends Button

var tag := ""


func _ready() -> void:
	toggle_mode = true
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, UiScale.px(34))
	add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	toggled.connect(_sync)


func setup(tag_name: String, selected: bool) -> void:
	tag = tag_name
	text = MoodTags.label(tag_name)
	button_pressed = selected
	_sync(selected)


func _sync(on: bool) -> void:
	add_theme_color_override("font_color", AppColors.TEXT_PRIMARY if on else AppColors.TEXT_SECONDARY)
	modulate = Color(1, 1, 1, 1) if on else Color(0.8, 0.8, 0.8, 0.8)
