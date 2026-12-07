class_name EntryRow
extends Button

var entry: MoodEntry
var _dot: ColorRect
var _title: Label
var _note: Label
var _time: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(74))
	focus_mode = Control.FOCUS_NONE
	flat = false
	text = ""
	add_theme_stylebox_override("normal", AppTheme.card_style())
	add_theme_stylebox_override("hover", AppTheme.card_style(AppColors.PRIMARY))
	add_theme_stylebox_override("pressed", AppTheme.card_style(AppColors.PRIMARY))


func setup(value: MoodEntry) -> void:
	entry = value
	if _title == null:
		_build()
	_fill()


func title_text() -> String:
	return _title.text if _title != null else ""


func _build() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = UiScale.px(14)
	column.offset_right = -UiScale.px(14)
	column.offset_top = UiScale.px(10)
	column.offset_bottom = -UiScale.px(10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", int(UiScale.px(2)))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	_dot = ColorRect.new()
	_dot.custom_minimum_size = Vector2(UiScale.px(10), UiScale.px(4))
	_dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_dot)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_title.clip_text = true
	column.add_child(_title)

	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_note.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_note.clip_text = true
	column.add_child(_note)

	_time = Label.new()
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_time.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(_time)


func _fill() -> void:
	_dot.color = Emotion.color(entry.emotion)
	_title.text = "%s · %s" % [Emotion.label(entry.emotion), entry.intensity_bucket().capitalize()]
	_note.text = entry.note
	_note.visible = not entry.note.is_empty()
	_time.text = DateUtils.friendly_time(DateUtils.parse_iso(entry.timestamp))
