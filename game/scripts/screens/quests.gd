class_name QuestsScreen
extends Control

var app: GameApp
var _body: VBoxContainer


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.store.quests_changed.connect(_refresh)
	app.day_changed.connect(_refresh)
	app.store.entries_changed.connect(_refresh)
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
	bar.setup(AppStrings.QUESTS_TITLE)
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)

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
	var now := Time.get_datetime_dict_from_system()
	var today := app.store.entries_for_day(DateUtils.to_iso(now))
	for quest in QuestCatalog.DEFINITIONS:
		var card := PanelContainer.new()
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", int(UiScale.px(14)))
		margin.add_theme_constant_override("margin_right", int(UiScale.px(14)))
		margin.add_theme_constant_override("margin_top", int(UiScale.px(12)))
		margin.add_theme_constant_override("margin_bottom", int(UiScale.px(12)))
		card.add_child(margin)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(UiScale.px(10)))
		margin.add_child(row)
		var icon := IconLabel.new()
		icon.setup(int(quest.icon), AppTextStyles.SIZE_HEADLINE, AppColors.GRADIENT_END)
		row.add_child(icon)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		var title := Label.new()
		title.text = quest.title
		title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
		title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		column.add_child(title)
		var description := Label.new()
		description.text = quest.description
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		description.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
		column.add_child(description)
		var progress := QuestService.progress(quest.id, today)
		var key := QuestService.key_for(now, quest.id)
		var claimed := app.store.quests_claimed.has(key)
		var status := Label.new()
		status.text = "%d/%d · +%d" % [progress, QuestService.target(quest.id), int(quest.reward)]
		status.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
		status.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		column.add_child(status)

		if claimed:
			var claimed_label := Label.new()
			claimed_label.text = AppStrings.QUESTS_CLAIMED
			claimed_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
			claimed_label.add_theme_color_override("font_color", AppColors.SUCCESS)
			row.add_child(claimed_label)
		else:
			var claim := AppButton.new()
			claim.text = AppStrings.QUESTS_CLAIM
			claim.disabled = not QuestService.is_complete(quest.id, today)
			claim.pressed.connect(func():
				if app.store.claim_quest(key):
					app.store.add_stardust(int(quest.reward))
					app.feedback.unlock()
			)
			row.add_child(claim)
		_body.add_child(card)
