class_name EntryDetailScreen
extends Control

var app: GameApp
var entry: MoodEntry
var _note: TextEdit
var _selected_tags: Array[String] = []


func setup(app_ref: GameApp, params: Dictionary = {}) -> void:
	app = app_ref
	entry = params.get("entry")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = load(Cosmetics.CLASSIC_BACKDROP)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(10)))
	margin.add_child(column)

	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup(Emotion.label(entry.emotion))
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", int(UiScale.px(12)))
	scroll.add_child(body)

	var ball := TextureRect.new()
	ball.texture = load(Emotion.ball_asset(entry.emotion))
	ball.custom_minimum_size = Vector2(UiScale.px(84), UiScale.px(84))
	ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(ball)

	var title := Label.new()
	title.text = "%s · %s" % [Emotion.label(entry.emotion), entry.intensity_bucket().capitalize()]
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	body.add_child(title)

	var meta := Label.new()
	meta.text = "%s %s" % [
		DateUtils.friendly_day(entry.timestamp, Time.get_datetime_dict_from_system()),
		DateUtils.friendly_time(DateUtils.parse_iso(entry.timestamp)),
	]
	meta.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	meta.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	body.add_child(meta)

	var note_heading := Label.new()
	note_heading.text = AppStrings.ENTRY_DETAIL_NOTE_HEADING
	note_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	note_heading.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	body.add_child(note_heading)

	_note = TextEdit.new()
	_note.text = entry.note
	_note.custom_minimum_size = Vector2(0, UiScale.px(130))
	_note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	body.add_child(_note)

	var tags_heading := Label.new()
	tags_heading.text = AppStrings.ENTRY_DETAIL_TAGS_HEADING
	tags_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	tags_heading.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	body.add_child(tags_heading)

	var chips := HFlowContainer.new()
	body.add_child(chips)
	for tag in MoodTags.all():
		var chip := TagChip.new()
		chips.add_child(chip)
		chip.setup(tag, entry.tags.has(tag))
		chip.toggled.connect(func(on: bool):
			if on:
				if not _selected_tags.has(chip.tag):
					_selected_tags.append(chip.tag)
			else:
				_selected_tags.erase(chip.tag)
		)
		if entry.tags.has(tag) and not _selected_tags.has(tag):
			_selected_tags.append(tag)

	var photo := Label.new()
	photo.text = "Photo — available after media plugin"
	photo.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	photo.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	body.add_child(photo)

	var voice := Label.new()
	voice.text = "Voice note — available after media plugin"
	voice.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	voice.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	body.add_child(voice)

	var save := AppButton.new()
	save.setup(AppStrings.ENTRY_DETAIL_SAVE)
	save.pressed.connect(_save)
	body.add_child(save)

	var delete := AppButton.new()
	delete.setup(AppStrings.ENTRY_DETAIL_DELETE, "danger")
	delete.pressed.connect(_delete)
	body.add_child(delete)


func _save() -> void:
	var updated := entry.copy_with({"note": _note.text, "tags": _selected_tags.duplicate()})
	app.store.update_entry(updated)
	app.feedback.select()
	app.pop(app.current_tab)


func _delete() -> void:
	app.confirm(
		AppStrings.DELETE_CONFIRM_TITLE,
		AppStrings.DELETE_CONFIRM_MESSAGE,
		AppStrings.DELETE,
		func():
			app.store.delete_entry(entry.id)
			app.feedback.warn()
			app.pop(app.current_tab),
		true,
	)
