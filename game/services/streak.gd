class_name Streak

## Серия дней с хотя бы одной записью. Считается по локальным дням.


static func compute(entries: Array, now: Dictionary) -> Dictionary:
	if entries.is_empty():
		return {"current": 0, "longest": 0}

	var days := {}
	for entry in entries:
		days[DateUtils.day_key(DateUtils.parse_iso(entry.timestamp))] = true

	var keys: Array = days.keys()
	keys.sort()

	var longest := 0
	var run := 0
	var previous := ""
	for key in keys:
		if previous != "" and DateUtils.epoch(DateUtils.parse_iso(key)) - DateUtils.epoch(DateUtils.parse_iso(previous)) == 86400:
			run += 1
		else:
			run = 1
		longest = maxi(longest, run)
		previous = key

	var cursor := DateUtils.day_start(now)
	if not days.has(DateUtils.day_key(cursor)):
		cursor = DateUtils.add_days(cursor, -1)
		if not days.has(DateUtils.day_key(cursor)):
			return {"current": 0, "longest": longest}

	var current := 0
	while days.has(DateUtils.day_key(cursor)):
		current += 1
		cursor = DateUtils.add_days(cursor, -1)

	return {"current": current, "longest": longest}
