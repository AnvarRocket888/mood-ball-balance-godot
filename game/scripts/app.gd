class_name GameApp
extends Control

signal day_changed

## Корень игры: состояние, 4 вкладки, навигация, диалоги.
## Кор вызывает только этот узел; нативные синглтоны — через HatchCore.

const TAB_SCENES := [
	"res://game/scenes/tabs/now.tscn",
	"res://game/scenes/tabs/wave.tscn",
	"res://game/scenes/tabs/retrospective.tscn",
	"res://game/scenes/tabs/cosmos.tscn",
]

var store: MoodStore
var feedback: FeedbackService
var media: MediaService
var tabs: Array[TabView] = []
var current_tab := 0
var play: PlayScreen
var menu: SwingMenu
var shop: SwingShopScreen
var runs: SwingRunsScreen
var history: SwingHistoryScreen
var lucky: LuckyDropScreen

var _root_background: ColorRect
var _layout: VBoxContainer
var _bar: AppTabBar
var _dialog: AppDialog
var _toast_layer: Control
var _day_key := ""
var _bar_guard := false


func _ready() -> void:
	if _layout != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = AppTheme.build()

	_root_background = ColorRect.new()
	_root_background.color = AppColors.BACKGROUND
	_root_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root_background)

	_layout = VBoxContainer.new()
	_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout.add_theme_constant_override("separation", 0)
	add_child(_layout)

	var host := Control.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_apply_safe_area(_layout)
	_layout.add_child(host)

	_bar = load("res://game/scenes/components/tab_bar.tscn").instantiate()
	_bar.setup(
		["Play", AppStrings.TAB_NOW, AppStrings.TAB_WAVE, AppStrings.TAB_RETROSPECTIVE, AppStrings.TAB_COSMOS],
		[Icons.PLAY_FILL, Icons.CIRCLE_FILL, Icons.WAVEFORM_PATH, Icons.CALENDAR, Icons.SPARKLES],
	)
	_bar.tab_selected.connect(_on_tab_bar)
	_layout.add_child(_bar)

	store = MoodStore.new()
	store.name = "MoodStore"
	add_child(store)
	store.load()
	_migrate_legacy()
	_day_key = DateUtils.day_key(Time.get_datetime_dict_from_system())
	if DemoMode.ENABLED:
		DemoDataService.seed(store)

	feedback = FeedbackService.new()
	feedback.name = "Feedback"
	feedback.store = store
	add_child(feedback)

	media = MediaService.new()
	media.name = "Media"
	add_child(media)
	var core := _core()
	if core != null:
		core.signals.native_event.connect(media.on_native_event)

	for i in TAB_SCENES.size():
		var view := TabView.new()
		view.name = "Tab%d" % i
		host.add_child(view)
		view.setup(self, load(TAB_SCENES[i]))
		view.visible = i == 0
		tabs.append(view)

	play = load("res://game/scenes/screens/play.tscn").instantiate()
	play.name = "Play"
	add_child(play)
	play.setup(self)
	play.journal_requested.connect(func(): _show_journal(0))
	play.menu_requested.connect(_show_menu)

	menu = load("res://game/scenes/screens/swing_menu.tscn").instantiate()
	menu.name = "Menu"
	add_child(menu)
	menu.setup(self)
	menu.play_requested.connect(_show_game)
	menu.shop_requested.connect(_show_shop)
	menu.lucky_requested.connect(_show_lucky)
	menu.runs_requested.connect(_show_runs)
	menu.history_requested.connect(_show_history)
	menu.journal_requested.connect(func(): _show_journal(0))
	menu.policy_requested.connect(_open_policy)
	menu.support_requested.connect(_open_support)

	shop = load("res://game/scenes/screens/swing_shop_screen.tscn").instantiate()
	shop.name = "Shop"
	add_child(shop)
	shop.setup(self)
	shop.back_requested.connect(_show_menu)

	lucky = load("res://game/scenes/screens/lucky_drop_screen.tscn").instantiate()
	lucky.name = "Lucky"
	add_child(lucky)
	lucky.setup(self)
	lucky.back_requested.connect(_show_menu)

	runs = load("res://game/scenes/screens/swing_runs_screen.tscn").instantiate()
	runs.name = "Runs"
	add_child(runs)
	runs.setup(self)
	runs.back_requested.connect(_show_menu)

	history = load("res://game/scenes/screens/swing_history_screen.tscn").instantiate()
	history.name = "History"
	add_child(history)
	history.setup(self)
	history.back_requested.connect(_show_menu)

	_show_menu()

	_toast_layer = Control.new()
	_toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_layer)

	_dialog = load("res://game/scenes/components/app_dialog.tscn").instantiate()
	add_child(_dialog)


func _process(_delta: float) -> void:
	var key := DateUtils.day_key(Time.get_datetime_dict_from_system())
	if key != _day_key:
		_day_key = key
		day_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_refresh_day()


func _refresh_day() -> void:
	_day_key = DateUtils.day_key(Time.get_datetime_dict_from_system())
	day_changed.emit()


func _apply_safe_area(layout: Control) -> void:
	var area := safe_area()
	var screen_width := maxf(1.0, float(DisplayServer.screen_get_size().x))
	var factor := 1080.0 / screen_width
	layout.offset_top = maxf(float(area.top) * factor, UiScale.px(12))
	layout.offset_bottom = -maxf(float(area.bottom) * factor, UiScale.px(8))
	layout.offset_left = float(area.left) * factor
	layout.offset_right = -float(area.right) * factor


func tab_count() -> int:
	return tabs.size()


func _hide_game_screens() -> void:
	menu.visible = false
	shop.visible = false
	lucky.visible = false
	runs.visible = false
	history.visible = false
	play.show_screen(false)
	play.set_paused(true)


func _open_policy() -> void:
	var core := _core()
	if core != null and core.has_method("open_policy"):
		core.call("open_policy")
	else:
		OS.shell_open("https://mood-ball-balance.com/privacy-policy.html")


func _open_support() -> void:
	var core := _core()
	if core != null and core.has_method("open_help"):
		core.call("open_help")
	else:
		OS.shell_open("https://mood-ball-balance.com/support.html")


func _show_menu() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	menu.visible = true
	menu.refresh()


func _show_game() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	play.show_screen(true)
	play.set_paused(false)
	play.start_game()


func _show_shop() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	shop.visible = true
	shop.refresh()


func _show_lucky() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	lucky.visible = true
	lucky.prepare()


func _show_runs() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	runs.visible = true
	runs.refresh()


func _show_history() -> void:
	_hide_game_screens()
	_root_background.visible = false
	_layout.visible = false
	history.visible = true
	history.refresh()


func _show_play() -> void:
	_show_game()


func _show_journal(index: int) -> void:
	if index < 0 or index >= tabs.size():
		return
	_hide_game_screens()
	_root_background.visible = true
	_layout.visible = true
	_set_journal_tab(index)
	_select_bar(index + 1)


func _set_journal_tab(index: int) -> void:
	current_tab = index
	for i in tabs.size():
		tabs[i].visible = i == index


func _on_tab_bar(index: int) -> void:
	if _bar_guard:
		return
	if index == 0:
		_show_menu()
	else:
		_show_journal(index - 1)


func _select_bar(index: int) -> void:
	if _bar == null:
		return
	_bar_guard = true
	_bar.select(index)
	_bar_guard = false


func set_tab(index: int) -> void:
	_show_journal(index)


func push(tab_index: int, scene: PackedScene, params: Dictionary = {}) -> Control:
	if tab_index < 0 or tab_index >= tabs.size():
		return null
	set_tab(tab_index)
	return tabs[tab_index].push(scene, params)


func pop(tab_index: int) -> void:
	if tab_index >= 0 and tab_index < tabs.size():
		tabs[tab_index].pop()


func toast(text: String) -> void:
	if _toast_layer == null:
		return
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	label.position.y = -UiScale.px(80)
	label.custom_minimum_size = Vector2(UiScale.px(320), 0)
	_toast_layer.add_child(label)
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(label.queue_free)


func confirm(title: String, message: String, confirm_text: String, on_confirm: Callable, destructive := false) -> void:
	if _dialog == null:
		return
	_dialog.confirm(title, message, confirm_text, on_confirm, destructive)


func _migrate_legacy() -> void:
	if LegacyMigration.is_done(store):
		return
	var core := _core()
	if core == null:
		return
	var raw_text = core.call_native("HatchPlatform", "read_flutter_prefs", [])
	if not (raw_text is String):
		return
	var text := str(raw_text).strip_edges()
	if text.is_empty() or text == "{}":
		return
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		_write_legacy_dump(text)
		LegacyMigration.mark_done(store)
		return
	var result := LegacyMigration.migrate(json.data, store)
	var result_errors: Array = result.get("errors", []) if result is Dictionary else ["migration returned no result"]
	if not result_errors.is_empty():
		_write_legacy_dump(text)
	store.save()
	LegacyMigration.mark_done(store)


func _write_legacy_dump(raw: String) -> void:
	var file := FileAccess.open("user://legacy_flutter_backup.json", FileAccess.WRITE)
	if file != null:
		file.store_string(raw)
		file.close()


func _core() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return loop.root.get_node_or_null("HatchCore")
	return null


func clipboard_set(text: String) -> void:
	var core := _core()
	if core != null and core.has_method("call_native"):
		core.call_native("HatchPlatform", "set_clipboard", [text])


func clipboard_get() -> String:
	var core := _core()
	if core != null and core.has_method("call_native"):
		var value = core.call_native("HatchPlatform", "get_clipboard", [])
		return "" if value == null else str(value)
	return ""


func safe_area() -> Dictionary:
	var rect := DisplayServer.get_display_safe_area()
	if rect.size.x == 0 and rect.size.y == 0:
		var core := _core()
		if core != null and core.has_method("call_native"):
			var raw = core.call_native("HatchPlatform", "safe_area_insets", [])
			if raw is String:
				var parsed: Variant = JSON.parse_string(str(raw))
				if parsed is Dictionary:
					return parsed
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var screen := DisplayServer.screen_get_size()
	return {
		"top": float(rect.position.y),
		"left": float(rect.position.x),
		"right": float(screen.x - rect.end.x),
		"bottom": float(screen.y - rect.end.y),
	}
