class_name AppTabBar
extends HBoxContainer

signal tab_selected(index: int)

var _buttons: Array[Button] = []
var _current := 0


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	custom_minimum_size = Vector2(0, UiScale.px(52))


func setup(items: Array) -> void:
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	for i in items.size():
		var button := Button.new()
		button.text = str(items[i])
		button.toggle_mode = true
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TAB)
		var index := i
		button.pressed.connect(func(): _select(index))
		add_child(button)
		_buttons.append(button)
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
		_buttons[i].add_theme_color_override(
			"font_color",
			AppColors.PRIMARY if i == index else AppColors.TEXT_TERTIARY,
		)
	tab_selected.emit(index)
