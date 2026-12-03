extends RefCounted


func run(t) -> void:
	var d := DateUtils.parse_iso("2026-12-03T00:00:00.000")
	t.eq(DateUtils.to_iso(d), "2026-12-03T00:00:00", "iso")
	t.eq(DateUtils.to_iso_ms(DateUtils.day_start(d)), "2026-12-03T00:00:00.000", "quest day")
	t.eq(DateUtils.weekday_index(DateUtils.parse_iso("2026-11-30T10:00:00")), 0, "monday")
	t.eq(DateUtils.start_of_week(DateUtils.parse_iso("2026-12-03T10:00:00")).day, 30, "week start")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T04:59:00")), "night", "night")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T05:00:00")), "morning", "morning")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T12:00:00")), "afternoon", "afternoon")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T17:00:00")), "evening", "evening")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T22:00:00")), "night", "late night")
	t.eq(DateUtils.friendly_time(DateUtils.parse_iso("2026-12-03T21:05:00")), "9:05 PM", "12h")
	t.eq(DateUtils.add_days(DateUtils.parse_iso("2026-12-31T10:00:00"), 1).month, 1, "year rollover")
	t.ok(DateUtils.epoch(DateUtils.parse_iso("2026-12-03T10:00:00")) < DateUtils.epoch(DateUtils.parse_iso("2026-12-03T11:00:00")), "epoch order")
	t.eq(AppStrings.TAB_NOW, "Now", "tab string")
	t.eq(AppStrings.check_ins_today(1), "1 check-in today", "check-in singular")
	t.eq(AppStrings.check_ins_today(3), "3 check-ins today", "check-in plural")
	t.eq(AppStrings.streak_days(2), "2 day streak", "streak string")
