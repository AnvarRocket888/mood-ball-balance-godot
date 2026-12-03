extends RefCounted


func run(t) -> void:
	var core = load("res://core/hatch_core.gd").new()
	t.ok(core.has_method("call_native"), "call_native exists")
	t.eq(core.call_native("NoSuchPlugin", "x", []), null, "missing plugin is null")
	t.eq(core.call_native("HatchPlatform", "safe_area_insets", []), null, "no native plugin in tests")
	t.ok(core.signals.has_signal("native_event"), "native_event signal")
	core.free()
