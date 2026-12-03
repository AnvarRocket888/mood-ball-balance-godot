class_name LegacyMigration

## Одноразовый импорт данных Flutter из NSUserDefaults.
## Ключи Flutter shared_preferences на iOS хранятся с префиксом "flutter.".

const PREFIX := "flutter."


static func is_done(store: MoodStore) -> bool:
	return store.legacy_migration_done


static func mark_done(store: MoodStore) -> void:
	store.legacy_migration_done = true
	store.save()


static func rewrite_media_path(path: String) -> String:
	if path.strip_edges().is_empty():
		return ""
	return "user://moments/" + path.get_file()


static func migrate(raw: Dictionary, store: MoodStore) -> Dictionary:
	var errors: Array[String] = []
	var migrated := 0
	var skipped := 0
	var had_data := not store.entries.is_empty() or store.stardust_total_earned > 0 or not store.shop_unlocked.is_empty()

	var incoming: Array = []
	var raw_entries = raw.get(PREFIX + "mood_entries", null)
	var entry_list: Array = []
	if raw_entries is String:
		var json := JSON.new()
		if json.parse(str(raw_entries)) != OK or not (json.data is Array):
			errors.append("flutter.mood_entries is not valid JSON")
		else:
			entry_list = json.data
	elif raw_entries is Array:
		entry_list = raw_entries
	elif raw_entries != null:
		errors.append("flutter.mood_entries has unsupported type")

	for item in entry_list:
		if not (item is Dictionary):
			errors.append("entry is not an object")
			continue
		var entry := MoodEntry.from_dict(item)
		entry.photo_path = rewrite_media_path(entry.photo_path)
		entry.voice_note_path = rewrite_media_path(entry.voice_note_path)
		incoming.append(entry)

	var by_id := {}
	for i in store.entries.size():
		by_id[store.entries[i].id] = i
	for entry in incoming:
		if by_id.has(entry.id):
			skipped += 1
			continue
		store.entries.append(entry)
		migrated += 1
	store.sort_entries()

	store.stardust_balance = maxi(store.stardust_balance, int(raw.get(PREFIX + "stardust_balance", 0)))
	store.stardust_total_earned = maxi(store.stardust_total_earned, int(raw.get(PREFIX + "stardust_total_earned", 0)))

	for id in _array(raw.get(PREFIX + "shop_unlocked_items", [])):
		if not store.shop_unlocked.has(id):
			store.shop_unlocked.append(id)
	for category in ShopCatalog.CATEGORIES:
		var key: String = PREFIX + "shop_selected_" + str(category)
		if raw.has(key) and String(store.shop_selected.get(category, "")).is_empty():
			store.shop_selected[category] = str(raw[key])
	for category in ShopCatalog.CATEGORIES:
		if not store.shop_selected.has(category):
			store.shop_selected[category] = ShopCatalog.default_id(category)

	for key in _array(raw.get(PREFIX + "quests_claimed", [])):
		if not store.quests_claimed.has(key):
			store.quests_claimed.append(key)
	for id in _array(raw.get(PREFIX + "atlas_unlocked", [])):
		if not store.atlas_unlocked.has(id):
			store.atlas_unlocked.append(id)

	if not had_data:
		if raw.has(PREFIX + "settings_sound_enabled"):
			store.sound_enabled = _as_bool(raw[PREFIX + "settings_sound_enabled"], true)
		if raw.has(PREFIX + "settings_haptics_enabled"):
			store.haptics_enabled = _as_bool(raw[PREFIX + "settings_haptics_enabled"], true)

	store.entries_changed.emit()
	store.wallet_changed.emit()
	store.shop_changed.emit()
	store.quests_changed.emit()
	store.atlas_changed.emit()
	store.settings_changed.emit()
	return {"migrated": migrated, "skipped": skipped, "errors": errors}


static func _as_bool(value, fallback: bool) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return float(value) != 0.0
	if value is String:
		var text := str(value).strip_edges().to_lower()
		if text in ["0", "false", "", "no"]:
			return false
		if text in ["1", "true", "yes"]:
			return true
	return fallback


static func _array(value) -> Array:
	return value if value is Array else []
