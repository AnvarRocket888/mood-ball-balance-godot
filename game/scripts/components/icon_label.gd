class_name IconLabel
extends Label

const ICON_FONT := preload("res://game/assets/fonts/CupertinoIcons.ttf")


func _ready() -> void:
	add_theme_font_override("font", ICON_FONT)


func setup(code: int, size: int = AppTextStyles.SIZE_BODY, color: Color = AppColors.TEXT_PRIMARY) -> void:
	text = Icons.text(code)
	add_theme_font_override("font", ICON_FONT)
	add_theme_font_size_override("font_size", size)
	add_theme_color_override("font_color", color)
