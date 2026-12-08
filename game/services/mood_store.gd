class_name MoodStore
extends Node

## Единственное состояние приложения. Экраны читают поля и слушают сигналы,
## меняют — только методами store.

signal entries_changed
signal wallet_changed
signal shop_changed
signal quests_changed
signal atlas_changed
signal settings_changed

var data_path := "user://mood_data.json"
var memory_only := false

var entries: Array[MoodEntry] = []
var stardust_balance := 0
var stardust_total_earned := 0
var shop_unlocked: Array[String] = []
var shop_selected: Dictionary = {}
var quests_claimed: Array[String] = []
var atlas_unlocked: Array[String] = []
var sound_enabled := true
var haptics_enabled := true
var legacy_migration_done := false
var swing_best := 0
var swing_runs: Array[Dictionary] = []
var swing_history: Array[Dictionary] = []
var game_owned: Array[String] = []
var game_selected: Dictionary = {}
var lucky_chips := 0


func load() -> void:
	var data := Storage.load_file(data_path)
	if data.is_empty():
		_reset_fields()
		return
	var raw_entries = data.get("entries", [])
	if not (raw_entries is Array) or not (data.get("shop_selected", {}) is Dictionary):
		Storage.quarantine(data_path)
		_reset_fields()
		return
	for item in raw_entries:
		if not MoodEntry.is_valid_dict(item):
			Storage.quarantine(data_path)
			_reset_fields()
			return
	_reset_fields()
	for item in raw_entries:
		entries.append(MoodEntry.from_dict(item))
	sort_entries()
	stardust_balance = int(data.get("stardust_balance", 0))
	stardust_total_earned = int(data.get("stardust_total_earned", 0))
	shop_unlocked.assign(_strings(data.get("shop_unlocked", [])))
	shop_selected = data.get("shop_selected", {}).duplicate()
	quests_claimed.assign(_strings(data.get("quests_claimed", [])))
	atlas_unlocked.assign(_strings(data.get("atlas_unlocked", [])))
	var settings: Dictionary = data.get("settings", {})
	sound_enabled = bool(settings.get("sound", true))
	haptics_enabled = bool(settings.get("haptics", true))
	legacy_migration_done = bool(data.get("legacy_migration_done", false))
	swing_best = int(data.get("swing_best", 0))
	swing_runs.clear()
	for run in data.get("swing_runs", []):
		if run is Dictionary:
			swing_runs.append(run)
	swing_history.clear()
	for run in data.get("swing_history", []):
		if run is Dictionary:
			swing_history.append(run)
	game_owned.assign(_strings(data.get("game_owned", [])))
	game_selected = data.get("game_selected", {}).duplicate() if data.get("game_selected", {}) is Dictionary else {}
	lucky_chips = int(data.get("lucky_chips", 0))


func save() -> void:
	if memory_only:
		return
	Storage.save_file(data_path, to_dict())


func reset() -> void:
	_reset_fields()
	if not memory_only:
		if FileAccess.file_exists(data_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(data_path))
		save()


func to_dict() -> Dictionary:
	var raw_entries: Array = []
	for entry in entries:
		raw_entries.append(entry.to_dict())
	return {
		"version": 1,
		"entries": raw_entries,
		"stardust_balance": stardust_balance,
		"stardust_total_earned": stardust_total_earned,
		"shop_unlocked": shop_unlocked.duplicate(),
		"shop_selected": shop_selected.duplicate(),
		"quests_claimed": quests_claimed.duplicate(),
		"atlas_unlocked": atlas_unlocked.duplicate(),
		"legacy_migration_done": legacy_migration_done,
		"swing_best": swing_best,
		"swing_runs": swing_runs.duplicate(true),
		"swing_history": swing_history.duplicate(true),
		"game_owned": game_owned.duplicate(),
		"game_selected": game_selected.duplicate(),
		"lucky_chips": lucky_chips,
		"settings": {
			"sound": sound_enabled,
			"haptics": haptics_enabled,
		},
	}


func add_entry(entry: MoodEntry) -> void:
	entries.append(entry)
	sort_entries()
	entries_changed.emit()
	save()


func update_entry(entry: MoodEntry) -> void:
	for i in entries.size():
		if entries[i].id == entry.id:
			entries[i] = entry
			entries_changed.emit()
			save()
			return


func delete_entry(id: String) -> void:
	for i in entries.size():
		if entries[i].id == id:
			entries.remove_at(i)
			entries_changed.emit()
			save()
			return


func entries_for_day(iso: String) -> Array:
	var out: Array = []
	for entry in entries:
		if DateUtils.is_same_day(entry.timestamp, iso):
			out.append(entry)
	return out


func sort_entries() -> void:
	entries.sort_custom(func(a: MoodEntry, b: MoodEntry) -> bool:
		return DateUtils.epoch(DateUtils.parse_iso(a.timestamp)) < DateUtils.epoch(DateUtils.parse_iso(b.timestamp))
	)


func add_stardust(amount: int) -> int:
	stardust_balance += amount
	stardust_total_earned += maxi(amount, 0)
	wallet_changed.emit()
	save()
	return stardust_balance


func add_lucky_chips(amount: int) -> int:
	lucky_chips += maxi(amount, 0)
	wallet_changed.emit()
	save()
	return lucky_chips


func spend_lucky_chips(amount: int) -> int:
	if amount > lucky_chips:
		return -1
	lucky_chips -= amount
	wallet_changed.emit()
	save()
	return lucky_chips


func spend_stardust(amount: int) -> int:
	if amount > stardust_balance:
		return -1
	stardust_balance -= amount
	wallet_changed.emit()
	save()
	return stardust_balance


func unlock_item(id: String) -> bool:
	var item := ShopCatalog.by_id(id)
	if item.is_empty():
		return false
	if shop_unlocked.has(id):
		select_item(id)
		return true
	if spend_stardust(int(item.price)) == -1:
		return false
	shop_unlocked.append(id)
	shop_selected[item.category] = id
	shop_changed.emit()
	save()
	return true


func select_item(id: String) -> void:
	var item := ShopCatalog.by_id(id)
	if item.is_empty():
		return
	shop_selected[item.category] = id
	shop_changed.emit()
	save()


func claim_quest(key: String) -> bool:
	if quests_claimed.has(key):
		return false
	quests_claimed.append(key)
	quests_changed.emit()
	save()
	return true


func unlock_constellation(id: String) -> bool:
	var item := ConstellationCatalog.by_id(id)
	if item.is_empty():
		return false
	if atlas_unlocked.has(id):
		return false
	if spend_stardust(int(item.price)) == -1:
		return false
	atlas_unlocked.append(id)
	atlas_changed.emit()
	save()
	return true


func add_swing_run(score: int, date_iso: String) -> void:
	var run := {"score": score, "date": date_iso}
	swing_runs.append(run)
	swing_runs.sort_custom(func(a, b): return int(a.score) > int(b.score))
	if swing_runs.size() > 30:
		swing_runs.resize(30)
	swing_history.push_front(run)
	if swing_history.size() > 100:
		swing_history.resize(100)
	save()


func own_game_item(id: String) -> void:
	if not game_owned.has(id):
		game_owned.append(id)
	save()


func set_swing_best(value: int) -> void:
	if value <= swing_best:
		return
	swing_best = value
	save()


func set_sound(value: bool) -> void:
	sound_enabled = value
	settings_changed.emit()
	save()


func set_haptics(value: bool) -> void:
	haptics_enabled = value
	settings_changed.emit()
	save()


func _reset_fields() -> void:
	entries.clear()
	stardust_balance = 0
	stardust_total_earned = 0
	shop_unlocked.clear()
	shop_selected.clear()
	quests_claimed.clear()
	atlas_unlocked.clear()
	sound_enabled = true
	haptics_enabled = true
	legacy_migration_done = false
	swing_best = 0
	swing_runs.clear()
	swing_history.clear()
	game_owned.clear()
	game_selected = {}
	lucky_chips = 0


func _strings(value) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item in value:
			out.append(str(item))
	return out
