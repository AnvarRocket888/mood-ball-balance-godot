extends RefCounted
class_name CoreStorage

## Персистентное состояние ядра: JSON-файл в user://.
## Заменяет PlayerPrefs (Unity) / SharedPreferences (Flutter).
##
## ВАЖНО: нативные плагины держат своё минимальное состояние в NSUserDefaults
## (очередь тапов, FCM-токен) — оно нужно им до запуска GDScript. Здесь живёт
## канонический state для логики запуска.

const FILE_PATH := "user://hatch_core.json"

var log: CoreLog
var _data: Dictionary = {}
## true — не трогаем диск (используется тестами).
var memory_only := false

func _init(logger: CoreLog = null) -> void:
	log = logger if logger != null else CoreLog.new()

func load_state() -> void:
	_data = {}
	if not FileAccess.file_exists(FILE_PATH):
		return
	var file := FileAccess.open(FILE_PATH, FileAccess.READ)
	if file == null:
		log.error("storage", "cannot open " + FILE_PATH)
		return
	var raw := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		_data = parsed
	else:
		log.warn("storage", "state file is corrupted, starting fresh")

func save() -> void:
	if memory_only:
		return
	var tmp := FILE_PATH + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		log.error("storage", "cannot write " + tmp)
		return
	file.store_string(JSON.stringify(_data, "  "))
	file.close()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.rename(tmp, FILE_PATH)

func get_value(key: String, default: Variant = null) -> Variant:
	return _data.get(key, default)

func set_value(key: String, value: Variant) -> void:
	_data[key] = value
	save()

func has(key: String) -> bool:
	return _data.has(key)

func erase(key: String) -> void:
	if _data.erase(key):
		save()

func all() -> Dictionary:
	return _data.duplicate(true)

# ── Режим запуска ─────────────────────────────────────────────────────────────

## null — режим ещё не определён (первый запуск);
## "game" — режим игры (фантик);
## "webview" — открывать web-контент.
func get_launch_mode() -> Variant:
	return _data.get("launch_mode")

func set_launch_mode(mode: String) -> void:
	set_value("launch_mode", mode)

# ── Кэш конфига ───────────────────────────────────────────────────────────────

func get_cached_url() -> String:
	return String(_data.get("cached_url", ""))

func set_cached_url(url: String, expires_unix: int) -> void:
	_data["cached_url"] = url
	_data["cached_url_expires"] = expires_unix
	save()

func get_cached_expires() -> int:
	return int(_data.get("cached_url_expires", 0))

## Есть ли последний успешно полученный URL (без проверки expires).
## Используется как fallback, когда сервер недоступен.
func has_cached_url() -> bool:
	return not get_cached_url().is_empty()

func has_valid_cached_url() -> bool:
	if get_cached_url().is_empty():
		return false
	var expires := get_cached_expires()
	if expires <= 0:
		return true
	return expires > int(Time.get_unix_time_from_system())

# ── Атрибуция ─────────────────────────────────────────────────────────────────

func get_conversion_data() -> Dictionary:
	return _data.get("conversion_data", {})

func set_conversion_data(data: Dictionary) -> void:
	set_value("conversion_data", data)

func get_deeplink_data() -> Dictionary:
	return _data.get("deeplink_data", {})

func set_deeplink_data(data: Dictionary) -> void:
	set_value("deeplink_data", data)

# ── Пуш-разрешение ────────────────────────────────────────────────────────────

## Unix-время, с которого снова можно показывать кастомный экран (0 — можно сейчас).
func get_push_prompt_blocked_until() -> int:
	return int(_data.get("push_prompt_blocked_until", 0))

func set_push_prompt_blocked_until(unix_time: int) -> void:
	set_value("push_prompt_blocked_until", unix_time)

func get_push_answered() -> bool:
	return bool(_data.get("push_prompt_answered", false))

func set_push_answered() -> void:
	set_value("push_prompt_answered", true)

func get_last_prompt_timestamp() -> int:
	return int(_data.get("push_prompt_last_shown", 0))

func set_last_prompt_timestamp(unix_time: int) -> void:
	set_value("push_prompt_last_shown", unix_time)

# ── Синк push_token ───────────────────────────────────────────────────────────

## Последний push_token, который уже отправляли серверу.
func get_synced_push_token() -> String:
	return String(_data.get("synced_push_token", ""))

func set_synced_push_token(token: String) -> void:
	set_value("synced_push_token", token)

## Синк нужен только для непустого токена, отличного от отправленного.
func needs_push_token_sync(token: String) -> bool:
	return not token.is_empty() and token != get_synced_push_token()

# ── Runtime-D полняемые поля payload ──────────────────────────────────────────

func get_pending_push_url() -> String:
	return String(_data.get("pending_push_url", ""))

func set_pending_push_url(url: String) -> void:
	set_value("pending_push_url", url)

func clear_pending_push_url() -> void:
	erase("pending_push_url")

func get_interaction_reported_ids() -> Array:
	return _data.get("interaction_reported_ids", [])

func mark_interaction_reported(message_id: String) -> void:
	var ids: Array = get_interaction_reported_ids()
	if ids.has(message_id):
		return
	ids.append(message_id)
	if ids.size() > 50:
		ids = ids.slice(ids.size() - 50, ids.size())
	set_value("interaction_reported_ids", ids)
