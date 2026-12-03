class_name Storage

## Атомарная запись JSON в user://. Временный файл + rename.


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var raw := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		quarantine(path)
		return {}
	return json.data


static func save_file(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Storage: cannot write " + tmp)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	var abs_path := ProjectSettings.globalize_path(path)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	if err != OK:
		# Платформа не перезаписала существующий файл — только тогда удаляем.
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_path)
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	return err == OK


static func quarantine(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_string(path)
	var target := path.get_basename() + ".corrupt.json"
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file != null:
		file.store_string(raw)
		file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
