extends RefCounted
class_name CorePayloadBuilder

## Сборка payload для POST /config.php.
##
## Правила (зафиксированы в roadmap):
## - все поля AppsFlyer conversion data передаются в исходном виде, без переименований;
## - UDL/deeplink данные дополняют payload; при совпадении ключей приоритет у conversion;
## - обязательные поля приложения: af_id, bundle_id, os, store_id, locale;
## - push_token и firebase_project_id добавляются только если доступны (Firebase поднялся).

const OS_NAME := "iOS"

var settings: CoreSettings
var log: CoreLog

func _init(settings_: CoreSettings = null, logger: CoreLog = null) -> void:
	settings = settings_ if settings_ != null else CoreSettings.new()
	log = logger if logger != null else CoreLog.new()

## Итоговый payload. conversion и deeplink не мутируются.
func build(
	conversion: Dictionary,
	deeplink: Dictionary,
	af_id: String,
	push_token: String,
	firebase_project_id: String
) -> Dictionary:
	var payload: Dictionary = {}

	# 1. Conversion data — как есть, первыми (приоритет при совпадении ключей).
	for key in conversion:
		payload[key] = conversion[key]

	# 2. Deeplink (UDL) — только то, чего ещё нет. Пустые значения не добавляем.
	for key in deeplink:
		if payload.has(key):
			continue
		var value: Variant = deeplink[key]
		if value == null or (value is String and String(value).is_empty()):
			continue
		payload[key] = value

	# 3. Поля приложения.
	if not af_id.is_empty():
		payload["af_id"] = af_id
	payload["bundle_id"] = settings.BUNDLE_ID
	payload["os"] = OS_NAME
	payload["store_id"] = "id" + settings.APP_STORE_ID
	payload["locale"] = device_locale()

	# 4. Firebase. Если Messaging не инициализировался, поля пропускаются (ТЗ 5.2).
	if not push_token.is_empty():
		payload["push_token"] = push_token
	if not firebase_project_id.is_empty():
		payload["firebase_project_id"] = firebase_project_id

	return payload

## Локаль устройства в формате RFC 3066: "en", "ru", "en-US".
func device_locale() -> String:
	var locale := OS.get_locale()
	if locale.is_empty():
		return "en"
	return locale

## Поля, которые кор всегда ставит сам (для тестов и диагностики).
static func managed_fields() -> Array:
	return ["af_id", "bundle_id", "os", "store_id", "locale", "push_token", "firebase_project_id"]
