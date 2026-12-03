extends RefCounted


func run(t) -> void:
	var day := DateUtils.parse_iso("2026-12-03T00:00:00")
	var a := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T06:00:00"))
	var b := MoodEntry.create("sadness", 1.0, DateUtils.parse_iso("2026-12-03T18:00:00"))
	var pts := WaveModel.points([a, b], day)
	t.eq(pts.size(), 2, "two points")
	t.nearly(pts[0].x, 6.0 / 24.0, 0.001, "x axis")
	t.nearly(pts[1].y, -1.0, 0.001, "signed y")
	t.eq(pts[0].color, Emotion.color("joy"), "point color")

	var groups := WaveModel.group_by_day([a, b])
	t.eq(groups.size(), 1, "one day")
	t.eq(groups[0].entries.size(), 2, "two entries")

	var week := WaveModel.daily_averages([a, b], DateUtils.start_of_week(day))
	t.nearly(week[3], -0.25, 0.001, "thursday avg")
	t.eq(week[0], null, "monday empty")

	t.eq(WaveModel.filter([a, b], "joy").size(), 1, "filter joy")
	t.eq(WaveModel.filter([a, b], "").size(), 2, "filter all")

	var sample := MoodEntry.create("joy", 0.6, DateUtils.parse_iso("2026-12-03T09:00:00"))
	sample.note = "row note"
	var row = EntryRow.new()
	t.root.add_child(row)
	row.setup(sample)
	t.eq(row.title_text(), "Joy · Moderate", "row title")
	row.queue_free()

	for path in [
		"res://game/scenes/tabs/wave.tscn",
		"res://game/scenes/screens/history.tscn",
		"res://game/scenes/screens/entry_detail.tscn",
	]:
		t.ok(load(path) != null, "loads " + path)
