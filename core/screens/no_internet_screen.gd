extends Control

## Экран «Нет интернета» (ТЗ 1.3): полноэкранный фон-обложка, по центру —
## панель с текстом. Кнопки повтора нет: после появления сети приложение
## нужно перезапустить. Раскладка собирается контейнерами (размеры текста
## считает движок).

@onready var _background: TextureRect = %Background
@onready var _fallback: ColorRect = %BackgroundFallback
@onready var _panel: PanelContainer = %Panel
@onready var _message: Label = %Message

var _root: Control = null
var _panel_margin: MarginContainer = null
var _last_size := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fallback.color = Color.BLACK
	ScreenUI.apply_background(_background, _fallback, CoreSettings.IMAGE_BACKGROUND_NO_INTERNET)

	_panel.add_theme_stylebox_override("panel", ScreenUI.panel_style())
	_message.text = CoreSettings.TEXT_NO_INTERNET_MESSAGE
	if CoreSettings.NO_INTERNET_PANEL_BAKED_TEXT and not CoreSettings.NO_INTERNET_PANEL_TEXTURE.is_empty() and ResourceLoader.exists(CoreSettings.NO_INTERNET_PANEL_TEXTURE):
		_message.hide()
	_message.add_theme_color_override("font_color", CoreSettings.NO_INTERNET_PANEL_TEXT)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Панель: внутренние отступы + текст, создаются один раз.
	_panel_margin = MarginContainer.new()
	_panel_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.reparent(_panel_margin)
	_panel.add_child(_panel_margin)

	resized.connect(_relayout)
	_relayout()

func show_screen() -> void:
	show()

# ── Раскладка ─────────────────────────────────────────────────────────────────

func _relayout() -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0 or view == _last_size:
		return
	_last_size = view
	_build(view.x > view.y, view)

func _build(landscape: bool, view: Vector2) -> void:
	var s := minf(view.x, view.y)

	var panel_w := view.x * (0.40 if landscape else 0.60)
	panel_w = minf(panel_w, view.y * (0.72 if landscape else 0.48))
	panel_w = maxf(panel_w, 260.0)
	var baked_panel := CoreSettings.NO_INTERNET_PANEL_BAKED_TEXT and not CoreSettings.NO_INTERNET_PANEL_TEXTURE.is_empty() and ResourceLoader.exists(CoreSettings.NO_INTERNET_PANEL_TEXTURE)
	var panel_h := panel_w if baked_panel else panel_w * (809.0 / 900.0)

	var message_size := int(maxf(panel_w * 0.055, 16.0))
	ScreenUI.apply_bold(_message, message_size)

	_panel.custom_minimum_size = Vector2(panel_w, panel_h)
	_panel_margin.add_theme_constant_override("margin_left", int(panel_w * 0.16))
	_panel_margin.add_theme_constant_override("margin_right", int(panel_w * 0.16))
	_panel_margin.add_theme_constant_override("margin_top", int(panel_h * 0.10))
	_panel_margin.add_theme_constant_override("margin_bottom", int(panel_h * 0.10))

	# Новое дерево: портрет — панель по центру, ландшафт — справа.
	var new_root: Control
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = panel_w

	if landscape:
		var margin_root := MarginContainer.new()
		margin_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin_root.add_theme_constant_override("margin_left", int(view.x * 0.04))
		margin_root.add_theme_constant_override("margin_right", int(view.x * 0.04))
		add_child(margin_root)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		margin_root.add_child(row)
		var left_space := Control.new()
		left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left_space)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(stack)
		new_root = margin_root
	else:
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(center)
		center.add_child(stack)
		new_root = center

	_panel.reparent(stack)

	# Старое дерево — после переноса виджетов в новое.
	if _root != null:
		_root.free()
	_root = new_root
