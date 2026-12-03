class_name AppTheme

## Общая тема: системный SF-шрифт, размеры, кнопки, поля.


static func build() -> Theme:
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray([".SF UI Text", "SF Pro Text", "Helvetica Neue"])
	theme.default_font = font
	theme.default_font_size = AppTextStyles.SIZE_BODY

	var primary := _button_box(AppColors.GRADIENT_MID, AppColors.GRADIENT_END, AppColors.TEXT_PRIMARY)
	var hover := _button_box(AppColors.PRIMARY, AppColors.GRADIENT_END, AppColors.TEXT_PRIMARY)
	var pressed := _button_box(AppColors.GRADIENT_START, AppColors.PRIMARY, AppColors.TEXT_PRIMARY)
	var disabled := _button_box(AppColors.SURFACE, AppColors.SURFACE_ELEVATED, AppColors.TEXT_DISABLED)
	theme.set_stylebox("normal", "Button", primary)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_color("font_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_hover_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "Button", AppColors.TEXT_DISABLED)
	theme.set_font_size("font_size", "Button", AppTextStyles.SIZE_BUTTON)

	var panel := StyleBoxFlat.new()
	panel.bg_color = AppColors.SURFACE
	panel.border_color = AppColors.BORDER
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(int(UiScale.px(14)))
	theme.set_stylebox("panel", "PanelContainer", panel)

	return theme


static func _button_box(top: Color, bottom: Color, text_color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bottom.lerp(top, 0.35)
	box.border_color = AppColors.GRADIENT_END
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(UiScale.px(15)))
	box.content_margin_left = UiScale.px(18)
	box.content_margin_right = UiScale.px(18)
	box.content_margin_top = UiScale.px(12)
	box.content_margin_bottom = UiScale.px(12)
	return box
