extends RefCounted


func run(t) -> void:
	var day := DateUtils.parse_iso("2026-12-03T10:00:00")
	var e1 := MoodEntry.create("joy", 0.5, day)
	var e2 := MoodEntry.create("joy", 0.5, DateUtils.add_days(day, 1))
	t.eq(QuestService.key_for(day, "check_in"), "2026-12-03T00:00:00.000:check_in", "quest key")
	t.eq(QuestService.progress("check_in", [e1]), 1, "quest progress")
	t.eq(QuestService.progress("three_checkins", [e1, e1, e1]), 3, "3 checkins")
	t.ok(QuestService.is_complete("three_checkins", [e1, e1, e1]), "3 checkins complete")
	t.ok(not QuestService.is_complete("three_checkins", [e1]), "not complete")

	var s := Streak.compute([e1, e2], DateUtils.add_days(day, 1))
	t.eq(s.current, 2, "streak current")
	t.eq(s.longest, 2, "streak longest")
	t.eq(Streak.compute([], day).current, 0, "empty streak")
	t.eq(Streak.compute([e1], DateUtils.add_days(day, 3)).current, 0, "stale streak")

	var all_emotions: Array = []
	for name in Emotion.all():
		all_emotions.append(MoodEntry.create(name, 0.5, day))
	var achievements := Achievements.evaluate(all_emotions, 0)
	t.eq(achievements.size(), 8, "8 achievements")
	t.eq(_ach(achievements, "first_light").unlocked, true, "first light")
	t.eq(_ach(achievements, "full_spectrum").unlocked, true, "full spectrum")
	t.eq(_ach(achievements, "stargazer").unlocked, false, "stargazer locked")
	t.eq(_ach(Achievements.evaluate(all_emotions, 500), "stargazer").unlocked, true, "stargazer")

	var week: Array = []
	for i in 7:
		week.append(MoodEntry.create("calm", 0.5, DateUtils.add_days(day, i)))
	var streak7 := Achievements.evaluate(week, 0)
	t.eq(_ach(streak7, "steady_orbit").unlocked, true, "7-day streak")
	t.eq(_ach(streak7, "deep_orbit").unlocked, false, "no 30-day streak")

	var night: Array = []
	var morning: Array = []
	for i in 10:
		night.append(MoodEntry.create("calm", 0.5, DateUtils.parse_iso("2026-04-%02dT23:30:00" % (i + 1))))
		morning.append(MoodEntry.create("calm", 0.5, DateUtils.parse_iso("2026-04-%02dT06:30:00" % (i + 1))))
	var night_ach := Achievements.evaluate(night, 0)
	t.eq(_ach(night_ach, "night_owl").unlocked, true, "night owl")
	t.eq(_ach(night_ach, "early_bird").unlocked, false, "early bird locked")
	t.eq(_ach(Achievements.evaluate(morning, 0), "early_bird").unlocked, true, "early bird")

	var today: Array = [
		MoodEntry.create("joy", 0.6, DateUtils.parse_iso("2026-12-03T08:00:00")),
		MoodEntry.create("sadness", 0.8, DateUtils.parse_iso("2026-12-03T14:00:00")),
		MoodEntry.create("calm", 0.3, DateUtils.parse_iso("2026-12-03T20:00:00")),
	]
	var insights := Insights.generate(today, DateUtils.parse_iso("2026-12-03T21:00:00"))
	t.eq(insights.size(), 3, "3 period insights")
	t.ok(insights[0].text.contains("This morning"), "morning text")

	var timing := Insights.generate([
		MoodEntry.create("anxiety", 0.4, DateUtils.parse_iso("2026-11-01T10:00:00")),
		MoodEntry.create("anxiety", 0.5, DateUtils.parse_iso("2026-11-02T12:00:00")),
	], DateUtils.parse_iso("2026-12-03T21:00:00"))
	t.ok(timing.any(func(i): return i.text.contains("between 10:00 and 12:00")), "timing insight")

	var weekend: Array = []
	var weekend_days := [7, 8, 14]
	for i in 3:
		weekend.append(MoodEntry.create("joy", 0.7, DateUtils.parse_iso("2026-11-%02dT12:00:00" % weekend_days[i])))
		weekend.append(MoodEntry.create("sadness", 0.7, DateUtils.parse_iso("2026-11-%02dT12:00:00" % (2 + i))))
	var weekend_insight := Insights.generate(weekend, DateUtils.parse_iso("2026-12-03T21:00:00"))
	t.ok(weekend_insight.any(func(i): return i.text.contains("weekends")), "weekend insight")

	var tagged: Array = []
	for i in 3:
		var e := MoodEntry.create("sadness", 0.9, DateUtils.add_days(day, -i))
		e.tags = ["work"]
		tagged.append(e)
	for i in 3:
		tagged.append(MoodEntry.create("joy", 0.8, DateUtils.add_days(day, -10 - i)))
	var tag_insight := Insights.generate(tagged, DateUtils.parse_iso("2026-12-03T21:00:00"))
	t.ok(tag_insight.any(func(i): return i.text.contains("'Work'")), "tag insight")


func _ach(list: Array, id: String) -> Dictionary:
	for item in list:
		if item.id == id:
			return item
	return {}
