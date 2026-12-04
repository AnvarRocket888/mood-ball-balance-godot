class_name NavTile
extends Button

var _box: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(82))
	focus_mode = Control.FOCUS_NONE
	text = ""
	add_theme_stylebox_override("normal", AppTheme.card_style())
	add_theme_stylebox_override("hover", AppTheme.card_style(AppColors.PRIMARY))
	add_theme_stylebox_override("pressed", AppTheme.card_style(AppColors.PRIMARY))
	_box = VBoxContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


func setup(icon_code: int, label: String, caption: String = "") -> void:
	if _box == null:
		_ready()
	for child in _box.get_children():
		child.queue_free()
	var icon := IconLabel.new()
	icon.setup(icon_code, AppTextStyles.SIZE_HEADLINE, AppColors.GRADIENT_END)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(icon)
	var title_label := Label.new()
	title_label.text = label
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	title_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_box.add_child(title_label)
	if caption != "":
		var caption_label := Label.new()
		caption_label.text = caption
		caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		caption_label.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		_box.add_child(caption_label)
