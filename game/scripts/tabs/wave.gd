class_name WaveTab
extends Control

var app: GameApp
var _background: TextureRect
var _body: VBoxContainer


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.day_changed.connect(_refresh)
	app.store.entries_changed.connect(_refresh)
	_refresh()


func _build() -> void:
	_background = TextureRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.texture = load(Cosmetics.CLASSIC_BACKDROP)
	add_child(_background)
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
	title.text = AppStrings.WAVE_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", int(UiScale.px(10)))
	column.add_child(nav)
	var history = load("res://game/scenes/components/nav_tile.tscn").instantiate()
	history.setup(Icons.TODAY, AppStrings.HISTORY_TITLE)
	history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/history.tscn")))
	nav.add_child(history)
	var stats = load("res://game/scenes/components/nav_tile.tscn").instantiate()
	stats.setup(Icons.CHART_BAR_ALT_FILL, AppStrings.STATS_TITLE)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/stats.tscn")))
	nav.add_child(stats)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(UiScale.px(10)))
	scroll.add_child(_body)


func _refresh() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	var today := app.store.entries_for_day(DateUtils.to_iso(Time.get_datetime_dict_from_system()))
	if today.is_empty():
		var empty_title := Label.new()
		empty_title.text = AppStrings.WAVE_EMPTY_TITLE
		empty_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
		empty_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		_body.add_child(empty_title)
		var empty_body := Label.new()
		empty_body.text = AppStrings.WAVE_EMPTY_MESSAGE
		empty_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_body.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
		empty_body.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		_body.add_child(empty_body)
		return

	var card := PanelContainer.new()
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(12)))
	card.add_child(margin)
	var chart := WaveChart.new()
	chart.custom_minimum_size = Vector2(0, UiScale.px(210))
	chart.set_points(WaveModel.points(today, Time.get_datetime_dict_from_system()))
	margin.add_child(chart)
	_body.add_child(card)

	var heading := Label.new()
	heading.text = AppStrings.INSIGHTS_HEADING
	heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	heading.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_body.add_child(heading)

	for insight in Insights.generate(app.store.entries, Time.get_datetime_dict_from_system()):
		var insight_card := InsightCard.new()
		_body.add_child(insight_card)
		insight_card.setup(insight.text, insight.emotion)
