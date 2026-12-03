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
		modulate = Color(1, 1, 1, 0.8)
	elif kind == "danger":
		add_theme_color_override("font_color", AppColors.ERROR)
