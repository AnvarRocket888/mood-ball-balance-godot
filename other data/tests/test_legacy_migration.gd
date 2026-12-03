extends RefCounted


func run(t) -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/flutter_prefs.json"))
	var s := MoodStore.new()
	s.memory_only = true
	s.reset()
	var result := LegacyMigration.migrate(raw, s)
	t.eq(result.errors.size(), 0, "no errors")
	t.eq(s.entries.size(), 3, "entries migrated")
	t.eq(s.stardust_balance, 340, "balance")
	t.eq(s.stardust_total_earned, 1380, "total")
	t.eq(s.shop_unlocked.size(), 2, "shop")
	t.eq(s.shop_selected["ballAura"], "aura_aurora", "selected")
	t.eq(s.shop_selected["stringGlow"], "string_gold", "selected string")
	t.ok(s.quests_claimed.has("2026-12-03T00:00:00.000:check_in"), "quest key exact")
	t.eq(s.atlas_unlocked.size(), 1, "atlas")
	t.eq(s.sound_enabled, false, "sound migrated")
	t.eq(s.haptics_enabled, true, "haptics migrated")
	t.eq(s.entries[0].photo_path, "user://moments/legacy_1_photo.jpg", "photo rewritten")
	t.eq(s.entries[0].voice_note_path, "user://moments/legacy_1_voice.m4a", "voice rewritten")
	t.eq(LegacyMigration.rewrite_media_path("/var/mobile/x/moments/a.jpg"), "user://moments/a.jpg", "path rewrite")
	t.eq(LegacyMigration.rewrite_media_path(""), "", "empty path")
	t.ok(not LegacyMigration.is_done(s), "not done yet")
	LegacyMigration.mark_done(s)
	t.ok(LegacyMigration.is_done(s), "done")

	var again := LegacyMigration.migrate(raw, s)
	t.eq(again.errors.size(), 0, "rerun no errors")
	t.eq(s.entries.size(), 3, "rerun no duplicates")

	var merged := MoodStore.new()
	merged.memory_only = true
	merged.reset()
	var existing := MoodEntry.create("anger", 0.6, DateUtils.parse_iso("2026-12-01T18:40:00"))
	existing.id = "legacy_2"
	existing.note = "Godot version"
	merged.add_entry(existing)
	merged.add_stardust(999)
	var extra := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T10:00:00"))
	extra.id = "godot_extra"
	merged.add_entry(extra)
	LegacyMigration.migrate(raw, merged)
	t.eq(merged.entries.size(), 4, "merge union")
	for entry in merged.entries:
		if entry.id == "legacy_2":
			t.eq(entry.note, "Godot version", "godot wins conflict")
	t.eq(merged.stardust_balance, 999, "wallet max")

	var stringly := MoodStore.new()
	stringly.memory_only = true
	stringly.reset()
	var string_raw = raw.duplicate()
	string_raw["flutter.settings_sound_enabled"] = "0"
	string_raw["flutter.settings_haptics_enabled"] = "1"
	var string_result := LegacyMigration.migrate(string_raw, stringly)
	t.eq(string_result.errors.size(), 0, "string bools no errors")
	t.eq(stringly.sound_enabled, false, "string 0 is false")
	t.eq(stringly.haptics_enabled, true, "string 1 is true")

	var broken := MoodStore.new()
	broken.memory_only = true
	broken.reset()
	var broken_result := LegacyMigration.migrate({"flutter.mood_entries": "{broken"}, broken)
	t.ok(not broken_result.errors.is_empty(), "reports broken json")
	t.eq(broken.entries.size(), 0, "broken leaves store empty")

	s.free()
	merged.free()
	stringly.free()
	broken.free()
