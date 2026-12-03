class_name AppDialog
extends Control

var _layer: ColorRect
var _title: Label
var _message: Label
var _confirm_button: AppButton
var _cancel_button: AppButton
var _on_confirm: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_layer = ColorRect.new()
	_layer.color = Color(0, 0, 0, 0.6)
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_layer)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(UiScale.px(320), 0)
	panel.position = Vector2(0, -UiScale.px(40))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(20)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(20)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(20)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(20)))
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(14)))
	margin.add_child(column)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)

	_message = Label.new()
	_message.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	_message.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_message)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiScale.px(12)))
	column.add_child(row)

	_cancel_button = AppButton.new()
	_cancel_button.setup(AppStrings.CANCEL, "secondary")
	_cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_button.pressed.connect(func(): visible = false)
	row.add_child(_cancel_button)

	_confirm_button = AppButton.new()
	_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_button.pressed.connect(_confirm)
	row.add_child(_confirm_button)


func confirm(title: String, message: String, confirm_text: String, on_confirm: Callable, destructive := false) -> void:
	if _title == null:
		_ready()
	_title.text = title
	_message.text = message
	_confirm_button.setup(confirm_text, "danger" if destructive else "primary")
	_on_confirm = on_confirm
	visible = true


func _confirm() -> void:
	visible = false
	if _on_confirm.is_valid():
		_on_confirm.call()
