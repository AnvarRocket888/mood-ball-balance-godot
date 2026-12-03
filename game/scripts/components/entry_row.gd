class_name EntryRow
extends Button

var entry: MoodEntry


func _ready() -> void:
	custom_minimum_size = Vector2(0, UiScale.px(64))
	focus_mode = Control.FOCUS_NONE
	text = ""


func setup(value: MoodEntry) -> void:
	entry = value
	if get_child_count() == 0:
		_build()
	_fill()


func _build() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", int(UiScale.px(10)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(UiScale.px(12), UiScale.px(12))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.name = "Dot"
	row.add_child(dot)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var title := Label.new()
	title.name = "Title"
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title)
	var note := Label.new()
	note.name = "Note"
	note.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	note.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(note)

	var time := Label.new()
	time.name = "Time"
	time.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	time.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	row.add_child(time)
	var chevron := IconLabel.new()
	chevron.setup(Icons.CHEVRON_FORWARD, AppTextStyles.SIZE_CAPTION, AppColors.TEXT_TERTIARY)
	row.add_child(chevron)


func _fill() -> void:
	var dot: ColorRect = get_node("HBoxContainer/Dot")
	dot.color = Emotion.color(entry.emotion)
	var title: Label = get_node("HBoxContainer/VBoxContainer/Title")
	title.text = "%s · %s" % [Emotion.label(entry.emotion), entry.intensity_bucket().capitalize()]
	var note: Label = get_node("HBoxContainer/VBoxContainer/Note")
	note.text = entry.note
	var time: Label = get_node("HBoxContainer/Time")
	time.text = DateUtils.friendly_time(DateUtils.parse_iso(entry.timestamp))
