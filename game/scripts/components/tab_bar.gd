class_name AppTabBar
extends HBoxContainer

signal tab_selected(index: int)

var _buttons: Array[Button] = []
var _icons: Array[IconLabel] = []
var _labels: Array[Label] = []
var _current := 0


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	custom_minimum_size = Vector2(0, UiScale.px(62))


func setup(items: Array, icon_codes: Array = []) -> void:
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	_icons.clear()
	_labels.clear()
	for i in items.size():
		var button := Button.new()
		button.flat = true
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 2)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(column)
		var icon: IconLabel = null
		if i < icon_codes.size():
			icon = IconLabel.new()
			icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.add_child(icon)
			icon.setup(int(icon_codes[i]), AppTextStyles.SIZE_HEADLINE, AppColors.TEXT_TERTIARY)
		var label := Label.new()
		label.text = str(items[i])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TAB)
		label.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		column.add_child(label)
		var index := i
		button.pressed.connect(func(): _select(index))
		add_child(button)
		_buttons.append(button)
		_icons.append(icon)
		_labels.append(label)
	_select(0)


func item_count() -> int:
	return _buttons.size()


func select(index: int) -> void:
	_select(index)


func _select(index: int) -> void:
	if index < 0 or index >= _buttons.size():
		return
	_current = index
	for i in _buttons.size():
		_buttons[i].button_pressed = i == index
		var color := AppColors.PRIMARY if i == index else AppColors.TEXT_TERTIARY
		_labels[i].add_theme_color_override("font_color", color)
		if _icons[i] != null:
			_icons[i].add_theme_color_override("font_color", color)
	tab_selected.emit(index)
