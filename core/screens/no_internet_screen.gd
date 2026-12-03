extends Control

## Экран «Нет интернета» (ТЗ 1.3): полноэкранный фон-обложка, по центру —
## панель с текстом, ниже — кнопка Retry (проверяет соединение и повторяет запуск).
## Раскладка собирается контейнерами (размеры текста считает движок).

@onready var _background: TextureRect = %Background
@onready var _fallback: ColorRect = %BackgroundFallback
@onready var _panel: PanelContainer = %Panel
@onready var _message: Label = %Message
@onready var _retry: Button = %RetryButton

var _center: CenterContainer = null
var _panel_margin: MarginContainer = null
var _last_size := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fallback.color = Color.BLACK
	ScreenUI.apply_background(_background, _fallback, CoreSettings.IMAGE_BACKGROUND_NO_INTERNET)

	_panel.add_theme_stylebox_override("panel", ScreenUI.panel_style())
	_message.text = CoreSettings.TEXT_NO_INTERNET_MESSAGE
	_message.add_theme_color_override("font_color", CoreSettings.NO_INTERNET_PANEL_TEXT)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_retry.text = CoreSettings.TEXT_NO_INTERNET_RETRY
	ScreenUI.apply_primary_button(_retry)
	_retry.pressed.connect(_on_retry_pressed)

	# Панель: внутренние отступы + текст, создаются один раз.
	_panel_margin = MarginContainer.new()
	_panel_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.reparent(_panel_margin)
	_panel.add_child(_panel_margin)

	resized.connect(_relayout)
	_relayout()

func show_screen() -> void:
	show()
	_retry.grab_focus()

func _on_retry_pressed() -> void:
	HatchCore.signals.internet_retry_requested.emit()

# ── Раскладка ─────────────────────────────────────────────────────────────────

func _relayout() -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0 or view == _last_size:
		return
	_last_size = view
	_build(view.x > view.y, view)

func _build(landscape: bool, view: Vector2) -> void:
	var s := minf(view.x, view.y)

	var panel_w := view.x * (0.42 if landscape else 0.72)
	panel_w = minf(panel_w, view.y * (0.62 if landscape else 0.48))
	panel_w = maxf(panel_w, 260.0)
	var panel_h := panel_w * 0.85
	var gap := s * 0.05

	var message_size := int(maxf(s * (0.052 if landscape else 0.05), 18.0))
	ScreenUI.apply_bold(_message, message_size)

	var button_font := int(maxf(s * 0.046, 16.0))
	ScreenUI.apply_bold_button(_retry, button_font)
	_retry.custom_minimum_size = Vector2(0, maxf(s * 0.105, 44.0))
	_retry.size_flags_horizontal = Control.SIZE_FILL

	_panel.custom_minimum_size = Vector2(panel_w, panel_h)

	# Новое дерево: центр → вертикальный стек (панель + retry).
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", int(gap))
	center.add_child(stack)

	var padding := minf(panel_w * 0.09, panel_h * 0.12)
	_panel_margin.add_theme_constant_override("margin_left", int(padding))
	_panel_margin.add_theme_constant_override("margin_right", int(padding))
	_panel_margin.add_theme_constant_override("margin_top", int(padding))
	_panel_margin.add_theme_constant_override("margin_bottom", int(padding))

	_panel.reparent(stack)
	_retry.reparent(stack)

	# Старое дерево — после переноса виджетов в новое.
	if _center != null:
		_center.free()
	_center = center
