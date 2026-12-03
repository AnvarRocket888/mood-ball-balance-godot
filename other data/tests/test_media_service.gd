extends RefCounted


func run(t) -> void:
	var m = MediaService.new()
	var calls: Array = []
	m.native_call = func(plugin, method, args):
		calls.append([plugin, method, args])
		return ""
	m.pick_photo("e1", true)
	t.eq(calls[0][1], "pick_photo", "calls pick")
	t.eq(calls[0][2], ["e1", true], "photo args")
	m.start_recording("e1")
	t.ok(m.is_recording(), "recording state")
	m.on_native_event("HatchMedia", {"type": "recording_stopped", "path": "user://moments/e1_voice.m4a"})
	t.ok(not m.is_recording(), "stopped")
	m.on_native_event("HatchMedia", {"type": "permission_denied", "kind": "microphone"})
	t.ok(true, "denial does not crash")
	m.on_native_event("HatchMedia", {"type": "photo_picked", "entry_id": "e1", "path": "user://moments/e1_photo.jpg"})
	t.ok(not m.is_recording(), "photo event does not corrupt state")
	m.free()
