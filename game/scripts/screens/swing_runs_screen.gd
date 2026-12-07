class_name SwingRunsScreen
extends Control

signal back_requested

var app: GameApp
var _body: VBoxContainer


func setup(app_ref: GameApp) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()


func refresh() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	if app.store.swing_runs.is_empty():
		var empty := Label.new()
		empty.text = "No runs yet. Launch the ball."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
		empty.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		_body.add_child(empty)
		return
	var rank := 1
	for run in app.store.swing_runs:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY if rank == 1 else AppColors.BORDER, 0.8))
		_body.add_child(card)
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
		margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
		margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
		margin.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
		card.add_child(margin)
		var row := HBoxContainer.new()
		margin.add_child(row)
		var place := Label.new()
		place.text = "%d" % rank
		place.custom_minimum_size = Vector2(UiScale.px(28), 0)
		place.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
		place.add_theme_color_override("font_color", AppColors.GRADIENT_END if rank == 1 else AppColors.TEXT_TERTIARY)
		row.add_child(place)
		var score := Label.new()
		score.text = "Score %d" % int(run.get("score", 0))
		score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
		score.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		row.add_child(score)
		var date := Label.new()
		var iso := str(run.get("date", ""))
		date.text = DateUtils.friendly_day(iso, Time.get_datetime_dict_from_system()) if not iso.is_empty() else ""
		date.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		date.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		row.add_child(date)
		rank += 1


func _build() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = load("res://game/assets/images/backgrounds/background_nebula_horizon.png")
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
	bar.setup("Best Runs")
	bar.back_pressed.connect(func(): back_requested.emit())
	column.add_child(bar)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(UiScale.px(8)))
	scroll.add_child(_body)
