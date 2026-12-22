extends RefCounted
class_name NativeBridge

## Обёртка над нативными синглтонами iOS-плагинов (Engine.get_singleton).
## Если плагина нет (редактор, симулятор без сборки), методы деградируют мягко:
## возвращают fallback, ошибки пишутся в лог, падений нет.
##
## События нативных колбэков (конверсия AppsFlyer, тапы пушей, токен FCM)
## забираются опросом: take_events() каждого плагина возвращает JSON-массив.
## Причина pull-модели: ABI нативных сигналов Godot не экспортируется в
## iOS-шаблонах, а метод take_events() — обычный bound-метод.

var log: CoreLog

func _init(logger: CoreLog = null) -> void:
	log = logger if logger != null else CoreLog.new()

func _singleton(plugin_name: String) -> Object:
	if Engine.has_singleton(plugin_name):
		return Engine.get_singleton(plugin_name)
	return null

func _try_call(plugin_name: String, method: String, args: Array = []) -> bool:
	var singleton := _singleton(plugin_name)
	if singleton == null:
		return false
	if not singleton.has_method(method):
		log.warn("bridge", plugin_name + "." + method + " not found")
		return false
	singleton.callv(method, args)
	return true

func _take_events(plugin_name: String) -> Array:
	var singleton := _singleton(plugin_name)
	if singleton == null or not singleton.has_method("take_events"):
		return []
	var raw := String(singleton.call("take_events"))
	if raw.is_empty():
		return []
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Array:
		return parsed
	log.warn("bridge", plugin_name + ".take_events: bad payload")
	return []

# ── Универсальный мост (игровые плагины) ──────────────────────────────────────

func plugin_available(plugin_name: String) -> bool:
	return _singleton(plugin_name) != null

func call_native(plugin_name: String, method: String, args: Array = []) -> Variant:
	var singleton := _singleton(plugin_name)
	if singleton == null or not singleton.has_method(method):
		return null
	return singleton.callv(method, args)

func plugin_take_events(plugin_name: String) -> Array:
	return _take_events(plugin_name)

# ── AppsFlyer ─────────────────────────────────────────────────────────────────

func appsflyer_available() -> bool:
	return _singleton("HatchAppsFlyer") != null

func appsflyer_start(dev_key: String, apple_app_id: String, timeout_seconds: float) -> void:
	_try_call("HatchAppsFlyer", "start", [dev_key, apple_app_id, timeout_seconds])

## Активно проверить финальную attribution через AppsFlyer GCD.
func appsflyer_request_conversion_data() -> void:
	_try_call("HatchAppsFlyer", "request_conversion_data")

func appsflyer_get_uid() -> String:
	var singleton := _singleton("HatchAppsFlyer")
	if singleton == null or not singleton.has_method("get_appsflyer_uid"):
		return ""
	return String(singleton.call("get_appsflyer_uid"))

func appsflyer_take_events() -> Array:
	return _take_events("HatchAppsFlyer")

## Данные конверсии, сохранённые нативной частью (фолбэк при позднем GCD).
func get_appsflyer_conversion_data() -> Dictionary:
	var singleton := _singleton("HatchAppsFlyer")
	if singleton == null or not singleton.has_method("get_conversion_data"):
		return {}
	var raw := String(singleton.call("get_conversion_data"))
	if raw.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	return {}

# ── WebView ───────────────────────────────────────────────────────────────────

func webview_available() -> bool:
	return _singleton("HatchWebView") != null

func webview_open(url: String) -> bool:
	return _try_call("HatchWebView", "open", [url])

func webview_close() -> void:
	_try_call("HatchWebView", "close")

func webview_load_url(url: String) -> void:
	_try_call("HatchWebView", "load_url", [url])

func webview_is_open() -> bool:
	var singleton := _singleton("HatchWebView")
	if singleton == null or not singleton.has_method("is_open"):
		return false
	return bool(singleton.call("is_open"))

func webview_set_user_agent(user_agent: String) -> void:
	_try_call("HatchWebView", "set_user_agent", [user_agent])

## Блокировка WebView: в web-режиме его нельзя закрыть (нет кнопки и свайпа).
func webview_set_locked(locked: bool) -> void:
	_try_call("HatchWebView", "set_locked", [locked])

## Белый фон для страниц со светлым контентом (например, политика).
func webview_set_white_background(white: bool) -> void:
	_try_call("HatchWebView", "set_white_background", [white])

func webview_take_events() -> Array:
	return _take_events("HatchWebView")

# ── Push / уведомления ────────────────────────────────────────────────────────

func push_available() -> bool:
	return _singleton("HatchPush") != null

func push_request_permission() -> void:
	_try_call("HatchPush", "request_permission")

func push_get_authorization_status() -> int:
	var singleton := _singleton("HatchPush")
	if singleton == null or not singleton.has_method("get_authorization_status"):
		return -1
	return int(singleton.call("get_authorization_status"))

func push_open_settings() -> void:
	_try_call("HatchPush", "open_settings")

func push_register_for_remote() -> void:
	_try_call("HatchPush", "register_for_remote_notifications")

## Вернуть HatchPush роль UNUserNotificationCenter delegate после Firebase.
func push_reclaim_delegate() -> void:
	_try_call("HatchPush", "reclaim_notification_delegate")

func push_get_apns_token() -> String:
	var singleton := _singleton("HatchPush")
	if singleton == null or not singleton.has_method("get_apns_token"):
		return ""
	return String(singleton.call("get_apns_token"))

func push_show_local_notification(title: String, body: String, data_json: String) -> void:
	_try_call("HatchPush", "show_local_notification", [title, body, data_json])

func push_take_events() -> Array:
	return _take_events("HatchPush")

# ── FCM (свой мост поверх Firebase Messaging) ─────────────────────────────────

func fcm_available() -> bool:
	return _singleton("HatchFCM") != null

func fcm_get_token() -> String:
	var singleton := _singleton("HatchFCM")
	if singleton == null or not singleton.has_method("get_fcm_token"):
		return ""
	return String(singleton.call("get_fcm_token"))

func fcm_get_project_id() -> String:
	var singleton := _singleton("HatchFCM")
	if singleton == null or not singleton.has_method("get_firebase_project_id"):
		return ""
	return String(singleton.call("get_firebase_project_id"))

func fcm_is_ready() -> bool:
	var singleton := _singleton("HatchFCM")
	if singleton == null or not singleton.has_method("is_ready"):
		return false
	return bool(singleton.call("is_ready"))

func fcm_take_events() -> Array:
	return _take_events("HatchFCM")

# ── Firebase (addon GodotFirebase, опционально) ───────────────────────────────

func firebase_addon_available() -> bool:
	return _singleton("Firebase") != null

# ── Ориентация экрана ─────────────────────────────────────────────────────────

## Экраны кора и WebView: следуют сенсору, даже если системный автоповорот
## выключен (на iOS принудительный поворот делает HatchOrientation).
func set_core_orientation() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
	_try_call("HatchOrientation", "sensor", [true])

## Экран игры: фиксированная ориентация из CoreSettings.GAME_ORIENTATION.
func set_game_orientation() -> void:
	DisplayServer.screen_set_orientation(CoreSettings.GAME_ORIENTATION)
	_try_call("HatchOrientation", "sensor", [false])
