extends RefCounted
class_name CoreLog

## Небольшой лог-слой ядра. В релизных сборках сообщения privacy-sensitive не выводятся.

var enabled := true

func info(tag: String, message: String) -> void:
	if enabled:
		print("[Core][" + tag + "] " + message)

func warn(tag: String, message: String) -> void:
	if enabled:
		push_warning("[Core][" + tag + "] " + message)

func error(tag: String, message: String) -> void:
	push_error("[Core][" + tag + "] " + message)

## Токены, идентификаторы и другие секреты печатаем только в debug-сборках.
func mask(value: String) -> String:
	if value.length() <= 8:
		return "***"
	return value.substr(0, 4) + "…" + value.substr(value.length() - 4, 4)

func info_secret(tag: String, label: String, value: String) -> void:
	if not OS.is_debug_build():
		return
	info(tag, label + "=" + mask(value))
