extends RefCounted


func run(t) -> void:
	var now := DateUtils.parse_iso("2026-12-03T12:00:00")
	var e := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-01T12:00:00"))
	t.eq(RetroModel.distinct_days([e]), 1, "distinct")
	t.ok(not RetroModel.week_entries([e], now).is_empty(), "same week")
	t.eq(RetroModel.week_entries([e], DateUtils.parse_iso("2026-12-10T12:00:00")).size(), 0, "other week")
	t.eq(RetroModel.locked([e]), true, "locked with one day")
	t.eq(RetroModel.locked([e, MoodEntry.create("joy", 0.4, DateUtils.parse_iso("2026-12-02T12:00:00")), MoodEntry.create("joy", 0.4, DateUtils.parse_iso("2026-12-03T12:00:00"))]), false, "unlocked with three days")

	var dip := MoodEntry.create("sadness", 0.8, DateUtils.parse_iso("2026-12-01T10:00:00"))
	var peak := MoodEntry.create("joy", 0.9, DateUtils.parse_iso("2026-12-02T10:00:00"))
	var moments := RetroModel.dip_and_peak([e, dip, peak])
	t.eq(moments.dip.id, dip.id, "dip")
	t.eq(moments.peak.id, peak.id, "peak")

	t.eq(StatsModel.emotion_counts([e]).get("joy", 0), 1, "counts")
	t.nearly(StatsModel.average_intensity([e]), 0.5, 0.001, "avg")
	t.eq(StatsModel.active_days([e]), 1, "active days")
	t.eq(StatsModel.top_tags([e], 5).size(), 0, "no tags")
	t.eq(StatsModel.busiest_period([MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T09:00:00"))]), "morning", "busiest")

	t.ok(load("res://game/scenes/tabs/retrospective.tscn") != null, "retro scene")
	t.ok(load("res://game/scenes/screens/stats.tscn") != null, "stats scene")
