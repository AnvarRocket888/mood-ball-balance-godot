extends Control

## Экран запроса пуш-разрешения.
## Раскладка по референсу: полноэкранный фон-обложка (2000×2000, cover).
## Портрет: всё по центру снизу (текст, затем кнопки на всю ширину).
## Ландшафт: текст слева, кнопки справа (столбиком).
## Раскладка собирается контейнерами — переносы строк и высоты считает движок.

@onready var _background: TextureRect = %Background
@onready var _fallback: ColorRect = %BackgroundFallback
@onready var _logo: TextureRect = %Logo
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _primary: Button = %PrimaryButton
@onready var _skip: Button = %SkipButton

var _margin: MarginContainer = null
var _last_size := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fallback.color = Color.BLACK
	ScreenUI.apply_background(_background, _fallback, CoreSettings.IMAGE_BACKGROUND_PUSH)

	if not CoreSettings.IMAGE_LOGO.is_empty() and ResourceLoader.exists(CoreSettings.IMAGE_LOGO):
		_logo.texture = load(CoreSettings.IMAGE_LOGO)
		_logo.show()
	else:
		_logo.hide()

	_title.text = CoreSettings.TEXT_PUSH_TITLE
	_subtitle.text = CoreSettings.TEXT_PUSH_SUBTITLE
	_primary.text = CoreSettings.TEXT_PUSH_ALLOW
	_skip.text = CoreSettings.TEXT_PUSH_SKIP

	_title.add_theme_color_override("font_color", CoreSettings.COLOR_TEXT_PRIMARY)
	_subtitle.add_theme_color_override("font_color", CoreSettings.COLOR_TEXT_SECONDARY)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	ScreenUI.apply_primary_button(_primary)
	ScreenUI.apply_skip_button(_skip)

	_primary.pressed.connect(_on_allow_pressed)
	_skip.pressed.connect(_on_skip_pressed)

	resized.connect(_relayout)
	_relayout()

func _on_allow_pressed() -> void:
	HatchCore.push_request_allow()

func _on_skip_pressed() -> void:
	HatchCore.push_request_skip()

# ── Раскладка ─────────────────────────────────────────────────────────────────

func _relayout() -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0 or view == _last_size:
		return
	_last_size = view
	_build(view.x > view.y, view)

func _build(landscape: bool, view: Vector2) -> void:
	var s := minf(view.x, view.y)
	_place_logo(landscape, view)
	var margin_left := view.x * (0.075 if landscape else 0.028)
	var margin_right := view.x * (0.045 if landscape else 0.028)
	var gap := s * 0.026
	var button_h := maxf(s * 0.115, 44.0)
	var skip_h := button_h * 0.92

	# Шрифты и выравнивание текста под ориентацию. В ландшафте текст мельче
	# и сдвинут от камеры/Dynamic Island к центру экрана.
	var title_size := int(maxf(s * (0.046 if landscape else 0.052), 20.0))
	var subtitle_size := int(maxf(s * (0.032 if landscape else 0.042), 16.0))
	var button_font := int(maxf(s * 0.046, 16.0))
	ScreenUI.apply_bold(_title, title_size)
	_subtitle.add_theme_font_size_override("font_size", subtitle_size)
	ScreenUI.apply_bold_button(_primary, button_font)
	ScreenUI.apply_bold_button(_skip, button_font)

	var text_align := HORIZONTAL_ALIGNMENT_LEFT if landscape else HORIZONTAL_ALIGNMENT_CENTER
	_title.horizontal_alignment = text_align
	_subtitle.horizontal_alignment = text_align

	_primary.custom_minimum_size = Vector2(0, button_h)
	_skip.custom_minimum_size = Vector2(0, skip_h)

	# Новое дерево контейнеров.
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(margin_left))
	margin.add_theme_constant_override("margin_right", int(margin_right))
	# В портрете поднимаем весь блок (текст и кнопки) от нижнего края.
	margin.add_theme_constant_override("margin_bottom", int(s * (0.07 if landscape else 0.12)))
	add_child(margin)

	if landscape:
		_build_landscape(margin, view, gap, s)
	else:
		_build_portrait(margin, gap, s)

	# Старое дерево — после переноса виджетов в новое.
	if _margin != null:
		_margin.free()
	_margin = margin

func _build_portrait(margin: MarginContainer, gap: float, s: float) -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 0)
	margin.add_child(column)

	_title.reparent(column)
	column.add_child(_spacer(s * 0.012))
	_subtitle.reparent(column)
	column.add_child(_spacer(gap * 1.2))
	_primary.reparent(column)
	column.add_child(_spacer(gap * 0.6))
	_skip.reparent(column)

func _build_landscape(margin: MarginContainer, view: Vector2, gap: float, s: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(gap * 1.4))
	margin.add_child(row)

	# Левая колонка — тексты у нижнего края, подальше от камеры/Dynamic Island.
	var text_column := VBoxContainer.new()
	text_column.alignment = BoxContainer.ALIGNMENT_END
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override("separation", 0)
	_title.reparent(text_column)
	text_column.add_child(_spacer(s * 0.012))
	_subtitle.reparent(text_column)
	row.add_child(text_column)

	# Правая колонка — кнопки фиксированной ширины.
	var button_column := VBoxContainer.new()
	button_column.alignment = BoxContainer.ALIGNMENT_END
	button_column.custom_minimum_size = Vector2(clampf(view.x * 0.40, 360.0, 760.0), 0)
	button_column.add_theme_constant_override("separation", 0)
	_primary.reparent(button_column)
	button_column.add_child(_spacer(gap * 0.6))
	_skip.reparent(button_column)
	row.add_child(button_column)

func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, maxf(height, 1.0))
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

func _place_logo(landscape: bool, view: Vector2) -> void:
	if not _logo.visible:
		return
	var logo_size := view.y * 0.72 if landscape else view.x * 0.84
	var center := Vector2(view.x * 0.5, view.y * (0.30 if landscape else 0.36))
	_logo.position = center - Vector2(logo_size, logo_size) * 0.5
	_logo.size = Vector2(logo_size, logo_size)
