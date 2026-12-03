extends RefCounted
class_name CorePushPermission

## Логика запроса уведомлений (ТЗ, раздел «Настройка и работа с уведомлениями»).
##
## Правила (по ТЗ и поведению iOS-эталона):
## - кастомный экран показываем только перед webview-режимом;
## - «Разрешить» → системный запрос (либо настройки, если система уже отказала);
## - отказ блокирует повторный показ кастомного экрана на 3 дня;
## - отказ в системном диалоге навсегда блокирует системный запрос — в него
##   больше не заходим, повторный показ кастомного экрана возможен только через
##   настройки iOS;
## - если системное разрешение уже выдано — кастомный экран не показываем.

## Статусы UNAuthorizationStatus (как в iOS).
const STATUS_NOT_DETERMINED := 0
const STATUS_DENIED := 1
const STATUS_AUTHORIZED := 2
const STATUS_PROVISIONAL := 3
const STATUS_EPHEMERAL := 4

## Результаты решения should_show().
enum Decision { SHOW, SKIP_COOLDOWN }

var settings: CoreSettings
var storage: CoreStorage
var log: CoreLog
## Инъекция часов для тестов: возвращает unix-время. null — системное время.
var now_provider: Callable

func _init(settings_: CoreSettings = null, logger: CoreLog = null) -> void:
	settings = settings_ if settings_ != null else CoreSettings.new()
	log = logger if logger != null else CoreLog.new()

func _now() -> int:
	if now_provider.is_valid():
		return int(now_provider.call())
	return int(Time.get_unix_time_from_system())

## Решение без обращения к системе: показывать ли кастомный экран.
func should_show(now_unix: int = -1) -> Dictionary:
	var now := now_unix if now_unix >= 0 else _now()
	var blocked_until := storage.get_push_prompt_blocked_until()
	if blocked_until > now:
		return {"decision": Decision.SKIP_COOLDOWN, "blocked_until": blocked_until}
	return {"decision": Decision.SHOW}

## Есть ли уже системное разрешение (проверяется через нативный мост).
static func system_grants(status: int) -> bool:
	return status == STATUS_AUTHORIZED or status == STATUS_PROVISIONAL or status == STATUS_EPHEMERAL

## Пользователь нажал «Разрешить» на кастомном экране.
## Возвращает действие: "system_request" (обычный запрос) или "open_settings" (система уже отказала).
func on_allow(system_status: int) -> String:
	storage.set_last_prompt_timestamp(_now())
	if system_status == STATUS_DENIED:
		return "open_settings"
	return "system_request"

## Пользователь нажал «Skip» (или закрыл кастомный экран).
func on_skip() -> void:
	_block_for_cooldown()

## Системный запрос завершился: отказ. Системный диалог больше не появится.
func on_system_denied() -> void:
	_block_for_cooldown()

## Системный запрос завершился: разрешено.
func on_system_granted() -> void:
	storage.set_push_prompt_blocked_until(0)

func _block_for_cooldown() -> void:
	storage.set_push_prompt_blocked_until(_now() + settings.PUSH_PROMPT_COOLDOWN_DAYS * 24 * 60 * 60)
