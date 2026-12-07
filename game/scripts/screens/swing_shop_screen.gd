class_name SwingShopScreen
extends Control

signal back_requested

var app: GameApp
var _body: VBoxContainer
var _balance: Label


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
	_balance.text = "✦ %d Stardust" % app.store.stardust_balance
	for category in SwingShopCatalog.CATEGORIES:
		var heading := Label.new()
		heading.text = SwingShopCatalog.LABELS[category]
		heading.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
		heading.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		_body.add_child(heading)
		for item in SwingShopCatalog.items_for(category):
			_row(item)


func _row(item: Dictionary) -> Control:
	var owned: bool = int(item.price) == 0 or app.store.game_owned.has(item.id)
	var selected: bool = app.store.game_selected.get(item.category, SwingShopCatalog.DEFAULTS[item.category]) == item.id
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY if selected else AppColors.BORDER, 0.8))
	_body.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(12)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
	card.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(row)
	if item.has("asset"):
		var image := TextureRect.new()
		image.texture = load(item.asset)
		image.custom_minimum_size = Vector2(UiScale.px(30), UiScale.px(30))
		image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(image)
	else:
		var preview := ColorRect.new()
		preview.custom_minimum_size = Vector2(UiScale.px(22), UiScale.px(22))
		preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		preview.color = Color(item.get("color", "f5a93a"))
		row.add_child(preview)
	var label := Label.new()
	label.text = item.label
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	row.add_child(label)
	var action := AppButton.new()
	action.custom_minimum_size = Vector2(UiScale.px(86), UiScale.px(36))
	action.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	if selected:
		action.setup("Equipped", "secondary")
		action.disabled = true
	elif owned:
		action.setup("Equip", "secondary")
	else:
		action.setup("%d" % int(item.price))
		action.disabled = app.store.stardust_balance < int(item.price)
	action.pressed.connect(func(): _buy(item, owned))
	row.add_child(action)
	return card


func _buy(item: Dictionary, owned: bool) -> void:
	if not owned:
		if app.store.spend_stardust(int(item.price)) == -1:
			app.toast("Not enough Stardust")
			return
		app.store.own_game_item(item.id)
	app.store.game_selected[item.category] = item.id
	app.store.save()
	app.feedback.unlock() if not owned else app.feedback.select()
	refresh()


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
	bar.setup("Shop")
	bar.back_pressed.connect(func(): back_requested.emit())
	column.add_child(bar)
	_balance = Label.new()
	_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_balance.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	column.add_child(_balance)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(UiScale.px(8)))
	scroll.add_child(_body)
