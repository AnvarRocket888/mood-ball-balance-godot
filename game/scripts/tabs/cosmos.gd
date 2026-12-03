class_name CosmosTab
extends Control

var app: GameApp
var _body: VBoxContainer


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.day_changed.connect(_refresh)
	for signal_name in ["entries_changed", "wallet_changed", "shop_changed", "quests_changed", "atlas_changed"]:
		app.store.connect(signal_name, _refresh)
	_refresh()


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
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)

	var title := Label.new()
	title.text = AppStrings.COSMOS_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", int(UiScale.px(10)))
	column.add_child(nav)
	var atlas = load("res://game/scenes/components/nav_tile.tscn").instantiate()
	atlas.setup(Icons.COMPASS_FILL, AppStrings.ATLAS_TITLE)
	atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atlas.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/atlas.tscn")))
	nav.add_child(atlas)
	var settings = load("res://game/scenes/components/nav_tile.tscn").instantiate()
	settings.setup(Icons.GEAR_ALT_FILL, AppStrings.SETTINGS_TITLE)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/settings.tscn")))
	nav.add_child(settings)

	var scroll := ScrollContainer.new()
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
	var now := Time.get_datetime_dict_from_system()
	var streak := Streak.compute(app.store.entries, now)
	var today := app.store.entries_for_day(DateUtils.to_iso(now))

	var streak_card := PanelContainer.new()
	var streak_margin := MarginContainer.new()
	streak_margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
	streak_margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
	streak_margin.add_theme_constant_override("margin_top", int(UiScale.px(12)))
	streak_margin.add_theme_constant_override("margin_bottom", int(UiScale.px(12)))
	streak_card.add_child(streak_margin)
	var streak_column := VBoxContainer.new()
	streak_margin.add_child(streak_column)
	var streak_title := Label.new()
	streak_title.text = AppStrings.streak_days(streak.current)
	streak_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	streak_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	streak_column.add_child(streak_title)
	var streak_meta := Label.new()
	streak_meta.text = "%s: %d · %s: %d" % [
		AppStrings.LONGEST_STREAK_LABEL, streak.longest,
		AppStrings.TOTAL_CHECK_INS_LABEL, app.store.entries.size(),
	]
	streak_meta.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	streak_meta.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	streak_column.add_child(streak_meta)
	_body.add_child(streak_card)

	var sky := Label.new()
	sky.text = AppStrings.SKY_MAP_HEADING
	sky.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_body.add_child(sky)
	var caption := Label.new()
	caption.text = AppStrings.SKY_MAP_CAPTION
	caption.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	_body.add_child(caption)
	var heatmap := ConstellationHeatmap.new()
	heatmap.custom_minimum_size = Vector2(0, UiScale.px(130))
	heatmap.setup(app.store.entries)
	_body.add_child(heatmap)

	var quests_button := AppButton.new()
	var done := 0
	for quest in QuestCatalog.DEFINITIONS:
		if QuestService.is_complete(quest.id, today):
			done += 1
	quests_button.text = "%s · %s" % [AppStrings.QUESTS_PREVIEW_HEADING, AppStrings.quests_completed_count(done, QuestCatalog.DEFINITIONS.size())]
	quests_button.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/quests.tscn")))
	_body.add_child(quests_button)

	var achievements_heading := Label.new()
	achievements_heading.text = AppStrings.ACHIEVEMENTS_HEADING
	achievements_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_body.add_child(achievements_heading)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(UiScale.px(8)))
	grid.add_theme_constant_override("v_separation", int(UiScale.px(8)))
	_body.add_child(grid)
	for achievement in Achievements.evaluate(app.store.entries, app.store.stardust_total_earned):
		var tile := AchievementTile.new()
		grid.add_child(tile)
		tile.setup(achievement)

	var shop_heading := Label.new()
	shop_heading.text = "%s · %s %d" % [AppStrings.SHOP_HEADING, AppStrings.SHOP_STARDUST_BALANCE, app.store.stardust_balance]
	shop_heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_body.add_child(shop_heading)
	for category in ShopCatalog.CATEGORIES:
		var category_label := Label.new()
		category_label.text = ShopCatalog.CATEGORY_LABELS[category]
		category_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		category_label.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		_body.add_child(category_label)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(UiScale.px(6)))
		_body.add_child(row)
		for item in ShopCatalog.items_for(category):
			var owned: bool = app.store.shop_unlocked.has(item.id)
			var equipped: bool = app.store.shop_selected.get(category, "") == item.id
			var tile := ShopItemTile.new()
			row.add_child(tile)
			tile.setup(item, owned, equipped, app.store.stardust_balance)
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.pressed.connect(_on_shop_item.bind(item, owned))


func _on_shop_item(item: Dictionary, owned: bool) -> void:
	if owned:
		app.store.select_item(item.id)
		app.feedback.select()
	elif app.store.unlock_item(item.id):
		app.feedback.unlock()
	else:
		app.toast("Not enough Stardust")
