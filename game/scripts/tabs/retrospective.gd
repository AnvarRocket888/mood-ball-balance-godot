class_name RetrospectiveTab
extends Control

var app: GameApp
var _body: VBoxContainer


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.day_changed.connect(_refresh)
	app.store.entries_changed.connect(_refresh)
	_refresh()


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
	column.add_theme_constant_override("separation", int(UiScale.px(10)))
	margin.add_child(column)

	var title := Label.new()
	title.text = AppStrings.RETROSPECTIVE_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(UiScale.px(12)))
	scroll.add_child(_body)


func _refresh() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	var now := Time.get_datetime_dict_from_system()
	var week := RetroModel.week_entries(app.store.entries, now)
	if RetroModel.locked(week):
		var locked := Label.new()
		locked.text = AppStrings.LOCKED_TITLE
		locked.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
		locked.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		_body.add_child(locked)
		var message := Label.new()
		message.text = AppStrings.locked_message(RetroModel.distinct_days(week), RetroModel.MIN_DAYS)
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
		message.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		_body.add_child(message)
		return

	var heading := Label.new()
	heading.text = AppStrings.WEEK_WAVE_HEADING
	heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	heading.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_body.add_child(heading)

	var chart := WaveChart.new()
	chart.custom_minimum_size = Vector2(0, UiScale.px(190))
	var averages := WaveModel.daily_averages(app.store.entries, DateUtils.start_of_week(now))
	var points: Array = []
	for i in averages.size():
		if averages[i] == null:
			continue
		points.append({
			"x": float(i) / 7.0,
			"y": averages[i],
			"color": AppColors.JOY if averages[i] >= 0 else AppColors.SADNESS,
		})
	chart.set_points(points, ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
	_body.add_child(chart)

	var moments := RetroModel.dip_and_peak(week)
	var notable := Label.new()
	notable.text = AppStrings.NOTABLE_MOMENTS_HEADING
	notable.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	notable.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_body.add_child(notable)
	if moments.dip != null:
		_body.add_child(_moment_card(moments.dip, true))
	if moments.peak != null:
		_body.add_child(_moment_card(moments.peak, false))

	var landscape_heading := Label.new()
	landscape_heading.text = AppStrings.LANDSCAPE_HEADING
	landscape_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	landscape_heading.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_body.add_child(landscape_heading)

	var landscape := LandscapeView.new()
	landscape.custom_minimum_size = Vector2(0, UiScale.px(150))
	var palette_id: String = app.store.shop_selected.get("landscapePalette", ShopCatalog.default_id("landscapePalette"))
	landscape.setup(Cosmetics.landscape_palette(palette_id), averages)
	_body.add_child(landscape)

	var hills := Label.new()
	hills.text = AppStrings.LANDSCAPE_HILLS_LEGEND
	hills.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	hills.add_theme_color_override("font_color", AppColors.SUCCESS)
	_body.add_child(hills)
	var valleys := Label.new()
	valleys.text = AppStrings.LANDSCAPE_VALLEYS_LEGEND
	valleys.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	valleys.add_theme_color_override("font_color", AppColors.SADNESS)
	_body.add_child(valleys)


func _moment_card(entry: MoodEntry, is_dip: bool) -> Control:
	var card := PanelContainer.new()
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(12)))
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)

	var weekday: String = DateUtils.WEEKDAY_NAMES[DateUtils.weekday_index(DateUtils.parse_iso(entry.timestamp))]
	var prompt := Label.new()
	prompt.text = AppStrings.dip_prompt(weekday) if is_dip else AppStrings.peak_prompt(weekday)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	prompt.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(prompt)

	var note := TextEdit.new()
	note.text = entry.note
	note.custom_minimum_size = Vector2(0, UiScale.px(80))
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	column.add_child(note)

	var save := AppButton.new()
	save.setup(AppStrings.SAVE_NOTE, "secondary")
	save.pressed.connect(func():
		app.store.update_entry(entry.copy_with({"note": note.text}))
		save.text = AppStrings.NOTE_SAVED
	)
	column.add_child(save)
	return card
