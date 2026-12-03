extends Node
class_name CorePushRouter

## Маршрутизация тапов по уведомлениям.
##
## Нативная часть (HatchPush) кладёт тапы в очередь с монотонным seq; GDScript
## забирает их опросом и передаёт сюда. Правило "последний тап побеждает":
## seq меньше или равный уже применённому игнорируется, чтобы старый тап не
## переоткрыл прошлую страницу. URL складывается в storage как pending —
## координатор запуска забирает его один раз (при следующем запуске ссылка
## из пуша не переоткрывается).

signal push_tapped(url: String, message_id: String, seq: int)

var log: CoreLog
var storage: CoreStorage
var native: NativeBridge

var _last_seq := 0
var _initialized := false

func _init(logger: CoreLog = null) -> void:
	log = logger if logger != null else CoreLog.new()

func initialize(storage_: CoreStorage, native_: NativeBridge) -> void:
	storage = storage_
	native = native_
	_initialized = true

## Применяет пакет событий-тапов из нативного плагина.
func apply_events(events: Array) -> void:
	for tap in filter_taps(events, _last_seq):
		var seq := int(tap["seq"])
		_last_seq = seq
		var url := String(tap["url"])
		log.info("push", "tap seq=" + str(seq) + " message_id=" + String(tap["message_id"]))
		storage.set_pending_push_url(url)
		push_tapped.emit(url, String(tap["message_id"]), seq)

## Чистая логика выбора тапов: сортировка по seq, отбрасывание пустых URL и
## устаревших последовательностей. Возвращает [{url, message_id, seq}].
static func filter_taps(raw: Array, last_applied_seq: int) -> Array:
	var taps: Array = []
	for entry in raw:
		if not (entry is Dictionary):
			continue
		if String(entry.get("type", "tap")) != "tap":
			continue
		var url := String(entry.get("url", ""))
		if url.is_empty():
			continue
		taps.append({
			"url": url,
			"message_id": String(entry.get("message_id", "")),
			"seq": int(entry.get("seq", 0)),
		})
	taps.sort_custom(func(a, b): return int(a["seq"]) < int(b["seq"]))
	var applied: Array = []
	for tap in taps:
		if int(tap["seq"]) <= last_applied_seq:
			continue
		applied.append(tap)
	return applied
