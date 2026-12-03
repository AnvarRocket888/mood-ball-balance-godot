extends Control

## Загрузочный экран: фон-обложка (IMAGE_BACKGROUND_LOADING), логотип
## (IMAGE_LOGO или иконка проекта), спиннер и текст.
##
## Логотип держится у верхнего края, спиннер и «Loading» — у нижнего: так текст
## не наезжает на персонажа на фоне. Раскладка одинаковая для портретной и
## альбомной ориентации, размеры считаются от меньшей стороны экрана.

@onready var _background: TextureRect = %Background
@onready var _fallback: ColorRect = %BackgroundFallback
@onready var _spinner: Control = %Spinner
@onready var _title: Label = %Title
@onready var _logo: TextureRect = %Logo
@onready var _vbox: VBoxContainer = %VBox

var _last_size := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fallback.color = Color.BLACK
	ScreenUI.apply_background(_background, _fallback, CoreSettings.IMAGE_BACKGROUND_LOADING)

	var logo_path := CoreSettings.IMAGE_LOGO
	if logo_path.is_empty():
		logo_path = "res://icon.svg"
	if ResourceLoader.exists(logo_path):
		_logo.texture = load(logo_path)

	_title.text = CoreSettings.TEXT_LOADING
	_title.add_theme_color_override("font_color", CoreSettings.COLOR_TEXT_PRIMARY)
	_spinner.color = CoreSettings.COLOR_GOLD

	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0 or view == _last_size:
		return
	_last_size = view

	var s := minf(view.x, view.y)
	var portrait := view.y >= view.x

	# Логотип сверху, блок загрузки снизу. Нижний отступ больше — «Loading»
	# уходит ниже персонажа и остаётся читаемым в обеих ориентациях.
	_vbox.offset_left = view.x * 0.06
	_vbox.offset_right = -view.x * 0.06
	_vbox.offset_top = view.y * (0.055 if portrait else 0.035)
	_vbox.offset_bottom = -view.y * (0.095 if portrait else 0.055)
	_vbox.add_theme_constant_override("separation", int(maxf(s * (0.028 if portrait else 0.018), 8.0)))

	_logo.custom_minimum_size = Vector2(s * 0.32, s * 0.32)
	_spinner.custom_minimum_size = Vector2(s * 0.075, s * 0.075)
	_title.add_theme_font_size_override("font_size", int(maxf(s * 0.042, 16.0)))
