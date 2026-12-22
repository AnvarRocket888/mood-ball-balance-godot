extends Control

## «Фантик» — заглушка вместо реальной игры: тестовый канвас с текстами и
## кнопками. В gray-сборке проверяет, что кор встраивается в игровую сцену;
## в white-сборке работает без кора и SDK.

const RANDOM_LABELS := [
	"Tap me", "Boost", "Turbo", "Spin", "Jump", "Run",
	"Bonus", "Magic", "Boost x2", "Shield", "Rocket", "Coin",
]

@onready var _background: Control = %Background
@onready var _random_layer: Control = %RandomLayer
@onready var _ui: Control = %UI
@onready var _counter_label: Label = %CounterLabel
@onready var _info_label: Label = %InfoLabel
@onready var _settings_panel: Control = %SettingsPanel
@onready var _policy_button: Button = %PolicyButton
@onready var _help_button: Button = %HelpButton
@onready var _close_settings: Button = %CloseSettingsButton
@onready var _settings_button: Button = %SettingsButton

var _counter := 0
var _start_time := 0.0
var _scale := 1.0
var _markers: Array[Dictionary] = []

func _ready() -> void:
	_start_time = Time.get_ticks_msec() / 1000.0
	_spawn_circles()
	_spawn_random_buttons()
	if DisplayServer.has_method("screen_get_dpi"):
		_scale = clampf(DisplayServer.screen_get_dpi() / 160.0, 0.75, 1.75)
	_policy_button.pressed.connect(_open_policy)
	_help_button.pressed.connect(_on_simulate_push)
	_close_settings.pressed.connect(_toggle_settings.bind(false))
	_settings_button.pressed.connect(_toggle_settings.bind(true))
	_settings_panel.hide()

func _process(_delta: float) -> void:
	if _counter_label == null:
		return
	var elapsed := (Time.get_ticks_msec() / 1000.0) - _start_time
	var core := _core()
	var storage: Variant = core.get("storage") if core != null else null
	var mode: Variant = storage.get_launch_mode() if storage != null else null
	var mode_text: String = String(mode) if mode != null else "standalone"
	_counter_label.text = "Taps: %d" % _counter
	_info_label.text = "fake game · %s · %.0fs" % [mode_text, elapsed]
	_info_label.add_theme_font_size_override("font_size", int(14 * _scale))
	_counter_label.add_theme_font_size_override("font_size", int(18 * _scale))
	# Легкий дрейф кругов, чтобы канвас был «живым».
	for marker in _markers:
		var node: Node2D = marker["node"]
		node.rotation += marker["speed"] * _delta

func _spawn_circles() -> void:
	var viewport := get_viewport_rect().size
	for i in 12:
		var circle := _make_circle()
		circle.position = Vector2(randf() * viewport.x, randf() * viewport.y)
		var node := Node2D.new()
		node.add_child(circle)
		_background.add_child(node)
		_markers.append({
			"node": node,
			"speed": randf_range(-0.4, 0.4),
		})

func _make_circle() -> Node2D:
	var drawer := Node2D.new()
	drawer.set_script(preload("res://game/scripts/circle_drawer.gd"))
	var palette: Array[Color] = [Color("#E8B84B"), Color("#E86A5A"), Color("#5B8C46")]
	var core := _core()
	if core != null:
		var settings: Variant = core.get("settings")
		if settings != null:
			palette = [settings.COLOR_GOLD, settings.COLOR_DANGER, Color("#5B8C46")]
	var base: Color = palette[randi() % palette.size()]
	drawer.set("color", Color(base.r, base.g, base.b, randf_range(0.06, 0.18)))
	drawer.set("radius", randf_range(30.0, 90.0))
	return drawer

func _spawn_random_buttons() -> void:
	var viewport := get_viewport_rect().size
	var cols := 4
	var rows := 3
	var cell := Vector2(viewport.x / cols, viewport.y / rows)
	for index in RANDOM_LABELS.size():
		var col := index % cols
		var row := index / cols
		var button := Button.new()
		button.text = RANDOM_LABELS[index]
		button.custom_minimum_size = Vector2(cell.x * 0.62, cell.y * 0.34)
		button.size = button.custom_minimum_size
		var base := Vector2(col * cell.x, row * cell.y)
		var slack := cell - button.size - Vector2(24, 24)
		button.position = base + Vector2(12, 12) + Vector2(randf() * maxf(slack.x, 0.0), randf() * maxf(slack.y, 0.0))
		button.add_theme_font_size_override("font_size", int(randi_range(12, 20) * _scale))
		button.modulate = Color(1, 1, 1, 0.92)
		button.pressed.connect(_on_random_button)
		_random_layer.add_child(button)

func _on_random_button() -> void:
	_counter += 1

func _toggle_settings(visible: bool) -> void:
	_settings_panel.visible = visible
	if visible:
		_close_settings.grab_focus()

func _core() -> Node:
	return get_node_or_null("/root/HatchCore")

func _open_policy() -> void:
	var core := _core()
	if core != null:
		core.call("open_policy")

## «Пуш-тест»: открывает случайный URL во встроенном WebView, как это делает пуш.
func _on_simulate_push() -> void:
	var core := _core()
	if core == null:
		return
	var settings: Variant = core.get("settings")
	var url: String = settings.URL_HELP
	var separator := "&" if url.contains("?") else "?"
	url += separator + "fake_push=" + str(randi() % 1000)
	var core_log: Variant = core.get("log")
	if core_log != null:
		core_log.info("fake_game", "simulated push → " + url)
	core.call("open_in_webview", url, false, true)
