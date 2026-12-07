class_name SettingsScreen
extends Control

var app: GameApp


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = load(Cosmetics.CLASSIC_BACKDROP)
	add_child(background)
	AppTheme.add_shade(self)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)

	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup(AppStrings.SETTINGS_TITLE)
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", int(UiScale.px(10)))
	scroll.add_child(body)

	var sound_heading := Label.new()
	sound_heading.text = AppStrings.SETTINGS_SOUND_HEADING
	sound_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	body.add_child(sound_heading)

	_add_toggle(body, AppStrings.SETTINGS_SOUND_LABEL, app.store.sound_enabled, app.store.set_sound)
	_add_toggle(body, AppStrings.SETTINGS_HAPTICS_LABEL, app.store.haptics_enabled, app.store.set_haptics)

	var data_heading := Label.new()
	data_heading.text = AppStrings.SETTINGS_DATA_HEADING
	data_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	body.add_child(data_heading)

	var caption := Label.new()
	caption.text = AppStrings.SETTINGS_DATA_CAPTION
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	body.add_child(caption)

	var export := AppButton.new()
	export.setup(AppStrings.SETTINGS_EXPORT, "secondary")
	export.pressed.connect(_export)
	body.add_child(export)

	var import := AppButton.new()
	import.setup(AppStrings.SETTINGS_IMPORT, "secondary")
	import.pressed.connect(_import)
	body.add_child(import)

	var clear := AppButton.new()
	clear.setup(AppStrings.SETTINGS_CLEAR, "danger")
	clear.pressed.connect(_clear)
	body.add_child(clear)


func _export() -> void:
	app.clipboard_set(BackupService.export_text(app.store))
	app.feedback.select()
	app.confirm(
		AppStrings.SETTINGS_EXPORTED_TITLE,
		AppStrings.SETTINGS_EXPORTED_MESSAGE,
		AppStrings.OK,
		func(): pass,
	)


func _import() -> void:
	var text := app.clipboard_get()
	if text.is_empty():
		app.toast(AppStrings.SETTINGS_CLIPBOARD_EMPTY_MESSAGE)
		return
	app.confirm(
		AppStrings.SETTINGS_RESTORE_CONFIRM_TITLE,
		AppStrings.SETTINGS_RESTORE_CONFIRM_MESSAGE,
		AppStrings.SETTINGS_RESTORE,
		func():
			var parsed := BackupService.parse(text)
			if parsed.ok:
				BackupService.apply(app.store, parsed.data)
				app.toast(AppStrings.SETTINGS_RESTORED_MESSAGE)
			else:
				app.toast(AppStrings.SETTINGS_RESTORE_ERROR_TITLE)
	)


func _clear() -> void:
	app.confirm(
		AppStrings.SETTINGS_CLEAR_CONFIRM_TITLE,
		AppStrings.SETTINGS_CLEAR_CONFIRM_MESSAGE,
		AppStrings.DELETE,
		func():
			BackupService.clear(app.store)
			app.toast(AppStrings.SETTINGS_CLEARED_MESSAGE),
		true,
	)


func _add_toggle(body: VBoxContainer, label_text: String, initial: bool, setter: Callable) -> void:
	var row := Button.new()
	row.custom_minimum_size = Vector2(0, UiScale.px(64))
	row.flat = false
	row.focus_mode = Control.FOCUS_NONE
	row.add_theme_stylebox_override("normal", AppTheme.card_style())
	row.add_theme_stylebox_override("hover", AppTheme.card_style(AppColors.PRIMARY))
	row.add_theme_stylebox_override("pressed", AppTheme.card_style(AppColors.PRIMARY))
	body.add_child(row)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(margin)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(line)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(label)
	var switch := ToggleSwitch.new()
	switch.setup(initial)
	switch.toggled.connect(func(value: bool): setter.call(value))
	line.add_child(switch)
	row.pressed.connect(func(): switch.toggle())
