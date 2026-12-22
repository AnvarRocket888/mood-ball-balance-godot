extends RefCounted
class_name CoreLaunchCoordinator

## Единый координатор решения «web / game».
##
## Никакой колбэк не открывает WebView сам по себе — все дороги ведут сюда.
## Последовательность:
##   1. push fast-path (cold start из уведомления);
##   2. проверка сети → экран «Нет интернета» без повторов (режим не сохраняем;
##      после появления сети пользователь перезапускает приложение);
##   3. полная цепочка: AppsFlyer (свежая GCD) + Firebase → config.php;
##      сохранённый game-режим не пропускает запрос — сервер решает заново;
##   4. решение: SUCCESS → webview (+кэш url/expires), REFUSED → game (сохраняем),
##      ошибка сети → последний успешный url; кэша нет → экран «Нет интернета».

signal finished_web(url: String)
signal finished_game
signal push_permission_needed

## Решение по результату config-запроса (чистая функция decide()).
enum Decision { OPEN_WEB, OPEN_GAME, USE_CACHE, RETRY }

var settings: CoreSettings
var storage: CoreStorage
var native: NativeBridge
var log: CoreLog
var signals: CoreSignals

var config_client: CoreConfigClient

var _conversion: Dictionary = {}
var _deeplink: Dictionary = {}
## true — conversion data пришла в этом запуске от AppsFlyer (а не из storage).
var _conversion_fresh := false
var _attribution_started := false
var _running := false
var _config_requested := false
var _config_used_fresh := false
var _config_inflight := false
var _conversion_refresh_started := false
var _config_conversion_status := ""
var _transient_retries := 0
var _decision_generation := 0
## Payload последнего успешного config.php: повторный запрос за fresh URL
## должен уходить с теми же данными, что уже дали 200.
var _last_successful_payload: Dictionary = {}

func _init(logger: CoreLog = null) -> void:
	log = logger if logger != null else CoreLog.new()

func initialize(
	settings_: CoreSettings,
	storage_: CoreStorage,
	native_: NativeBridge,
	config_client_: CoreConfigClient,
	signals_: CoreSignals
) -> void:
	settings = settings_
	storage = storage_
	native = native_
	config_client = config_client_
	signals = signals_

func run() -> void:
	if _running:
		return
	_running = true
	await _run_flow()
	_running = false
	# Тап по пушу мог прийти в самом конце цепочки — не теряем его.
	await _check_pending_push()

func is_running() -> bool:
	return _running

## Показывает экран пуш-разрешения, если это допускается правилами.
## Возвращает "web" если экран показан (дальше открытие сделает он), иначе "".
func prompt_push_permission() -> String:
	var status := native.push_get_authorization_status()
	log.info("push", "permission status=%d blocked_until=%d" % [
		status,
		storage.get_push_prompt_blocked_until()
	])
	if CorePushPermission.system_grants(status):
		return ""
	var permission := CorePushPermission.new(settings, log)
	permission.storage = storage
	var decision := permission.should_show()
	if decision["decision"] == CorePushPermission.Decision.SKIP_COOLDOWN:
		return ""
	push_permission_needed.emit()
	return "web"

## Свежий web-URL после ответа на экран разрешений или sync push_token.
## Ссылка из прошлого config могла устареть — WebView отдавал 404.
## Не трогает флаги запуска, поэтому безопасен во время permission-флоу.
func refresh_web_url() -> String:
	var response := await refresh_web_url_result()
	return String(response.get("url", ""))

## То же, что refresh_web_url, но возвращает и результат config-запроса:
## {"url": String, "result": int}. Нужен синку push_token, чтобы отличить
## отказ сервера от сетевой ошибки.
func refresh_web_url_result() -> Dictionary:
	var af_id := native.appsflyer_get_uid()
	if af_id.is_empty():
		for attempt in 20:
			await _wait(0.5)
			af_id = native.appsflyer_get_uid()
			if not af_id.is_empty():
				break
	var push_token := ""
	var project_id := ""
	if native.fcm_available():
		push_token = native.fcm_get_token()
		if push_token.is_empty():
			push_token = String(storage.get_value("push_token", ""))
		project_id = native.fcm_get_project_id()
	var payload: Dictionary
	if _last_successful_payload.is_empty():
		payload = _build_payload(af_id, push_token, project_id)
	else:
		payload = _last_successful_payload.duplicate(true)
		if not af_id.is_empty():
			payload["af_id"] = af_id
		if not push_token.is_empty():
			payload["push_token"] = push_token
		if not project_id.is_empty():
			payload["firebase_project_id"] = project_id
	var result := await config_client.request_config(payload)
	var outcome := int(result["result"])
	if outcome == CoreConfigClient.Result.SUCCESS:
		var url := String(result["url"])
		_last_successful_payload = payload.duplicate(true)
		storage.set_cached_url(url, int(result["expires"]))
		var sent_token := String(payload.get("push_token", ""))
		if not sent_token.is_empty():
			storage.set_synced_push_token(sent_token)
		log.info("config", "refreshed web url")
		return {"url": url, "result": outcome}
	log.info("config", "fresh url failed, result=" + str(outcome))
	return {"url": "", "result": outcome}

# ── Основной флоу ─────────────────────────────────────────────────────────────

func _run_flow() -> void:
	# AppsFlyer запускаем сразу: conversion/UDL должны успеть прийти до config.php.
	_start_attribution()

	if await _check_pending_push():
		return

	# Не делаем отдельный HEAD-прогрев: на первом запуске он часто даёт
	# ложный «нет интернета», хотя config.php уже доступен. Сетевую ошибку
	# обработает сам config-запрос (кэш или экран Retry).
	# Сохранённый game-режим больше не пропускает config.php: гео/правила на
	# сервере могли измениться, поэтому каждый запуск заново получает решение.
	await _init_attribution()
	if await _check_pending_push():
		return

	var request := await _fetch_config()
	# Если conversion data пришла или сменила статус, пока шёл запрос,
	# повторяем config с ней: иначе первый запуск успевает получить
	# «органику» и показать не тот URL.
	if _conversion_changed_since_config():
		log.info("launch", "fresh conversion arrived during config — refreshing")
		request = await _fetch_config()
	if await _check_pending_push():
		return
	_resolve(request)

## Чистое решение по ответу конфига. Не трогает storage и сигналы — покрыто юнит-тестами.
static func decide(result: int, has_cached_url: bool) -> Decision:
	match result:
		CoreConfigClient.Result.SUCCESS:
			return Decision.OPEN_WEB
		CoreConfigClient.Result.REFUSED:
			return Decision.OPEN_GAME
		_:
			# NETWORK_ERROR и BAD_RESPONSE (битый/не-JSON ответ) — это сбой
			# endpoint, а не решение сервера: показываем последний успешный URL.
			return Decision.USE_CACHE if has_cached_url else Decision.RETRY

## В web-режиме ошибка endpoint (включая отрицательный ответ) не должна
## выбрасывать в игру, если есть последний успешный URL.
func _launch_decision(result: int) -> Decision:
	if storage.get_launch_mode() == "game" and result != CoreConfigClient.Result.SUCCESS:
		return Decision.OPEN_GAME
	var decision := decide(result, storage.has_cached_url())
	# В web-режиме при отказе endpoint сохраняем web и показываем кэш.
	if decision == Decision.OPEN_GAME and storage.get_launch_mode() == "webview" and storage.has_cached_url():
		return Decision.USE_CACHE
	return decision

func _is_non_organic() -> bool:
	return is_non_organic(String(_conversion.get("af_status", "")))

static func is_non_organic(af_status: String) -> bool:
	var status := af_status.to_lower()
	return status.contains("non-organic") or status.contains("nonorganic")

## Сервер уже вернул web-URL, но Non-organic атрибуция ещё не пришла.
## Даём ей шанс прийти, иначе на первом запуске мелькает фантик.
static func needs_attribution_grace(result: int, af_status: String, launch_mode: Variant) -> bool:
	if result != CoreConfigClient.Result.SUCCESS:
		return false
	if launch_mode != null:
		return false
	return not is_non_organic(af_status)

## Явная атрибуция (Organic или Non-organic) — сервер сам решает, какую
## ссылку отдать. Без атрибуции web открываем только в уже выбранном
## web-режиме: иначе сервер отдаёт organic-лендинг вместо фантика.
func _web_allowed() -> bool:
	if not String(_conversion.get("af_status", "")).is_empty():
		return true
	return storage.get_launch_mode() == "webview"

func _resolve(request: Dictionary) -> void:
	var generation := ++_decision_generation
	# Первый запуск: короткая стабилизация, чтобы поздний refresh не успел
	# показать push-экран перед фантиком (и наоборот).
	if storage.get_launch_mode() == null:
		await _wait(1.5)
		if generation != _decision_generation:
			return
	var result := int(request["result"])
	# Open-geo + Non-organic install: сервер уже отдал web-URL, но AppsFlyer
	# может прислать Non-organic позже. Ждём, чтобы не показать фантик.
	if needs_attribution_grace(result, String(_conversion.get("af_status", "")), storage.get_launch_mode()):
		log.info("launch", "waiting for late Non-organic attribution")
		await _wait(settings.FIRST_LAUNCH_ATTRIBUTION_GRACE_SECONDS)
		if generation != _decision_generation:
			return
	var decision := _launch_decision(result)
	match decision:
		Decision.OPEN_WEB:
			if not _web_allowed():
				log.warn("launch", "organic landing without Non-organic attribution → game")
				storage.set_launch_mode("game")
				finished_game.emit()
				return
			var url := String(request["url"])
			storage.set_cached_url(url, int(request["expires"]))
			storage.set_launch_mode("webview")
			log.info("launch", "web mode (fresh url)")
			_open_web_or_permission(url)
		Decision.OPEN_GAME:
			storage.set_launch_mode("game")
			log.info("launch", "game mode (server refused)")
			finished_game.emit()
		Decision.USE_CACHE:
			var cached := storage.get_cached_url()
			log.info("launch", "network error, using cached url")
			_open_web_or_permission(cached)
		Decision.RETRY:
			# Первый запрос сразу после старта иногда падает, пока сеть ещё
			# поднимается. Пара коротких повторов убирает ложный «нет интернета».
			while _transient_retries < 2:
				_transient_retries += 1
				log.warn("launch", "network error — retry config %d/2" % _transient_retries)
				await _wait(0.8 if _transient_retries == 1 else 1.5)
				var retry_request := await _fetch_config()
				if decide(int(retry_request["result"]), storage.has_cached_url()) != Decision.RETRY:
					_resolve(retry_request)
					return
			log.info("launch", "network error, no cache → no internet screen")
			signals.no_internet.emit()

func _open_web_or_permission(url: String) -> void:
	var permission := CorePushPermission.new(settings, log)
	permission.storage = storage
	var show := prompt_push_permission()
	if show == "web":
		log.info("launch", "waiting for push permission flow")
		return
	finished_web.emit(url)

# ── Push ──────────────────────────────────────────────────────────────────────

func _check_pending_push() -> bool:
	var url := storage.get_pending_push_url()
	if url.is_empty():
		return false
	storage.clear_pending_push_url()
	storage.set_launch_mode("webview")
	log.info("launch", "push fast-path")
	finished_web.emit(url)
	return true

# ── Атрибуция ─────────────────────────────────────────────────────────────────

func _init_attribution() -> void:
	_log_attribution_state()
	_start_attribution()
	_await_conversion_data(settings.APPSFLYER_CONVERSION_TIMEOUT)

## Запуск AppsFlyer один раз: ранний старт нужен для OneLink/deeplink.
func _start_attribution() -> void:
	if _attribution_started:
		return
	_attribution_started = true
	if native.appsflyer_available():
		native.appsflyer_start(settings.APPSFLYER_DEV_KEY, settings.APP_STORE_ID, settings.APPSFLYER_CONVERSION_TIMEOUT)

func _await_conversion_data(timeout_seconds: float) -> void:
	var elapsed := 0.0
	var step := 0.2
	var next_gcd_request := 0.0
	# Organic может смениться на Non-organic. Помимо callback периодически
	# спрашиваем GCD, чтобы проверить финальный результат, а не ждать вслепую.
	while elapsed < timeout_seconds:
		if _conversion_fresh and _is_non_organic():
			break
		if elapsed >= next_gcd_request and native.appsflyer_available():
			native.appsflyer_request_conversion_data()
			next_gcd_request = elapsed + 1.0
		await _wait(step)
		elapsed += step
	if not _conversion_fresh:
		log.warn("attribution", "conversion data timeout, continuing without fresh data")

func _fetch_config() -> Dictionary:
	_config_requested = true
	_config_used_fresh = _conversion_fresh
	_config_conversion_status = String(_conversion.get("af_status", ""))
	_config_inflight = true
	var af_id := native.appsflyer_get_uid()
	if af_id.is_empty():
		# AppsFlyer UID нужен серверу для привязки push_token. На первой
		# установке он появляется с задержкой.
		for attempt in 20:
			await _wait(0.5)
			af_id = native.appsflyer_get_uid()
			if not af_id.is_empty():
				break
	log.info("attribution", "af_id=" + (af_id if not af_id.is_empty() else "empty"))
	var push_token := ""
	var project_id := ""
	# Firebase на первой установке инициализируется позже, чем стартует кор.
	# Без этого config уходит без push_token, сервер отвечает 404, и первый
	# пуш не приходит. Ждём инициализацию FCM до config.
	var fcm_wait := 0.0
	while fcm_wait < settings.FCM_INIT_WAIT_SECONDS and not native.fcm_available():
		await _wait(0.5)
		fcm_wait += 0.5
	if native.fcm_available():
		await _wait_fcm_token(settings.FCM_TOKEN_WAIT_SECONDS)
		push_token = native.fcm_get_token()
		if push_token.is_empty():
			push_token = String(storage.get_value("push_token", ""))
		project_id = native.fcm_get_project_id()
	log.info("attribution", "af_status=" + String(_conversion.get("af_status", "missing")) + " fresh=" + str(_conversion_fresh))
	var payload := _build_payload(af_id, push_token, project_id)
	log.info("config", "payload fields=" + str(payload.size()) + " fresh_conversion=" + str(_config_used_fresh))
	var result := await config_client.request_config(payload)
	_config_inflight = false
	if int(result.get("result", CoreConfigClient.Result.NETWORK_ERROR)) == CoreConfigClient.Result.SUCCESS:
		_last_successful_payload = payload.duplicate(true)
		if not push_token.is_empty():
			storage.set_synced_push_token(push_token)
	return result

func _build_payload(af_id: String, push_token: String, project_id: String) -> Dictionary:
	# Во время раннего token sync координатор мог ещё не загрузить данные
	# из storage — берём сохранённые, чтобы payload совпадал с запуском.
	var conversion := _conversion if not _conversion.is_empty() else storage.get_conversion_data()
	var deeplink := _deeplink if not _deeplink.is_empty() else storage.get_deeplink_data()
	return CorePayloadBuilder.new(settings, log).build(
		conversion, deeplink, af_id, push_token, project_id
	)

func _wait_fcm_token(timeout_seconds: float) -> void:
	var elapsed := 0.0
	var step := 0.5
	while elapsed < timeout_seconds and native.fcm_get_token().is_empty():
		await _wait(step)
		elapsed += step

## Применяет данные конверсии из нативного моста (вызывается опросом событий).
func apply_conversion_data(payload: Dictionary) -> void:
	if payload.is_empty():
		return
	# Всегда принимаем свежие данные текущего запуска: persisted-копия нужна
	# только как fallback, если AppsFlyer не ответил.
	_conversion = payload.duplicate(true)
	_conversion_fresh = true
	storage.set_conversion_data(_conversion)
	log.info("attribution", "conversion data received (fields=" + str(_conversion.size()) + ")")
	# Если первый config уже ушёл без свежих данных — перезапрашиваем URL,
	# чтобы не остаться на «органике» до перезапуска.
	_maybe_refresh_config()

## Применяет UDL/deeplink данные из нативного моста.
func apply_deeplink_data(payload: Dictionary) -> void:
	_deeplink = payload.duplicate(true)
	storage.set_deeplink_data(_deeplink)
	log.info("attribution", "deeplink data received (fields=" + str(_deeplink.size()) + ")")

## Атрибуция пришла или сменила статус после начала config-запроса.
func _conversion_changed_since_config() -> bool:
	if not _conversion_fresh:
		return false
	return not _config_used_fresh or String(_conversion.get("af_status", "")) != _config_conversion_status

## Перезапрос config, когда свежая атрибуция пришла уже после первого запроса.
func _maybe_refresh_config() -> void:
	if not _config_requested or _config_inflight or _conversion_refresh_started:
		return
	var status := String(_conversion.get("af_status", ""))
	# Если первый запрос уже шёл со свежими данными, но статус изменился
	# (Organic → Non-organic), config нужно перезапросить.
	if _config_used_fresh and status == _config_conversion_status:
		return
	_conversion_refresh_started = true
	_refresh_config_with_fresh_conversion()

func _refresh_config_with_fresh_conversion() -> void:
	_decision_generation += 1
	log.info("launch", "refreshing config with fresh conversion data")
	var request := await _fetch_config()
	match _launch_decision(int(request["result"])):
		Decision.OPEN_WEB:
			# Без атрибуции organic-лендинг на refresh не открываем.
			if not _web_allowed():
				log.warn("launch", "web refresh without attribution → ignore")
				return
			var url := String(request["url"])
			if url == storage.get_cached_url():
				return
			storage.set_cached_url(url, int(request["expires"]))
			storage.set_launch_mode("webview")
			signals.config_refreshed.emit(url)
		Decision.USE_CACHE:
			var cached := storage.get_cached_url()
			if not cached.is_empty():
				_open_web_or_permission(cached)
		Decision.OPEN_GAME:
			storage.set_launch_mode("game")
			finished_game.emit()
		Decision.RETRY:
			storage.set_launch_mode("game")
			finished_game.emit()

## Подтягивает уже сохранённые атрибуционные данные (на случай, если нативная
## часть получила их раньше, чем GDScript подключил сигналы).
func _log_attribution_state() -> void:
	if _conversion.is_empty() and native.appsflyer_available():
		var stored := native.get_appsflyer_conversion_data()
		if not stored.is_empty():
			# Данные из памяти SDK текущего процесса — считаем свежими.
			_conversion = stored
			_conversion_fresh = true
			storage.set_conversion_data(stored)
	if _conversion.is_empty():
		var persisted := storage.get_conversion_data()
		if not persisted.is_empty():
			_conversion = persisted
			# Не помечаем свежими: ждём callback текущего запуска, иначе
			# органика/неорганика из прошлого запуска навсегда залипнет.
	if _deeplink.is_empty():
		var dl_persisted := storage.get_deeplink_data()
		if not dl_persisted.is_empty():
			_deeplink = dl_persisted
	log.info("attribution", "preloaded conversion=" + str(_conversion.size()) + " deeplink=" + str(_deeplink.size()) + " fresh=" + str(_conversion_fresh))

# ── Утилиты ───────────────────────────────────────────────────────────────────

func _wait(seconds: float) -> void:
	if seconds <= 0:
		return
	await Engine.get_main_loop().create_timer(seconds).timeout
