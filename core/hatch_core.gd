extends Node

## HatchCore — автолоад ядра. Единственная точка входа для игры и экранов.
##
## Запускает координатор, раздаёт сигналы, владеет WebView-переходами и
## push-разрешением. Игра ничего не знает про внутренности — только про этот
## автолоад (HatchCore.open_policy() и т.п.).
##
## Нативные события (конверсия AppsFlyer, тапы пушей, FCM-токены) приходят
## pull-моделью: раз в четверть секунды забираем take_events() у плагинов и
## раздаём по сервисам. Это устойчивее нативных сигналов, которые Godot не
## экспортирует в iOS-шаблонах.

const POLL_INTERVAL := 0.25

var settings: CoreSettings
var storage: CoreStorage
var log: CoreLog
var signals: CoreSignals
var native: NativeBridge
var config_client: CoreConfigClient
var push_router: CorePushRouter
var coordinator: CoreLaunchCoordinator
var push_flow: CorePushPermission

var _web_opened := false
var _last_web_url := ""
var _web_open_requested_msec := 0
var _permission_pending := false
var _pending_web_url := ""
var _poll_accum := 0.0
var _last_fcm_token := ""
var _fcm_token_observed := false
var _remote_registered := false
var _sync_inflight := false
var _startup_push_draining := false
var _closing_for_prompt := false

func _init() -> void:
	log = CoreLog.new()
	settings = CoreSettings.new()
	storage = CoreStorage.new(log)
	signals = CoreSignals.new()
	native = NativeBridge.new(log)
	config_client = CoreConfigClient.new(settings, log)
	push_router = CorePushRouter.new(log)
	coordinator = CoreLaunchCoordinator.new(log)
	push_flow = CorePushPermission.new(settings, log)

func _ready() -> void:
	storage.load_state()
	push_flow.storage = storage
	_connect_signals()
	push_router.initialize(storage, native)
	coordinator.initialize(settings, storage, native, config_client, signals)
	coordinator.signals.config_refreshed.connect(_on_config_refreshed)
	get_tree().root.focus_entered.connect(_maybe_prompt_on_resume)
	log.info("core", CoreVersion.label())
	native.set_core_orientation()
	_log_native_plugins()
	storage.clear_pending_push_url()
	# APNs-регистрация не требует разрешения и не показывает диалог. Делаем её
	# сразу, чтобы к моменту permission-экрана APNs и FCM-токен уже были готовы
	# и валидны, а не генерировались после нажатия Allow.
	if native.push_available():
		native.push_register_for_remote()
	_startup_push_draining = true
	_poll_native_events()
	_startup_push_draining = false
	if settings.dev_force_game():
		log.warn("core", "endpoint is a stub — starting game without config flow")
		call_deferred("_start_dev_game")
		return
	coordinator.run()

func _start_dev_game() -> void:
	_on_finished_game()

func _process(delta: float) -> void:
	_poll_accum += delta
	if _poll_accum >= POLL_INTERVAL:
		_poll_accum = 0.0
		_poll_native_events()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_maybe_prompt_on_resume()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()

## Системная кнопка «Назад» на Android. WebView (даже закрытый по правилам
## web-режима) получает приоритет; без WebView приложение закрывается как обычно.
func _handle_back() -> void:
	if native.webview_is_open():
		if native.webview_can_go_back():
			native.webview_go_back()
		elif not _web_opened:
			native.webview_close()
			native.set_game_orientation()
		return
	get_tree().quit()

## Кулдаун мог истечь, пока приложение было в фоне. При возврате показываем
## экран разрешений, даже если WebView уже открыт.
func _maybe_prompt_on_resume() -> void:
	if coordinator == null or _permission_pending or coordinator.is_running():
		return
	if not _web_opened:
		return
	if _last_web_url.is_empty():
		_last_web_url = storage.get_cached_url()
	if coordinator.prompt_push_permission() != "web":
		return
	log.info("push", "prompt due on resume — closing webview")
	if not _last_web_url.is_empty():
		storage.set_cached_url(_last_web_url, storage.get_cached_expires())
	_web_opened = false
	_closing_for_prompt = true
	native.webview_set_locked(false)
	native.webview_close()
	native.set_core_orientation()

# ── Публичный API для игры ────────────────────────────────────────────────────

## Открыть URL во встроенном WebView (кнопки политики/помощи, внешние ссылки).
## locked=true — основной web-контент: закрыть его нельзя.
func open_in_webview(url: String, locked: bool = false, white_background: bool = false) -> void:
	if url.is_empty():
		return
	native.set_core_orientation()
	_last_web_url = url
	_web_open_requested_msec = Time.get_ticks_msec()
	var should_lock := locked or _web_opened
	if native.webview_available():
		# appid/appname добавляются только при включённом переключателе;
		# по умолчанию — стандартный User-Agent WKWebView.
		native.webview_set_user_agent(settings.webview_user_agent_suffix())
		native.webview_set_locked(should_lock)
		native.webview_set_white_background(white_background)
		native.webview_open(url)
	else:
		OS.shell_open(url)

func open_policy() -> void:
	open_in_webview(settings.URL_PRIVACY_POLICY, false, true)

func open_help() -> void:
	open_in_webview(settings.URL_HELP, false, true)

func close_webview() -> void:
	# Основной web-режим не закрывается: игра под ним не должна открыться.
	if _web_opened:
		log.warn("core", "webview is locked in web mode")
		return
	native.webview_close()
	native.set_game_orientation()

## Вызов метода игрового нативного плагина. Нет плагина — null.
func call_native(plugin_name: String, method: String, args: Array = []) -> Variant:
	return native.call_native(plugin_name, method, args)

# ── Внутреннее ────────────────────────────────────────────────────────────────

func _connect_signals() -> void:
	config_client.name = "ConfigClient"
	add_child(config_client)
	signals.no_internet.connect(native.set_core_orientation)
	coordinator.finished_web.connect(_on_finished_web)
	coordinator.finished_game.connect(_on_finished_game)
	coordinator.push_permission_needed.connect(_on_push_permission_needed)
	push_router.push_tapped.connect(_on_push_tapped)

func _log_native_plugins() -> void:
	var names: Array[String] = []
	for plugin_name in ["HatchAppsFlyer", "HatchWebView", "HatchPush", "HatchFCM", "HatchPlatform", "HatchMedia"]:
		if Engine.has_singleton(plugin_name):
			names.append(plugin_name)
	log.info("core", "native plugins: " + (", ".join(names) if not names.is_empty() else "none"))

# ── Опрос нативных событий ────────────────────────────────────────────────────

func _poll_native_events() -> void:
	if native.appsflyer_available():
		for event in native.appsflyer_take_events():
			if not (event is Dictionary):
				continue
			match String(event.get("type", "")):
				"conversion":
					if event.get("data") is Dictionary:
						coordinator.apply_conversion_data(event["data"])
				"deeplink":
					if event.get("data") is Dictionary:
						coordinator.apply_deeplink_data(event["data"])

	if native.push_available():
		for event in native.push_take_events():
			if not (event is Dictionary):
				continue
			match String(event.get("type", "")):
				"tap":
					push_router.apply_events([event])
				"permission":
					push_system_result(String(event.get("granted", "0")) == "1")
				"apns":
					log.info("push", "APNs token received")
					_sync_after_apns()
		# APNs-регистрацию обновляем после того, как система подтвердила
		# разрешение. Ранний вызов до permission может сбить доставку.
		if not _remote_registered and CorePushPermission.system_grants(native.push_get_authorization_status()):
			_remote_registered = true
			native.push_register_for_remote()

	if native.fcm_available():
		for event in native.fcm_take_events():
			if not (event is Dictionary):
				continue
			if String(event.get("type", "")) == "token":
				_on_fcm_token_refresh(String(event.get("token", "")))
		var token := native.fcm_get_token()
		if not token.is_empty():
			if not _fcm_token_observed:
				_fcm_token_observed = true
				_last_fcm_token = token
				storage.set_value("push_token", token)
				log.info_secret("fcm", "token available", token)
				native.push_reclaim_delegate()
				# Токен уже есть в SDK, но событие могло быть пропущено до
				# установки observer — обязательно синхронизируем его с backend.
				_sync_token_background()
			elif token != _last_fcm_token:
				_on_fcm_token_refresh(token)

	for plugin_name in ["HatchMedia", "HatchPlatform"]:
		if not native.plugin_available(plugin_name):
			continue
		for event in native.plugin_take_events(plugin_name):
			if event is Dictionary:
				signals.native_event.emit(plugin_name, event)

	# Закрытие WebView, открытого игрой: возвращаем фиксированную ориентацию.
	# В web-режиме закрытие обрабатывается ниже (переоткрытие).
	for event in native.webview_take_events():
		if not (event is Dictionary) or String(event.get("type", "")) != "closed":
			continue
		if _closing_for_prompt:
			_closing_for_prompt = false
		elif not _web_opened:
			native.set_game_orientation()

	# В web-режиме WebView нельзя закрыть: если он всё же пропал (системный
	# жест, вызов close), открываем его заново. Фантик при этом не показываем.
	if _web_opened:
		var since_open := Time.get_ticks_msec() - _web_open_requested_msec
		if not native.webview_available():
			_web_opened = false
			signals.webview_closed.emit()
		elif not native.webview_is_open() and since_open > 1000:
			if _last_web_url.is_empty():
				_web_opened = false
				signals.webview_closed.emit()
			else:
				log.warn("core", "webview closed unexpectedly — reopening")
				open_in_webview(_last_web_url, true)

func _on_finished_web(url: String) -> void:
	if url.is_empty():
		log.warn("core", "empty web url — game fallback")
		_on_finished_game()
		return
	log.info("core", "opening web: " + _short(url))
	_web_opened = true
	native.set_core_orientation()
	# После удачного config привязываем push token, даже если он пришёл раньше.
	_sync_token_background()
	# Решение принято — реально открываем нативный WebView. Раньше сигнал
	# только скрывал экраны, поэтому после пуш-экрана показывался фантик.
	open_in_webview(url, true)
	signals.open_web.emit(url)

func _on_finished_game() -> void:
	log.info("core", "opening game")
	native.set_game_orientation()
	# Если пришёл новый токен — отправляем его серверу. Тот же токен повторно не шлём.
	_sync_token_background()
	signals.open_game.emit()

## Свежая атрибуция пришла позже первого config: обновляем уже открытый URL.
func _on_config_refreshed(url: String) -> void:
	log.info("core", "config refreshed: " + _short(url))
	if _permission_pending:
		# Экран разрешений ещё ждёт ответа; _finish_push_request возьмёт URL из кэша.
		return
	if _web_opened:
		_last_web_url = url
		_web_open_requested_msec = Time.get_ticks_msec()
		native.webview_load_url(url)
		return
	# Поздний Non-organic после первого config: сначала показываем кастомный
	# экран разрешений, как в обычном web-флоу, и только потом WebView.
	if coordinator.prompt_push_permission() == "web":
		log.info("push", "waiting for permission before refreshed web url")
		return
	_on_finished_web(url)

func _on_push_permission_needed() -> void:
	log.info("push", "request screen shown")
	_permission_pending = true
	native.set_core_orientation()
	storage.set_last_prompt_timestamp(int(Time.get_unix_time_from_system()))
	signals.show_push_request.emit()

func _on_push_tapped(url: String, message_id: String, seq: int) -> void:
	log.info("push", "tap url=" + _short(url))
	signals.push_tap_url.emit(url, message_id, seq)
	_report_interaction(message_id)
	if _startup_push_draining:
		# pending уже записан push_router; coordinator.run откроет его первым.
		return
	# Экран пуш-разрешения уже показан: запоминаем ссылку и откроем её после
	# ответа пользователя, иначе Skip/Allow мог бы открыть config-URL.
	if _permission_pending:
		storage.clear_pending_push_url()
		_pending_web_url = url
		log.info("push", "tap stored until permission flow completes")
		return
	# Приложение уже работает — открываем/заменяем содержимое WebView сразу.
	if _web_opened:
		storage.clear_pending_push_url()
		_last_web_url = url
		_web_open_requested_msec = Time.get_ticks_msec()
		native.webview_load_url(url)
		return
	storage.set_launch_mode("webview")
	# Координатор ещё работает — оставляем pending, он проверит его после
	# текущего await и откроет именно ссылку из пуша.
	if coordinator.is_running():
		return
	storage.clear_pending_push_url()
	_on_finished_web(url)

# ── Push-разрешение: действия экрана ──────────────────────────────────────────

## Кнопка «Разрешить» на кастомном экране.
func push_request_allow() -> void:
	var status := native.push_get_authorization_status()
	var action := push_flow.on_allow(status)
	if action == "open_settings":
		native.push_open_settings()
		return
	if native.push_available():
		# Результат придёт событием permission из опроса событий.
		native.push_request_permission()
	else:
		# Без нативного моста (редактор): считаем, что пользователь согласился.
		push_flow.on_system_granted()
		_finish_push_request()

## Кнопка «Skip» на кастомном экране.
func push_request_skip() -> void:
	push_flow.on_skip()
	_finish_push_request()

## Системный запрос завершился (приходит из опроса событий).
func push_system_result(granted: bool) -> void:
	if granted:
		push_flow.on_system_granted()
		_remote_registered = true
		native.push_register_for_remote()
		native.push_reclaim_delegate()
	else:
		push_flow.on_system_denied()
	_finish_push_request()

func _finish_push_request() -> void:
	_permission_pending = false
	# После Allow даём FCM время выдать токен и сразу отправляем его на
	# backend: иначе первый тестовый пуш может уйти на ещё неизвестный токен.
	var fresh_url := ""
	if _remote_registered and native.fcm_available():
		# APNs регистрация асинхронная: не отправляем кэшированный FCM-токен
		# до привязки APNs, иначе сервер сохранит нерабочий токен.
		for attempt in 8:
			if not native.push_get_apns_token().is_empty():
				break
			await get_tree().create_timer(0.25).timeout
		if not native.push_get_apns_token().is_empty():
			await get_tree().create_timer(0.5).timeout
		for attempt in 20:
			if not native.fcm_get_token().is_empty():
				break
			await get_tree().create_timer(0.5).timeout
		fresh_url = await _sync_token_background()
	# Ссылка из пуша важнее сохранённого config-URL: пользователь пришёл
	# именно по ней, и Skip/Allow не должны её подменять.
	var url := _pending_web_url
	_pending_web_url = ""
	if url.is_empty():
		url = fresh_url
	if url.is_empty():
		# Ссылка из config до показа пуш-экрана/системного диалога могла
		# устареть — получаем свежую прямо перед открытием WebView.
		url = await coordinator.refresh_web_url()
	if url.is_empty():
		url = storage.get_cached_url()
	if url.is_empty():
		url = _last_web_url
	if url.is_empty():
		log.warn("push", "no web url after permission flow — game fallback")
		_on_finished_game()
		return
	_on_finished_web(url)

# ── Backend sync ──────────────────────────────────────────────────────────────

func _known_push_token() -> String:
	var token := native.fcm_get_token()
	if token.is_empty():
		token = String(storage.get_value("push_token", ""))
	return token

## APNs-токен приходит асинхронно после разрешения. Firebase привязывает его
## к FCM-токену и может перевыпустить токен — синхронизируем после привязки.
func _sync_after_apns() -> void:
	await get_tree().create_timer(0.75).timeout
	for attempt in 6:
		if not native.fcm_get_token().is_empty():
			break
		await get_tree().create_timer(0.5).timeout
	await _sync_token_background()

func _sync_token_background() -> String:
	if _sync_inflight:
		return ""
	var token := _known_push_token()
	if not storage.needs_push_token_sync(token):
		return ""
	_sync_inflight = true
	# Сервер привязывает push_token к af_id. На первой установке AppsFlyer UID
	# может появиться позже FCM-токена — без него pnsynd потом отвечает 404.
	var af_id := native.appsflyer_get_uid()
	if af_id.is_empty():
		for attempt in 20:
			await get_tree().create_timer(0.5).timeout
			af_id = native.appsflyer_get_uid()
			if not af_id.is_empty():
				break
	if af_id.is_empty():
		_sync_inflight = false
		log.warn("push", "token sync skipped: af_id not ready")
		return ""
	# Синк отправляем только при смене токена. Отказ сервера тоже считаем
	# отправкой, чтобы не повторять одинаковый запрос бесконечно.
	log.info("push", "token changed — background sync")
	var response := await coordinator.refresh_web_url_result()
	_sync_inflight = false
	var outcome := int(response.get("result", CoreConfigClient.Result.NETWORK_ERROR))
	var url := String(response.get("url", ""))
	if not url.is_empty():
		storage.set_synced_push_token(token)
	elif outcome == CoreConfigClient.Result.REFUSED:
		storage.set_synced_push_token(token)
		log.info("push", "token sync refused — token marked sent")
	else:
		log.warn("push", "token sync failed (network)")
	# Токен мог смениться, пока шёл запрос — отправим новый отдельно.
	var current := _known_push_token()
	if current != token and storage.needs_push_token_sync(current):
		call_deferred("_sync_token_background")
	return url

func _on_fcm_token_refresh(token: String) -> void:
	if token.is_empty() or token == _last_fcm_token:
		return
	_last_fcm_token = token
	_fcm_token_observed = true
	storage.set_value("push_token", token)
	log.info_secret("fcm", "token refreshed", token)
	native.push_reclaim_delegate()
	_sync_token_background()

func _report_interaction(message_id: String) -> void:
	if message_id.is_empty():
		return
	if storage.get_interaction_reported_ids().has(message_id):
		return
	storage.mark_interaction_reported(message_id)
	config_client.report_interaction(message_id, native.appsflyer_get_uid())

func _short(url: String) -> String:
	if url.length() <= 48:
		return url
	return url.substr(0, 48) + "…"
