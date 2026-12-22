extends RefCounted
class_name ScreenUI

## Фабрика оформления экранов кора (фон-обложка, кнопки, панель).
## Все цвета/пути берутся из CoreSettings — правится только он.

# ── Фон ───────────────────────────────────────────────────────────────────────

## Ставит картинку-фон в режиме «cover»: заполняет экран целиком в любой
## ориентации, лишнее обрезается. Если путь пуст или файл не найден —
## показывается запасной цветной фон (fallback).
static func apply_background(background: TextureRect, fallback: CanvasItem, path: String) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		background.texture = null
		background.hide()
		fallback.show()
		return
	var texture: Texture2D = load(path)
	if texture == null:
		background.texture = null
		background.hide()
		fallback.show()
		return
	background.texture = texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.show()
	fallback.hide()

# ── Кнопки ────────────────────────────────────────────────────────────────────

## Готовит экземпляр цвета состояния и стиль для кнопки основного действия.
static func apply_primary_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _primary_style(CoreSettings.BUTTON_PRIMARY_BG))
	button.add_theme_stylebox_override("hover", _primary_style(CoreSettings.BUTTON_PRIMARY_BG_HOVER))
	button.add_theme_stylebox_override("pressed", _primary_style(CoreSettings.BUTTON_PRIMARY_BG_PRESSED))
	button.add_theme_stylebox_override("focus", _primary_style(CoreSettings.BUTTON_PRIMARY_BG))
	button.add_theme_stylebox_override("disabled", _primary_style(CoreSettings.BUTTON_PRIMARY_BG_PRESSED))
	button.add_theme_color_override("font_color", CoreSettings.BUTTON_PRIMARY_TEXT)
	button.add_theme_color_override("font_hover_color", CoreSettings.BUTTON_PRIMARY_TEXT)
	button.add_theme_color_override("font_pressed_color", CoreSettings.BUTTON_PRIMARY_TEXT)
	button.add_theme_color_override("font_focus_color", CoreSettings.BUTTON_PRIMARY_TEXT)
	button.add_theme_color_override("font_outline_color", CoreSettings.BUTTON_PRIMARY_TEXT)

## Кнопка «Skip» (второстепенная).
static func apply_skip_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _skip_style(CoreSettings.BUTTON_SKIP_BG))
	button.add_theme_stylebox_override("hover", _skip_style(CoreSettings.BUTTON_SKIP_BG_HOVER))
	button.add_theme_stylebox_override("pressed", _skip_style(CoreSettings.BUTTON_SKIP_BG_PRESSED))
	button.add_theme_stylebox_override("focus", _skip_style(CoreSettings.BUTTON_SKIP_BG))
	button.add_theme_color_override("font_color", CoreSettings.BUTTON_SKIP_TEXT)
	button.add_theme_color_override("font_hover_color", CoreSettings.BUTTON_SKIP_TEXT)
	button.add_theme_color_override("font_pressed_color", CoreSettings.BUTTON_SKIP_TEXT)

## Панель «Нет интернета».
static func panel_style() -> StyleBox:
	if not CoreSettings.NO_INTERNET_PANEL_TEXTURE.is_empty() and ResourceLoader.exists(CoreSettings.NO_INTERNET_PANEL_TEXTURE):
		# Готовая панель уже содержит текст: растягиваем её целиком, без 9-slice.
		var textured := StyleBoxTexture.new()
		textured.texture = load(CoreSettings.NO_INTERNET_PANEL_TEXTURE)
		return textured
	var style := StyleBoxFlat.new()
	style.bg_color = CoreSettings.NO_INTERNET_PANEL_BG
	style.border_color = CoreSettings.NO_INTERNET_PANEL_BORDER
	style.set_border_width_all(CoreSettings.NO_INTERNET_PANEL_BORDER_WIDTH)
	style.set_corner_radius_all(CoreSettings.NO_INTERNET_PANEL_RADIUS)
	return style

# ── Текст ─────────────────────────────────────────────────────────────────────

## Имитация жирного начертания штатным шрифтом: обводка цветом текста.
static func apply_bold(label: Control, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	var color: Color = label.get_theme_color("font_color")
	label.add_theme_color_override("font_outline_color", color)
	label.add_theme_constant_override("outline_size", maxi(2, int(size * 0.03)))

## Жирный текст кнопки: размер шрифта + обводка (цвет уже задан стилем кнопки).
static func apply_bold_button(button: Button, size: int) -> void:
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_constant_override("outline_size", maxi(2, int(size * 0.04)))

# ── Внутреннее ────────────────────────────────────────────────────────────────

static func _primary_style(background: Color) -> StyleBox:
	if not CoreSettings.BUTTON_PRIMARY_TEXTURE.is_empty() and ResourceLoader.exists(CoreSettings.BUTTON_PRIMARY_TEXTURE):
		var style := _nine_patch(CoreSettings.BUTTON_PRIMARY_TEXTURE)
		style.modulate_color = background
		return style
	var flat := StyleBoxFlat.new()
	flat.bg_color = background
	flat.border_color = CoreSettings.BUTTON_PRIMARY_BORDER
	flat.set_border_width_all(CoreSettings.BUTTON_PRIMARY_BORDER_WIDTH)
	flat.set_corner_radius_all(CoreSettings.BUTTON_PRIMARY_RADIUS)
	flat.content_margin_left = 28
	flat.content_margin_right = 28
	flat.content_margin_top = 8
	flat.content_margin_bottom = 8
	flat.shadow_color = Color(0, 0, 0, 0.25)
	flat.shadow_size = 4
	flat.shadow_offset = Vector2(0, 2)
	return flat

static func _skip_style(background: Color) -> StyleBox:
	if not CoreSettings.BUTTON_SKIP_TEXTURE.is_empty() and ResourceLoader.exists(CoreSettings.BUTTON_SKIP_TEXTURE):
		var style := _nine_patch(CoreSettings.BUTTON_SKIP_TEXTURE)
		style.modulate_color = background
		return style
	var flat := StyleBoxFlat.new()
	flat.bg_color = background
	flat.set_corner_radius_all(CoreSettings.BUTTON_SKIP_RADIUS)
	flat.content_margin_left = 20
	flat.content_margin_right = 20
	flat.content_margin_top = 6
	flat.content_margin_bottom = 6
	return flat

## 9-patch из картинки: края по трети текстуры.
static func _nine_patch(path: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	var texture: Texture2D = load(path)
	style.texture = texture
	if texture != null:
		var margin_x := texture.get_width() / 3
		var margin_y := texture.get_height() / 3
		style.texture_margin_left = margin_x
		style.texture_margin_right = margin_x
		style.texture_margin_top = margin_y
		style.texture_margin_bottom = margin_y
	return style
