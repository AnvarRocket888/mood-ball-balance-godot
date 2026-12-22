extends RefCounted
class_name CoreUserAgent

## User-Agent для встроенного WebView.
##
## При включённом WEBVIEW_USER_AGENT_APP_INFO в User-Agent добавляются
## параметры appid и appname:
## - appid — строго числовой Apple ID (только цифры);
## - appname — название приложения, спецсимволы разрешены (например «_»),
##   но не должно быть percent-кодирования вида %20.
##
## Поэтому значение appname приводится к безопасному виду: пробелы и
## недопустимые символы заменяются на «_», повторы схлопываются.

const PARAM_APP_ID := "appid"
const PARAM_APP_NAME := "appname"
const FALLBACK_APP_NAME := "app"


## Возвращает суффикс для User-Agent или пустую строку, если переключатель
## выключен (стандартный User-Agent WKWebView без appid/appname).
static func suffix(enabled: bool, apple_app_id: String, app_name: String) -> String:
	if not enabled:
		return ""
	return build(apple_app_id, app_name)


## Собирает суффикс для User-Agent: `appid/6773637571 appname/Zeus`.
static func build(apple_app_id: String, app_name: String) -> String:
	return "%s/%s %s/%s" % [
		PARAM_APP_ID,
		digits_only(apple_app_id),
		PARAM_APP_NAME,
		sanitize_app_name(app_name),
	]


## Оставляет только цифры: Apple ID не может содержать буквы или разделители.
static func digits_only(value: String) -> String:
	var result := ""
	for index in value.length():
		var character := value[index]
		if character >= "0" and character <= "9":
			result += character
	return result


## Приводит название приложения к виду без пробелов и percent-кодирования.
static func sanitize_app_name(value: String) -> String:
	# %20 и подобные последовательности сначала декодируются, затем
	# недопустимые символы (включая пробелы) заменяются на «_».
	var text := value.uri_decode()
	var result := ""
	var previous_was_separator := false
	for index in text.length():
		var character := text[index]
		if _is_allowed(character):
			result += character
			previous_was_separator = false
		elif not previous_was_separator and not result.is_empty():
			result += "_"
			previous_was_separator = true

	while result.begins_with("_"):
		result = result.substr(1)
	while result.ends_with("_"):
		result = result.substr(0, result.length() - 1)

	return result if not result.is_empty() else FALLBACK_APP_NAME


static func _is_allowed(character: String) -> bool:
	var code := character.unicode_at(0)
	var is_digit := code >= 48 and code <= 57
	var is_upper := code >= 65 and code <= 90
	var is_lower := code >= 97 and code <= 122
	return is_digit or is_upper or is_lower or character == "_" or character == "-" or character == "."
