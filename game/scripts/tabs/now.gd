class_name NowTab
extends Control

var app: GameApp

var _pendulum: Pendulum
var _badge: StardustBadge
var _count: Label
var _background: TextureRect


func setup(app_ref: GameApp, _params: Dictionary = {}) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	app.day_changed.connect(_refresh)
	app.store.entries_changed.connect(_refresh)
	app.store.wallet_changed.connect(_refresh)
	app.store.shop_changed.connect(_refresh)
	_refresh()


func _build() -> void:
	_background = TextureRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_background)
	AppTheme.add_shade(self)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(18)))
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(10)))
	margin.add_child(column)

	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, UiScale.px(48))
	column.add_child(bar)
	var title := Label.new()
	title.text = AppStrings.NOW_TITLE
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	bar.add_child(title)
	var badge_host := MarginContainer.new()
	badge_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_host.add_theme_constant_override("margin_right", int(UiScale.px(24)))
	badge_host.add_theme_constant_override("margin_top", int(UiScale.px(4)))
	badge_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(badge_host)
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_END
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_host.add_child(badge_row)
	_badge = load("res://game/scenes/components/stardust_badge.tscn").instantiate()
	badge_row.add_child(_badge)

	var subtitle := Label.new()
	subtitle.text = AppStrings.NOW_SUBTITLE
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	subtitle.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	column.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, UiScale.px(140))
	column.add_child(spacer)
	var pendulum_center := CenterContainer.new()
	pendulum_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(pendulum_center)
	_pendulum = load("res://game/scenes/components/pendulum.tscn").instantiate()
	_pendulum.custom_minimum_size = Vector2(UiScale.px(390), UiScale.px(340))
	_pendulum.committed.connect(_on_committed)
	pendulum_center.add_child(_pendulum)

	_count = Label.new()
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_count.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(_count)
	var bottom_pad := Control.new()
	bottom_pad.custom_minimum_size = Vector2(0, UiScale.px(50))
	column.add_child(bottom_pad)


func _refresh() -> void:
	if app == null:
		return
	var today := app.store.entries_for_day(DateUtils.to_iso(Time.get_datetime_dict_from_system()))
	if _count != null:
		_count.text = AppStrings.NO_CHECK_INS_TODAY if today.is_empty() else AppStrings.check_ins_today(today.size())
	if _badge != null:
		_badge.setup(app.store.stardust_balance)
	if _pendulum != null:
		var aura_id: String = app.store.shop_selected.get("ballAura", ShopCatalog.default_id("ballAura"))
		var string_id: String = app.store.shop_selected.get("stringGlow", ShopCatalog.default_id("stringGlow"))
		var backdrop_id: String = app.store.shop_selected.get("backdrop", ShopCatalog.default_id("backdrop"))
		_pendulum.setup(today, Cosmetics.aura_tint(aura_id), Cosmetics.string_color(string_id))
		_background.texture = load(Cosmetics.backdrop_asset(backdrop_id))


func _on_committed(emotion: String, intensity: float) -> void:
	var entry := MoodEntry.create(emotion, intensity)
	app.store.add_entry(entry)
	app.feedback.logged()
	var overlay = load("res://game/scenes/screens/drop.tscn").instantiate()
	add_child(overlay)
	var today := app.store.entries_for_day(DateUtils.to_iso(Time.get_datetime_dict_from_system()))
	overlay.setup(app, entry, today.size(), app.store.stardust_balance)
	overlay.finished.connect(_on_drop_finished.bind(entry))


func _on_drop_finished(stardust: int, tags: Array, entry: MoodEntry) -> void:
	if stardust > 0:
		app.store.add_stardust(stardust)
	if not tags.is_empty():
		app.store.update_entry(entry.copy_with({"tags": tags}))
