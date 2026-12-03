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
	var denied: Array = []
	m.recording_failed.connect(func(reason): denied.append(reason))
	m.on_native_event("HatchMedia", {"type": "permission_denied", "kind": "microphone"})
	t.eq(denied[0], "microphone", "mic denial event")
	var photo_denied: Array = []
	m.photo_failed.connect(func(_id, reason): photo_denied.append(reason))
	m.on_native_event("HatchMedia", {"type": "permission_denied", "kind": "camera"})
	t.eq(photo_denied[0], "permission", "camera denial event")
	calls.clear()
	m.start_recording("e1")
	m.stop_recording()
	t.eq(calls[calls.size() - 1][1], "stop_recording", "stop reaches native")
	var stored: Array = []
	m.photo_ready.connect(func(_id, path): stored.append(path))
	m.on_native_event("HatchMedia", {"type": "photo_picked", "entry_id": "e1", "path": "/var/mobile/Containers/Data/Application/ABC/Documents/moments/e1_photo.jpg"})
	t.eq(stored[0], "user://moments/e1_photo.jpg", "absolute photo normalized")
	t.ok(not m.is_recording(), "photo event does not corrupt state")

	calls.clear()
	m.play_voice("user://moments/e1_voice.m4a")
	t.eq(calls[0][1], "play_audio", "plays audio")
	t.ok(str(calls[0][2][0]).begins_with("/"), "voice path globalized")
	t.ok(str(calls[0][2][0]).contains("moments"), "voice path keeps file")
	m.free()
