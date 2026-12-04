class_name HistoryScreen
extends Control

var app: GameApp
var _filter := ""
var _list: VBoxContainer
var _filter_buttons: Array[Button] = []


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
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
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)

	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup(AppStrings.HISTORY_TITLE)
	bar.back_pressed.connect(func(): app.pop(app.current_tab))
	column.add_child(bar)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", int(UiScale.px(4)))
	column.add_child(filters)
	var all := Button.new()
	all.text = AppStrings.HISTORY_FILTER_ALL
	all.toggle_mode = true
	all.custom_minimum_size = Vector2(UiScale.px(48), UiScale.px(44))
	all.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TAB)
	all.pressed.connect(func(): _set_filter(""))
	filters.add_child(all)
	_filter_buttons.append(all)
	for name in Emotion.all():
		var button := Button.new()
		button.text = ""
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(UiScale.px(34), UiScale.px(34))
		button.add_theme_color_override("font_color", Emotion.color(name))
		var style := StyleBoxFlat.new()
		style.bg_color = Emotion.color(name)
		style.set_corner_radius_all(int(UiScale.px(20)))
		button.add_theme_stylebox_override("normal", style)
		var emotion_name := name
		button.pressed.connect(func(): _set_filter(emotion_name))
		filters.add_child(button)
		_filter_buttons.append(button)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", int(UiScale.px(4)))
	scroll.add_child(_list)


func _set_filter(emotion: String) -> void:
	_filter = emotion
	_refresh()


func _refresh() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
	for i in _filter_buttons.size():
		_filter_buttons[i].button_pressed = (i == 0 and _filter == "") or (i > 0 and Emotion.NAMES[i - 1] == _filter)

	var filtered := WaveModel.filter(app.store.entries, _filter)
	if filtered.is_empty():
		var label := Label.new()
		label.text = AppStrings.HISTORY_EMPTY_TITLE if app.store.entries.is_empty() else AppStrings.HISTORY_FILTER_EMPTY_MESSAGE
		label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
		label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
		_list.add_child(label)
		return

	for group in WaveModel.group_by_day(filtered):
		var day := Label.new()
		day.text = DateUtils.friendly_day(group.day + "T00:00:00", Time.get_datetime_dict_from_system())
		day.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
		day.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
		_list.add_child(day)
		for entry in group.entries:
			var row := EntryRow.new()
			row.setup(entry)
			row.pressed.connect(func(): app.push(app.current_tab, load("res://game/scenes/screens/entry_detail.tscn"), {"entry": entry}))
			_list.add_child(row)
