class_name SwingMenu
extends Control

signal play_requested
signal shop_requested
signal lucky_requested
signal runs_requested
signal history_requested
signal journal_requested
signal policy_requested
signal support_requested

var app: GameApp
var _best: Label


func setup(app_ref: GameApp) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()


func refresh() -> void:
	if _best != null:
		_best.text = "Best run · %d" % int(app.store.swing_best)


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
	margin.add_theme_constant_override("margin_left", int(UiScale.px(24)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(24)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(24)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(24)))
	add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)

	var ball := TextureRect.new()
	ball.texture = load("res://game/assets/images/emotions/ball_neutral.png")
	ball.custom_minimum_size = Vector2(UiScale.px(118), UiScale.px(118))
	ball.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(ball)

	var title := Label.new()
	title.text = "SWING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_LARGE_TITLE)
	title.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Collect stars, dodge spikes"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	subtitle.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	column.add_child(subtitle)
	_best = Label.new()
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_best.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(_best)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, UiScale.px(22))
	column.add_child(spacer)

	var play := AppButton.new()
	play.setup("Play")
	play.pressed.connect(func(): play_requested.emit())
	column.add_child(play)
	var shop := AppButton.new()
	shop.setup("Shop", "secondary")
	shop.pressed.connect(func(): shop_requested.emit())
	column.add_child(shop)
	var lucky := AppButton.new()
	lucky.setup("Lucky Drop", "secondary")
	lucky.pressed.connect(func(): lucky_requested.emit())
	column.add_child(lucky)
	var runs := AppButton.new()
	runs.setup("Best Runs", "secondary")
	runs.pressed.connect(func(): runs_requested.emit())
	column.add_child(runs)
	var history := AppButton.new()
	history.setup("History", "secondary")
	history.pressed.connect(func(): history_requested.emit())
	column.add_child(history)
	var journal := AppButton.new()
	journal.setup("Journal", "secondary")
	journal.pressed.connect(func(): journal_requested.emit())
	column.add_child(journal)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", int(UiScale.px(8)))
	column.add_child(links)
	var policy := AppButton.new()
	policy.setup("Privacy Policy", "secondary")
	policy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy.custom_minimum_size = Vector2(0, UiScale.px(46))
	policy.pressed.connect(func(): policy_requested.emit())
	links.add_child(policy)
	var support := AppButton.new()
	support.setup("Support", "secondary")
	support.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	support.custom_minimum_size = Vector2(0, UiScale.px(46))
	support.pressed.connect(func(): support_requested.emit())
	links.add_child(support)
	for child in column.get_children():
		if child is Button:
			child.custom_minimum_size = Vector2(0, UiScale.px(46))
