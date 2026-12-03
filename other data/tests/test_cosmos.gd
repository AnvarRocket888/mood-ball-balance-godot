extends RefCounted


func run(t) -> void:
	var s := MoodStore.new()
	s.memory_only = true
	s.reset()
	s.add_stardust(200)
	t.ok(s.unlock_item("aura_aurora"), "afford")
	t.eq(s.stardust_balance, 80, "spent")
	t.ok(not s.unlock_item("backdrop_horizon"), "cannot afford")
	t.ok(s.claim_quest(QuestService.key_for(DateUtils.parse_iso("2026-12-03T10:00:00"), "check_in")), "claim")
	t.ok(s.unlock_constellation("quiet_anchor"), "constellation")
	t.eq(s.stardust_balance, 40, "constellation spent")

	var p := StarPath.build(Vector2.ZERO, 10.0)
	t.eq(p.size(), 8, "4-point star")
	t.eq(StarPath.build(Vector2.ZERO, 10.0, 5).size(), 10, "5-point star")
	t.ok(StarPath.build(Vector2.ZERO, 10.0)[0].length() > 0.0, "star radius")

	for path in [
		"res://game/scenes/tabs/cosmos.tscn",
		"res://game/scenes/screens/quests.tscn",
		"res://game/scenes/screens/atlas.tscn",
		"res://game/scenes/screens/settings.tscn",
	]:
		t.ok(load(path) != null, "loads " + path)
	s.free()
