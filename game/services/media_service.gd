class_name MediaService
extends Node

## Фото и голосовые заметки. Вся нативная работа — в hatch_media,
## события приходят через HatchCore.native_event.

signal photo_ready(entry_id: String, path: String)
signal photo_failed(entry_id: String, reason: String)
signal recording_ready(entry_id: String, path: String)
signal recording_failed(reason: String)
signal audio_finished

var native_call: Callable

var _recording := false
var _playing := false
var _entry_id := ""


func _ready() -> void:
	if not native_call.is_valid():
		native_call = func(plugin: String, method: String, args: Array):
			var core := _core()
			if core != null and core.has_method("call_native"):
				return core.call_native(plugin, method, args)
			return null


func pick_photo(entry_id: String, from_camera: bool) -> void:
	_entry_id = entry_id
	_call("pick_photo", [entry_id, from_camera])


func start_recording(entry_id: String) -> void:
	_entry_id = entry_id
	var result = _call("start_recording", [entry_id])
	_recording = true
	if typeof(result) == TYPE_BOOL and not result:
		_recording = false


func stop_recording() -> void:
	_call("stop_recording", [])
	_recording = false


func play_voice(path: String) -> void:
	_playing = true
	_call("play_audio", [_native_path(path)])


func stop_voice() -> void:
	_playing = false
	_call("stop_audio", [])


func is_recording() -> bool:
	return _recording


func is_playing() -> bool:
	return _playing


func on_native_event(plugin: String, data: Dictionary) -> void:
	if plugin != "HatchMedia":
		return
	match String(data.get("type", "")):
		"photo_picked":
			photo_ready.emit(str(data.get("entry_id", _entry_id)), _stored_path(str(data.get("path", ""))))
		"photo_denied", "photo_failed":
			photo_failed.emit(str(data.get("entry_id", _entry_id)), str(data.get("reason", "permission")))
		"recording_stopped":
			_recording = false
			recording_ready.emit(str(data.get("entry_id", _entry_id)), _stored_path(str(data.get("path", ""))))
		"permission_denied":
			if String(data.get("kind", "")) == "microphone":
				_recording = false
				recording_failed.emit("microphone")
			else:
				photo_failed.emit(_entry_id, "permission")
		"recording_failed":
			_recording = false
			recording_failed.emit(str(data.get("reason", "unknown")))
		"audio_finished":
			_playing = false
			audio_finished.emit()


func delete_file(path: String) -> void:
	if path.is_empty():
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _core() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return loop.root.get_node_or_null("HatchCore")
	return null


func _stored_path(path: String) -> String:
	if path.is_empty() or path.begins_with("user://"):
		return path
	if path.contains("/moments/"):
		return "user://moments/" + path.get_file()
	return path


func _native_path(path: String) -> String:
	if path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path


func _call(method: String, args: Array) -> Variant:
	if not native_call.is_valid():
		return null
	return native_call.call("HatchMedia", method, args)
