class_name AtlasScreen
extends Control

var app: GameApp
var _body: VBoxContainer


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.day_changed.connect(_refresh)
	app.store.atlas_changed.connect(_refresh)
	app.store.wallet_changed.connect(_refresh)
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
	margin.add_child(column)
	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup("%s · %d" % [AppStrings.ATLAS_TITLE, app.store.stardust_balance])
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)
	var caption := Label.new()
	caption.text = AppStrings.ATLAS_CAPTION
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(caption)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)


func _refresh() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(UiScale.px(8)))
	grid.add_theme_constant_override("v_separation", int(UiScale.px(8)))
	_body.add_child(grid)
	for item in ConstellationCatalog.ITEMS:
		var unlocked: bool = app.store.atlas_unlocked.has(item.id)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY if unlocked else AppColors.BORDER))
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", int(UiScale.px(10)))
		margin.add_theme_constant_override("margin_right", int(UiScale.px(10)))
		margin.add_theme_constant_override("margin_top", int(UiScale.px(10)))
		margin.add_theme_constant_override("margin_bottom", int(UiScale.px(10)))
		card.add_child(margin)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", int(UiScale.px(6)))
		margin.add_child(column)
		var art := ConstellationArt.new()
		art.custom_minimum_size = Vector2(0, UiScale.px(90))
		art.setup(int(item.seed), unlocked)
		column.add_child(art)
		var name_label := Label.new()
		name_label.text = item.name if unlocked else AppStrings.ATLAS_LOCKED_NAME
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		name_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		column.add_child(name_label)
		if unlocked:
			var flavor := Label.new()
			flavor.text = item.flavor
			flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			flavor.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TAB)
			flavor.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
			column.add_child(flavor)
		else:
			var chart := AppButton.new()
			chart.text = "%s · %s" % [AppStrings.ATLAS_UNLOCK, AppStrings.atlas_price(int(item.price))]
			chart.disabled = app.store.stardust_balance < int(item.price)
			chart.pressed.connect(func():
				if app.store.unlock_constellation(item.id):
					app.feedback.unlock()
			)
			column.add_child(chart)
		grid.add_child(card)
