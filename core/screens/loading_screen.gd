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
@onready var _title_image: TextureRect = %TitleImage
@onready var _vbox: VBoxContainer = %VBox
@onready var _spacer: Control = $VBox/Spacer

var _last_size := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fallback.color = Color.BLACK
	ScreenUI.apply_background(_background, _fallback, CoreSettings.IMAGE_BACKGROUND_LOADING)

	var title_path := CoreSettings.IMAGE_LOADING_TITLE
	if not title_path.is_empty() and ResourceLoader.exists(title_path):
		_title_image.texture = load(title_path)
		_title_image.show()
		# Готовая надпись LOADING заменяет логотип и текст, но спиннер
		# остаётся видимым под ней.
		_logo.hide()
		_title.hide()
		_spacer.hide()
	else:
		var logo_path := CoreSettings.IMAGE_LOGO
		if logo_path.is_empty():
			logo_path = "res://icon.svg"
		if ResourceLoader.exists(logo_path):
			_logo.texture = load(logo_path)

	_title.text = CoreSettings.TEXT_LOADING
	_title.visible = not _title.text.is_empty()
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

	if _title_image.visible:
		var image_width := view.x * (0.62 if portrait else 0.38)
		var image_height := image_width * (144.0 / 563.0)
		var image_top := view.y * (0.60 if portrait else 0.63) - image_height * 0.5
		_title_image.position = Vector2((view.x - image_width) * 0.5, image_top)
		_title_image.size = Vector2(image_width, image_height)
		# Спиннер под надписью LOADING: VBox без логотипа/текста, только он.
		var spinner_size := maxf(s * 0.08, 24.0)
		_spinner.custom_minimum_size = Vector2(spinner_size, spinner_size)
		_spinner.thickness = maxf(s * 0.009, 5.0)
		_vbox.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_vbox.position = Vector2(
			(view.x - spinner_size) * 0.5,
			image_top + image_height + maxf(s * 0.03, 10.0)
		)
		_vbox.size = Vector2(spinner_size, spinner_size)
		return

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
