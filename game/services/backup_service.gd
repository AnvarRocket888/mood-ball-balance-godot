class_name BackupService

## Бэкап в Flutter-схеме v1: JSON в буфер обмена.


static func export_text(store: MoodStore) -> String:
	var entries: Array = []
	for entry in store.entries:
		entries.append(entry.to_dict())
	return JSON.stringify({
		"version": 1,
		"entries": entries,
		"stardustBalance": store.stardust_balance,
		"stardustTotalEarned": store.stardust_total_earned,
		"unlockedItems": store.shop_unlocked.duplicate(),
		"selectedItems": store.shop_selected.duplicate(),
	})


static func parse(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"ok": false, "error": "Not valid JSON.", "data": {}}
	var data: Variant = json.data
	if not (data is Dictionary) or not (data.get("entries", null) is Array):
		return {"ok": false, "error": "Not a Mood Ball Balance backup.", "data": {}}
	for item in data.entries:
		if not (item is Dictionary):
			return {"ok": false, "error": "Invalid entry.", "data": {}}
	for key in ["stardustBalance", "stardustTotalEarned"]:
		if data.has(key) and not (data[key] is int or data[key] is float):
			return {"ok": false, "error": "Invalid balance.", "data": {}}
	if data.has("unlockedItems") and not (data.unlockedItems is Array):
		return {"ok": false, "error": "Invalid unlockedItems.", "data": {}}
	if data.has("selectedItems") and not (data.selectedItems is Dictionary):
		return {"ok": false, "error": "Invalid selectedItems.", "data": {}}
	return {"ok": true, "error": "", "data": data}


static func apply(store: MoodStore, data: Dictionary) -> void:
	store.entries.clear()
	for item in data.get("entries", []):
		if item is Dictionary:
			store.entries.append(MoodEntry.from_dict(item))
	store.sort_entries()
	store.stardust_balance = int(data.get("stardustBalance", 0))
	store.stardust_total_earned = int(data.get("stardustTotalEarned", 0))
	store.shop_unlocked.assign(_strings(data.get("unlockedItems", [])))
	store.shop_selected = {}
	var selected: Dictionary = data.get("selectedItems", {}) if data.get("selectedItems", {}) is Dictionary else {}
	for category in ShopCatalog.CATEGORIES:
		store.shop_selected[category] = str(selected.get(category, ShopCatalog.default_id(category)))
	store.entries_changed.emit()
	store.wallet_changed.emit()
	store.shop_changed.emit()
	store.save()


static func clear(store: MoodStore) -> void:
	store.entries.clear()
	store.stardust_balance = 0
	store.stardust_total_earned = 0
	store.shop_unlocked.clear()
	store.shop_selected = {}
	store.quests_claimed.clear()
	store.atlas_unlocked.clear()
	for category in ShopCatalog.CATEGORIES:
		store.shop_selected[category] = ShopCatalog.default_id(category)
	_delete_moments()
	store.entries_changed.emit()
	store.wallet_changed.emit()
	store.shop_changed.emit()
	store.quests_changed.emit()
	store.atlas_changed.emit()
	store.save()


static func _delete_moments() -> void:
	var dir := DirAccess.open("user://moments")
	if dir == null:
		return
	for file in dir.get_files():
		dir.remove(file)


static func _strings(value) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item in value:
			out.append(str(item))
	return out
