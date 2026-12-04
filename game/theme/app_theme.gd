class_name AppTheme

## Общая тема: системный SF-подобный шрифт, тёмные карточки, розовые кнопки.


static func build() -> Theme:
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Helvetica Neue", "Helvetica", ".SF UI Text", "SF Pro Text"])
	font.font_weight = 500
	theme.default_font = font
	theme.default_font_size = AppTextStyles.SIZE_BODY

	var primary := _button_box(AppColors.PRIMARY, AppColors.PRIMARY.darkened(0.08))
	var hover := _button_box(AppColors.PRIMARY.lightened(0.12), AppColors.PRIMARY)
	var pressed := _button_box(AppColors.PRIMARY.darkened(0.12), AppColors.PRIMARY.darkened(0.2))
	var disabled := _button_box(AppColors.SURFACE, AppColors.SURFACE_ELEVATED)
	theme.set_stylebox("normal", "Button", primary)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_color("font_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_hover_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "Button", AppColors.TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "Button", AppColors.TEXT_DISABLED)
	theme.set_font_size("font_size", "Button", AppTextStyles.SIZE_BUTTON)

	theme.set_stylebox("panel", "PanelContainer", card_style())
	return theme


static func card_style(border: Color = AppColors.BORDER, alpha: float = 0.78) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(AppColors.SURFACE, alpha)
	box.border_color = Color(border, 0.9)
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(UiScale.px(16)))
	box.content_margin_left = UiScale.px(14)
	box.content_margin_right = UiScale.px(14)
	box.content_margin_top = UiScale.px(12)
	box.content_margin_bottom = UiScale.px(12)
	return box


static func pill_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(AppColors.SURFACE_ELEVATED, 0.72)
	box.border_color = AppColors.BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(int(UiScale.px(18)))
	box.content_margin_left = UiScale.px(10)
	box.content_margin_right = UiScale.px(10)
	box.content_margin_top = UiScale.px(4)
	box.content_margin_bottom = UiScale.px(4)
	return box


static func secondary_button() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(AppColors.SURFACE, 0.65)
	box.border_color = AppColors.BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(int(UiScale.px(14)))
	box.content_margin_left = UiScale.px(16)
	box.content_margin_right = UiScale.px(16)
	box.content_margin_top = UiScale.px(10)
	box.content_margin_bottom = UiScale.px(10)
	return box


static func pad_scroll_content(root: Node) -> void:
	for scroll in root.find_children("*", "ScrollContainer", true, false):
		if scroll.get_child_count() == 0:
			continue
		var body := scroll.get_child(0)
		if body.name == "ContentPadding":
			continue
		var pad := MarginContainer.new()
		pad.name = "ContentPadding"
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override("margin_left", int(UiScale.px(12)))
		pad.add_theme_constant_override("margin_right", int(UiScale.px(12)))
		pad.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
		scroll.remove_child(body)
		scroll.add_child(pad)
		pad.add_child(body)


static func add_shade(parent: Control) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.07, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)


static func _button_box(top: Color, bottom: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bottom.lerp(top, 0.4)
	box.border_color = top.lightened(0.18)
	box.set_border_width_all(1)
	box.set_corner_radius_all(int(UiScale.px(15)))
	box.content_margin_left = UiScale.px(18)
	box.content_margin_right = UiScale.px(18)
	box.content_margin_top = UiScale.px(12)
	box.content_margin_bottom = UiScale.px(12)
	return box
