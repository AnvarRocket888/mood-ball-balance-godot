class_name EntryDetailScreen
extends Control

var app: GameApp
var entry: MoodEntry
var _note: TextEdit
var _selected_tags: Array[String] = []
var _photo_path := ""
var _voice_path := ""
var _recording := false
var _playing := false
var _photo_view: TextureRect
var _photo_button: AppButton
var _photo_menu: PopupMenu
var _record_button: AppButton
var _play_button: AppButton
var _remove_voice: AppButton
var _margin: MarginContainer
var _pending_deletes: Array[String] = []


func setup(app_ref: GameApp, params: Dictionary = {}) -> void:
	app = app_ref
	entry = params.get("entry")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_path = entry.photo_path
	_voice_path = entry.voice_note_path
	_build()
	app.media.photo_ready.connect(_on_photo_ready)
	app.media.photo_failed.connect(_on_photo_failed)
	app.media.recording_ready.connect(_on_recording_ready)
	app.media.recording_failed.connect(_on_recording_failed)
	app.media.audio_finished.connect(_on_audio_finished)


func _build() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = load(Cosmetics.CLASSIC_BACKDROP)
	add_child(background)
	AppTheme.add_shade(self)

	_margin = MarginContainer.new()
	var margin := _margin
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
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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

	_build_photo(body)
	_build_voice(body)

	var save := AppButton.new()
	save.setup(AppStrings.ENTRY_DETAIL_SAVE)
	save.pressed.connect(_save)
	body.add_child(save)

	var delete := AppButton.new()
	delete.setup(AppStrings.ENTRY_DETAIL_DELETE, "danger")
	delete.pressed.connect(_delete)
	body.add_child(delete)


func _build_photo(body: VBoxContainer) -> void:
	var heading := Label.new()
	heading.text = AppStrings.ENTRY_DETAIL_PHOTO_HEADING
	heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	heading.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	body.add_child(heading)

	_photo_view = TextureRect.new()
	_photo_view.custom_minimum_size = Vector2(0, UiScale.px(160))
	_photo_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	body.add_child(_photo_view)

	_photo_button = AppButton.new()
	_photo_button.pressed.connect(_open_photo_menu)
	body.add_child(_photo_button)

	_photo_menu = PopupMenu.new()
	_photo_menu.add_item(AppStrings.ENTRY_DETAIL_TAKE_PHOTO, 0)
	_photo_menu.add_item(AppStrings.ENTRY_DETAIL_CHOOSE_PHOTO, 1)
	_photo_menu.add_item(AppStrings.ENTRY_DETAIL_REMOVE_PHOTO, 2)
	_photo_menu.id_pressed.connect(_on_photo_action)
	add_child(_photo_menu)
	_refresh_photo()


func _refresh_photo() -> void:
	_photo_view.visible = not _photo_path.is_empty()
	_photo_button.text = AppStrings.ENTRY_DETAIL_CHANGE_PHOTO if not _photo_path.is_empty() else AppStrings.ENTRY_DETAIL_ADD_PHOTO
	if _photo_path.is_empty():
		return
	var absolute := _photo_path
	if absolute.begins_with("user://"):
		absolute = ProjectSettings.globalize_path(absolute)
	var image := Image.load_from_file(absolute)
	if image != null:
		_photo_view.texture = ImageTexture.create_from_image(image)


func _open_photo_menu() -> void:
	_photo_menu.popup_centered(Vector2i(int(UiScale.px(280)), 0))


func _on_photo_action(id: int) -> void:
	match id:
		0:
			app.media.pick_photo(entry.id, true)
		1:
			app.media.pick_photo(entry.id, false)
		2:
			if not _photo_path.is_empty():
				_pending_deletes.append(_photo_path)
			_photo_path = ""
			_refresh_photo()


func _on_photo_ready(entry_id: String, path: String) -> void:
	if entry_id == entry.id:
		_photo_path = path
		_refresh_photo()


func _on_photo_failed(_entry_id: String, _reason: String) -> void:
	app.confirm(
		AppStrings.ENTRY_DETAIL_PHOTO_DENIED_TITLE,
		AppStrings.ENTRY_DETAIL_PHOTO_DENIED_MESSAGE,
		"Open Settings",
		_open_app_settings,
	)


func _build_voice(body: VBoxContainer) -> void:
	var heading := Label.new()
	heading.text = AppStrings.ENTRY_DETAIL_VOICE_HEADING
	heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	heading.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	body.add_child(heading)

	_record_button = AppButton.new()
	_record_button.pressed.connect(_toggle_record)
	body.add_child(_record_button)

	_play_button = AppButton.new()
	_play_button.pressed.connect(_toggle_play)
	body.add_child(_play_button)

	_remove_voice = AppButton.new()
	_remove_voice.setup(AppStrings.ENTRY_DETAIL_REMOVE_VOICE, "secondary")
	_remove_voice.pressed.connect(func():
		app.media.stop_voice()
		if not _voice_path.is_empty():
			_pending_deletes.append(_voice_path)
		_voice_path = ""
		_playing = false
		_refresh_voice()
	)
	body.add_child(_remove_voice)
	_refresh_voice()


func _refresh_voice() -> void:
	_record_button.text = AppStrings.ENTRY_DETAIL_STOP_RECORDING if _recording else (AppStrings.ENTRY_DETAIL_RE_RECORD_VOICE if not _voice_path.is_empty() else AppStrings.ENTRY_DETAIL_RECORD_VOICE)
	_play_button.visible = not _voice_path.is_empty()
	_play_button.text = AppStrings.ENTRY_DETAIL_STOP_VOICE if _playing else AppStrings.ENTRY_DETAIL_PLAY_VOICE
	_remove_voice.visible = not _voice_path.is_empty() and not _recording


func _toggle_record() -> void:
	if _recording:
		app.media.stop_recording()
		_recording = false
	else:
		app.media.start_recording(entry.id)
		_recording = true
	_refresh_voice()


func _toggle_play() -> void:
	if _playing:
		app.media.stop_voice()
		_playing = false
	else:
		app.media.play_voice(_voice_path)
		_playing = true
	_refresh_voice()


func _on_recording_ready(entry_id: String, path: String) -> void:
	if entry_id == entry.id:
		_voice_path = path
		_recording = false
		_refresh_voice()


func _on_recording_failed(_reason: String) -> void:
	_recording = false
	app.confirm(
		AppStrings.ENTRY_DETAIL_MIC_DENIED_TITLE,
		AppStrings.ENTRY_DETAIL_MIC_DENIED_MESSAGE,
		"Open Settings",
		_open_app_settings,
	)
	_refresh_voice()


func _open_app_settings() -> void:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var core = loop.root.get_node_or_null("HatchCore")
		if core != null and core.has_method("call_native"):
			core.call_native("HatchPlatform", "open_app_settings", [])


func _process(_delta: float) -> void:
	if _margin == null:
		return
	var keyboard := DisplayServer.virtual_keyboard_get_height()
	var screen_width := maxf(1.0, float(DisplayServer.screen_get_size().x))
	var factor := 1080.0 / screen_width
	_margin.offset_bottom = -(UiScale.px(8) + float(keyboard) * factor)


func _exit_tree() -> void:
	if _recording:
		app.media.stop_recording()
		_recording = false


func _on_audio_finished() -> void:
	_playing = false
	_refresh_voice()


func _save() -> void:
	if _recording:
		app.media.stop_recording()
		_recording = false
	for path in _pending_deletes:
		app.media.delete_file(path)
	_pending_deletes.clear()
	var changes := {
		"note": _note.text,
		"tags": _selected_tags.duplicate(),
		"photo_path": _photo_path,
		"voice_note_path": _voice_path,
	}
	if _photo_path.is_empty() and not entry.photo_path.is_empty():
		changes["clear_photo"] = true
	if _voice_path.is_empty() and not entry.voice_note_path.is_empty():
		changes["clear_voice_note"] = true
	var updated := entry.copy_with(changes)
	app.store.update_entry(updated)
	app.feedback.select()
	app.pop(app.current_tab)


func _delete() -> void:
	if _recording:
		app.media.stop_recording()
		_recording = false
	app.confirm(
		AppStrings.DELETE_CONFIRM_TITLE,
		AppStrings.DELETE_CONFIRM_MESSAGE,
		AppStrings.DELETE,
		func():
			app.store.delete_entry(entry.id)
			app.media.delete_file(entry.photo_path)
			app.media.delete_file(entry.voice_note_path)
			for path in _pending_deletes:
				app.media.delete_file(path)
			app.feedback.warn()
			app.pop(app.current_tab),
		true,
	)
