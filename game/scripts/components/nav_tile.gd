class_name NavTile
extends Button

var _box: HBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(54))
	flat = true
	focus_mode = Control.FOCUS_NONE
	text = ""
	_box = HBoxContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.add_theme_constant_override("separation", int(UiScale.px(10)))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


func setup(icon_code: int, label: String, caption: String = "") -> void:
	if _box == null:
		_ready()
	for child in _box.get_children():
		child.queue_free()
	var icon := IconLabel.new()
	icon.setup(icon_code, AppTextStyles.SIZE_HEADLINE, AppColors.GRADIENT_END)
	_box.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_label := Label.new()
	title_label.text = label
	title_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	title_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title_label)
	if caption != "":
		var caption_label := Label.new()
		caption_label.text = caption
		caption_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		caption_label.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		column.add_child(caption_label)
	_box.add_child(column)
