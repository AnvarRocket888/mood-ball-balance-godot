extends Control

## Корневая сцена проекта. Владеет экранами, а всё решение о режиме принимает
## HatchCore (автолоад).
##
## Игра создаётся только при переходе в game-режим. В web-режиме фантика под
## WebView нет вообще — нативный WebView открывается отдельно, поверх пустого
## корня. Web-режим после открытия не закрывается.

const LOADING_SCENE := preload("res://core/screens/loading_screen.tscn")
const NO_INTERNET_SCENE := preload("res://core/screens/no_internet_screen.tscn")
const PUSH_REQUEST_SCENE := preload("res://core/screens/push_request_screen.tscn")

var _loading: Control
var _no_internet: Control
var _push_request: Control
var _game: Control
var _game_scene: PackedScene

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Чёрный фон окна: при повороте не должно быть белой вспышки между кадрами.
	RenderingServer.set_default_clear_color(Color.BLACK)

	# Сцена игры задаётся в core/config/core_settings.gd (GAME_SCENE),
	# чтобы при переносе кора правилось ровно одно место.
	_game_scene = load(CoreSettings.GAME_SCENE)
	if _game_scene == null:
		push_error("HatchCore: не удалось загрузить сцену игры: " + CoreSettings.GAME_SCENE)

	_loading = LOADING_SCENE.instantiate()
	add_child(_loading)

	HatchCore.signals.open_web.connect(_on_open_web)
	HatchCore.signals.open_game.connect(_on_open_game)
	HatchCore.signals.no_internet.connect(_on_no_internet)
	HatchCore.signals.show_push_request.connect(_on_show_push_request)
	HatchCore.signals.internet_retry_requested.connect(_on_retry)
	HatchCore.signals.webview_closed.connect(_on_webview_closed)

func _on_open_web(_url: String) -> void:
	# В web-режиме игра не должна оставаться даже фоном: скрытая сцена
	# продолжает играть музыку и звуки.
	_release_game()
	_hide_push_request()
	_hide_loading()

func _on_open_game() -> void:
	_ensure_game()
	_show_game()

func _on_no_internet() -> void:
	_hide_loading()
	if _no_internet == null:
		_no_internet = NO_INTERNET_SCENE.instantiate()
		add_child(_no_internet)
	_no_internet.show_screen()

func _on_retry() -> void:
	_hide_no_internet()
	_show_loading()
	HatchCore.coordinator.run()

func _on_show_push_request() -> void:
	_release_game()
	_show_loading()
	_push_request = PUSH_REQUEST_SCENE.instantiate()
	add_child(_push_request)

func _on_webview_closed() -> void:
	_ensure_game()
	_show_game()

## Освободить игру перед web-режимом: скрытая сцена продолжает звучать.
func _release_game() -> void:
	if _game == null:
		return
	_game.queue_free()
	_game = null

## Игра инстанцируется лениво: в web-режиме её нет.
func _ensure_game() -> void:
	if _game != null:
		_game.show()
		return
	if _game_scene == null:
		_game_scene = load(CoreSettings.GAME_SCENE)
	if _game_scene == null:
		push_error("HatchCore: не удалось загрузить сцену игры: " + CoreSettings.GAME_SCENE)
		return
	_game = _game_scene.instantiate()
	add_child(_game)

func _hide_push_request() -> void:
	if _push_request != null:
		_push_request.queue_free()
		_push_request = null

func _hide_loading() -> void:
	if _loading != null:
		_loading.hide()

func _show_loading() -> void:
	if _loading != null:
		_loading.show()

func _hide_no_internet() -> void:
	if _no_internet != null:
		_no_internet.hide()

func _show_game() -> void:
	_hide_push_request()
	_hide_loading()
	_hide_no_internet()
	if _game != null:
		_game.show()
