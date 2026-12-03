extends RefCounted

const PATH := "user://test_store.json"


func run(t) -> void:
	_cleanup()
	var s := MoodStore.new()
	s.data_path = PATH
	s.memory_only = true
	s.reset()
	t.eq(s.stardust_balance, 0, "empty balance")
	t.eq(s.entries.size(), 0, "empty entries")

	var e := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T10:00:00"))
	s.add_entry(e)
	t.eq(s.entries.size(), 1, "added")
	e.note = "changed"
	s.update_entry(e)
	t.eq(s.entries[0].note, "changed", "updated")

	t.eq(s.add_stardust(50), 50, "add")
	t.eq(s.spend_stardust(20), 30, "spend")
	t.eq(s.spend_stardust(99), -1, "insufficient")
	t.eq(s.stardust_balance, 30, "balance kept")
	t.eq(s.add_stardust(200), 230, "top up")
	t.ok(s.unlock_item("aura_aurora"), "unlock")
	t.eq(s.stardust_balance, 110, "unlock spent")
	t.eq(s.shop_selected["ballAura"], "aura_aurora", "auto select")
	t.eq(s.unlock_item("no_such_item"), false, "unknown item")
	t.ok(s.claim_quest("k"), "new claim")
	t.ok(not s.claim_quest("k"), "idempotent claim")

	var second := MoodEntry.create("sadness", 0.8, DateUtils.parse_iso("2026-12-03T18:00:00"))
	s.add_entry(second)
	t.eq(s.entries_for_day("2026-12-03T12:00:00").size(), 2, "today entries")
	t.eq(s.entries_for_day("2026-12-04T12:00:00").size(), 0, "other day")
	t.ok(s.unlock_constellation("quiet_anchor"), "constellation")
	t.eq(s.stardust_balance, 70, "constellation spent")

	s.set_sound(false)
	s.set_haptics(false)
	s.delete_entry(e.id)
	t.eq(s.entries.size(), 1, "deleted")

	s.memory_only = false
	s.save()
	t.ok(FileAccess.file_exists(PATH), "saved")
	t.ok(not FileAccess.file_exists(PATH + ".tmp"), "no tmp left")

	var loaded := MoodStore.new()
	loaded.data_path = PATH
	loaded.memory_only = true
	loaded.load()
	t.eq(loaded.entries.size(), 1, "loaded entries")
	t.eq(loaded.entries[0].emotion, "sadness", "loaded emotion")
	t.eq(loaded.stardust_balance, 70, "loaded balance")
	t.eq(loaded.shop_selected["ballAura"], "aura_aurora", "loaded shop")
	t.eq(loaded.sound_enabled, false, "loaded sound")
	t.eq(loaded.atlas_unlocked.size(), 1, "loaded atlas")

	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"version": 1,
		"entries": [{"id": "bad", "emotion": "joy", "intensity": null, "timestamp": null}],
		"shop_selected": [],
	}))
	f.close()
	var bad_types := MoodStore.new()
	bad_types.data_path = PATH
	bad_types.memory_only = true
	bad_types.load()
	t.eq(bad_types.entries.size(), 0, "bad types entries empty")
	bad_types.memory_only = false
	bad_types.save()
	var after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	t.ok(after.has("entries"), "save keeps store schema")
	bad_types.free()
	_cleanup()
	f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	var broken := MoodStore.new()
	broken.data_path = PATH
	broken.memory_only = true
	broken.load()
	t.eq(broken.entries.size(), 0, "broken starts empty")
	t.ok(FileAccess.file_exists("user://test_store.corrupt.json"), "corrupt copy")

	s.free()
	loaded.free()
	broken.free()
	_cleanup()


func _cleanup() -> void:
	for path in [PATH, PATH + ".tmp", "user://test_store.corrupt.json"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
