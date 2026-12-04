class_name TagChip
extends Button

var tag := ""


func _ready() -> void:
	toggle_mode = true
	flat = false
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("normal", AppTheme.card_style(AppColors.BORDER, 0.7))
	add_theme_stylebox_override("hover", AppTheme.card_style(AppColors.PRIMARY, 0.8))
	add_theme_stylebox_override("pressed", AppTheme.card_style(AppColors.PRIMARY, 0.8))
	custom_minimum_size = Vector2(0, UiScale.px(34))
	add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	toggled.connect(_sync)


func setup(tag_name: String, selected: bool) -> void:
	tag = tag_name
	text = MoodTags.label(tag_name)
	button_pressed = selected
	_sync(selected)


func _sync(on: bool) -> void:
	add_theme_stylebox_override("normal", AppTheme.card_style(AppColors.PRIMARY if on else AppColors.BORDER, 0.75))
	add_theme_color_override("font_color", AppColors.TEXT_PRIMARY if on else AppColors.TEXT_SECONDARY)
	modulate = Color(1, 1, 1, 1) if on else Color(0.9, 0.9, 0.9, 0.9)
