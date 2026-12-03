extends RefCounted


func run(t) -> void:
	var s := MoodStore.new()
	s.memory_only = true
	s.reset()
	var text := BackupService.export_text(s)
	var d: Dictionary = JSON.parse_string(text)
	t.eq(d.version, 1, "version")
	t.ok(d.has("entries") and d.has("selectedItems"), "schema")
	t.eq(d.entries.size(), 0, "empty entries")

	var bad := BackupService.parse("{oops")
	t.ok(not bad.ok, "rejects bad json")
	t.ok(not BackupService.parse("[]").ok, "rejects non-object")
	t.ok(not BackupService.parse("{\"entries\": 3}").ok, "rejects bad entries")
	t.ok(not BackupService.parse("{\"entries\": [], \"selectedItems\": null}").ok, "rejects null selectedItems")
	t.ok(not BackupService.parse("{\"entries\": [], \"stardustBalance\": \"x\"}").ok, "rejects bad balance")

	var good := BackupService.parse(FileAccess.get_file_as_string("res://tests/fixtures/flutter_backup.json"))
	t.ok(good.ok, "accepts flutter backup")
	BackupService.apply(s, good.data)
	t.eq(s.entries.size(), 3, "imported entries")
	t.eq(s.entries[0].photo_path, "/var/mobile/Containers/Data/Application/ABC/Documents/moments/fixture_1_photo.jpg", "photo path")
	t.eq(s.stardust_balance, 340, "balance")
	t.eq(s.stardust_total_earned, 1380, "total")
	t.eq(s.shop_unlocked.size(), 2, "shop unlocked")
	t.eq(s.shop_selected["ballAura"], "aura_aurora", "selected")
	t.ok(BackupService.export_text(s).contains("\"photoPath\""), "export camelCase")

	s.quests_claimed.append("q")
	s.atlas_unlocked.append("quiet_anchor")
	var moments_dir := "user://moments"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(moments_dir))
	var media := FileAccess.open("user://moments/test_clear.jpg", FileAccess.WRITE)
	media.store_string("x")
	media.close()
	s.entries[0].photo_path = "user://moments/test_clear.jpg"
	BackupService.clear(s)
	t.ok(not FileAccess.file_exists("user://moments/test_clear.jpg"), "clear deletes media")
	t.eq(s.quests_claimed.size(), 0, "clear quests")
	t.eq(s.atlas_unlocked.size(), 0, "clear atlas")
	t.eq(s.entries.size(), 0, "cleared entries")
	t.eq(s.stardust_balance, 0, "cleared balance")
	t.eq(s.shop_selected["ballAura"], "aura_classic", "defaults restored")

	s.reset()
	DemoDataService.seed(s)
	t.eq(s.stardust_balance, 340, "demo balance")
	t.eq(s.stardust_total_earned, 1380, "demo total")
	t.ok(s.entries.size() >= 42, "demo history")
	t.eq(s.shop_unlocked.size(), 4, "demo shop")
	t.eq(s.atlas_unlocked.size(), 5, "demo atlas")
	t.eq(s.quests_claimed.size(), 3, "demo quests")
	var emotions := {}
	for entry in s.entries:
		emotions[entry.emotion] = true
	t.eq(emotions.size(), 8, "all emotions")
	t.eq(s.entries[0].id.begins_with("demo_"), true, "demo ids")
	var second := MoodStore.new()
	second.memory_only = true
	second.reset()
	DemoDataService.seed(second)
	t.eq(second.entries.size(), s.entries.size(), "deterministic")

	s.free()
	second.free()
