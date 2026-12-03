extends Node
class_name CoreConfigClient

## HTTP-клиент конфига.
## POST /config.php — решение web/game, url и expires.
## PUT  /interaction.php — отчёт об открытии пуша (как во Flutter-эталоне).

enum Result { SUCCESS, REFUSED, NETWORK_ERROR, BAD_RESPONSE }

var settings: CoreSettings
var log: CoreLog

func _init(settings_: CoreSettings = null, logger: CoreLog = null) -> void:
	settings = settings_ if settings_ != null else CoreSettings.new()
	log = logger if logger != null else CoreLog.new()

func config_url() -> String:
	return settings.ENDPOINT_URL + "/config.php"

func interaction_url() -> String:
	return settings.ENDPOINT_URL + "/interaction.php"

## Проверка сети перед стартом цепочки. HEAD на endpoint, фолбэк на apple.com.
func check_network() -> bool:
	if await _head(settings.ENDPOINT_URL):
		return true
	if await _head("https://apple.com"):
		return true
	return false

func _head(url: String) -> bool:
	var request := HTTPRequest.new()
	var timeout := settings.NETWORK_CHECK_TIMEOUT
	request.timeout = timeout + 2.0
	add_child(request)
	var error := request.request(url, ["Cache-Control: no-cache"], HTTPClient.METHOD_HEAD)
	if error != OK:
		request.queue_free()
		return false
	var result: Array = await request.request_completed
	request.queue_free()
	var outcome: int = result[0]
	var code: int = result[1]
	return outcome == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 400

## POST /config.php.
## Возвращает {result, url, expires, body}.
func request_config(payload: Dictionary) -> Dictionary:
	var body := JSON.stringify(payload)
	var request := HTTPRequest.new()
	request.timeout = settings.CONFIG_REQUEST_TIMEOUT
	add_child(request)
	var error := request.request(config_url(), _json_headers(), HTTPClient.METHOD_POST, body)
	if error != OK:
		request.queue_free()
		log.warn("config", "request failed to start: " + str(error))
		return _result(Result.NETWORK_ERROR, "", 0, {})

	log.info_secret("config", "push_token", String(payload.get("push_token", "")))

	var response: Array = await request.request_completed
	request.queue_free()

	var outcome: int = response[0]
	var code: int = response[1]
	var body_bytes: PackedByteArray = response[3]
	log.info("config", "HTTP " + str(code))

	if outcome != HTTPRequest.RESULT_SUCCESS:
		return _result(Result.NETWORK_ERROR, "", 0, {})

	var json_text := body_bytes.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(json_text)

	# Сервер может ответить 404/4xx с валидным JSON — это его решение
	# (например {"ok":false,"message":"No data"}), а не недоступность сети.
	if parsed is Dictionary:
		var dict: Dictionary = parsed
		var ok := _as_bool(dict.get("ok", false))
		var url := String(dict.get("url", ""))
		if code == 200 and ok and not url.is_empty():
			var expires := _parse_expires(dict.get("expires", 0))
			return _result(Result.SUCCESS, url, expires, dict)
		if code < 200 or code >= 300:
			log.info("config", "HTTP " + str(code) + " with JSON → refused")
		return _result(Result.REFUSED, "", 0, dict)

	# Не-JSON: 2xx — битый ответ, остальное — сетевой/серверный сбой.
	if code >= 200 and code < 300:
		log.warn("config", "response is not a JSON object → bad response")
		return _result(Result.BAD_RESPONSE, "", 0, {})
	log.warn("config", "HTTP " + str(code) + " → network error")
	return _result(Result.NETWORK_ERROR, "", 0, {})

## Отчёт об открытии пуша. Fire-and-forget: ошибки только в лог.
func report_interaction(message_id: String, af_id: String) -> void:
	if message_id.is_empty() or af_id.is_empty():
		return
	var request := HTTPRequest.new()
	request.timeout = settings.CONFIG_REQUEST_TIMEOUT
	add_child(request)
	var url := interaction_url() + "?message_id=" + message_id.uri_encode()
	var body := JSON.stringify({"af_id": af_id})
	var error := request.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_PUT, body)
	if error != OK:
		request.queue_free()
		return
	var response: Array = await request.request_completed
	request.queue_free()
	log.info("config", "interaction.php → " + str(response[1]))

func _json_headers() -> PackedStringArray:
	return PackedStringArray([
		"Accept: application/json",
		"Content-Type: application/json",
		"Cache-Control: no-cache, no-store, must-revalidate",
		"Pragma: no-cache",
		"Expires: 0",
	])

func _result(result: Result, url: String, expires: int, body: Dictionary) -> Dictionary:
	return {"result": result, "url": url, "expires": expires, "body": body}

func _as_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return int(value) != 0
	if value is String:
		return String(value) == "true" or String(value) == "1"
	return false

## expires может прийти числом (unix) или строкой ISO8601/числом.
func _parse_expires(value: Variant) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is String:
		var text := String(value)
		if text.is_valid_int():
			return text.to_int()
		var datetime := Time.get_unix_time_from_datetime_string(text)
		if datetime > 0:
			return int(datetime)
	return 0
