class_name EntryRow
extends Button

var entry: MoodEntry
var _dot: ColorRect
var _title: Label
var _note: Label
var _time: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(64))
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
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = UiScale.px(12)
	row.offset_right = -UiScale.px(8)
	row.add_theme_constant_override("separation", int(UiScale.px(10)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	_dot = ColorRect.new()
	_dot.custom_minimum_size = Vector2(UiScale.px(12), UiScale.px(12))
	_dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_dot)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_title.clip_text = true
	column.add_child(_title)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_note.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_note.clip_text = true
	column.add_child(_note)

	_time = Label.new()
	_time.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_time.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	row.add_child(_time)
	var chevron := IconLabel.new()
	chevron.setup(Icons.CHEVRON_FORWARD, AppTextStyles.SIZE_CAPTION, AppColors.TEXT_TERTIARY)
	row.add_child(chevron)


func _fill() -> void:
	_dot.color = Emotion.color(entry.emotion)
	_title.text = "%s · %s" % [Emotion.label(entry.emotion), entry.intensity_bucket().capitalize()]
	_note.text = entry.note
	_time.text = DateUtils.friendly_time(DateUtils.parse_iso(entry.timestamp))
