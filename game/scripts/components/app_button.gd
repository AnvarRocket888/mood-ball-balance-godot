class_name AppButton
extends Button

var variant := "primary"


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(50))
	add_theme_font_size_override("font_size", AppTextStyles.SIZE_BUTTON)
	focus_mode = Control.FOCUS_NONE


func setup(label: String, kind: String = "primary") -> void:
	text = label
	variant = kind
	if kind == "secondary":
		add_theme_stylebox_override("normal", AppTheme.secondary_button())
		add_theme_stylebox_override("hover", AppTheme.secondary_button())
		add_theme_stylebox_override("pressed", AppTheme.secondary_button())
		add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	elif kind == "danger":
		add_theme_color_override("font_color", AppColors.ERROR)
