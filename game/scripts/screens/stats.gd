class_name StatsScreen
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
	margin.add_child(column)
	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup(AppStrings.STATS_TITLE)
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)

	if app.store.entries.is_empty():
		var empty := Label.new()
		empty.text = AppStrings.STATS_EMPTY_TITLE
		empty.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
		empty.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		column.add_child(empty)
		return

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", int(UiScale.px(12)))
	scroll.add_child(body)

	var overview := Label.new()
	overview.text = AppStrings.STATS_OVERVIEW_HEADING
	overview.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	body.add_child(overview)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(UiScale.px(8)))
	grid.add_theme_constant_override("v_separation", int(UiScale.px(8)))
	body.add_child(grid)
	grid.add_child(_tile(str(app.store.entries.size()), AppStrings.STATS_TOTAL_CHECK_INS))
	grid.add_child(_tile(str(StatsModel.active_days(app.store.entries)), AppStrings.STATS_ACTIVE_DAYS))
	grid.add_child(_tile("%d%%" % int(round(StatsModel.average_intensity(app.store.entries) * 100)), AppStrings.STATS_AVG_INTENSITY))
	grid.add_child(_tile(StatsModel.busiest_period(app.store.entries).capitalize(), AppStrings.STATS_BUSIEST_TIME))

	var breakdown := Label.new()
	breakdown.text = AppStrings.STATS_MOOD_BREAKDOWN_HEADING
	breakdown.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	body.add_child(breakdown)
	var counts := StatsModel.emotion_counts(app.store.entries)
	var max_count := 1
	for value in counts.values():
		max_count = maxi(max_count, int(value))
	for name in Emotion.all():
		var count := int(counts.get(name, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(UiScale.px(8)))
		var label := Label.new()
		label.text = Emotion.label(name)
		label.custom_minimum_size = Vector2(UiScale.px(110), 0)
		label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		label.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		row.add_child(label)
		var progress := ProgressBar.new()
		progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress.max_value = max_count
		progress.value = count
		progress.show_percentage = false
		progress.custom_minimum_size = Vector2(0, UiScale.px(12))
		var fill := StyleBoxFlat.new()
		fill.bg_color = Emotion.color(name)
		fill.set_corner_radius_all(int(UiScale.px(6)))
		progress.add_theme_stylebox_override("fill", fill)
		var track := StyleBoxFlat.new()
		track.bg_color = Color(AppColors.SURFACE_ELEVATED, 0.9)
		track.set_corner_radius_all(int(UiScale.px(6)))
		progress.add_theme_stylebox_override("background", track)
		row.add_child(progress)
		var number := Label.new()
		number.text = str(count)
		number.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		row.add_child(number)
		body.add_child(row)

	var tags := Label.new()
	tags.text = AppStrings.STATS_TOP_TAGS_HEADING
	tags.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	body.add_child(tags)
	for item in StatsModel.top_tags(app.store.entries, 5):
		var line := Label.new()
		line.text = "%s · %d" % [MoodTags.label(item.tag), item.count]
		line.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
		line.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		body.add_child(line)


func _tile(value: String, label_text: String) -> Control:
	var panel := PanelContainer.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(2)))
	panel.add_child(column)
	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	value_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(value_label)
	var caption := Label.new()
	caption.text = label_text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(caption)
	return panel
