class_name WaveModel

## Точки волны и группировка истории.


static func points(entries: Array, day: Dictionary) -> Array:
	var out: Array = []
	for entry in entries:
		if not DateUtils.is_same_day(entry.timestamp, DateUtils.to_iso(day)):
			continue
		var stamp := DateUtils.parse_iso(entry.timestamp)
		out.append({
			"x": (stamp.hour + stamp.minute / 60.0) / 24.0,
			"y": entry.signed_value(),
			"color": Emotion.color(entry.emotion),
			"entry": entry,
		})
	out.sort_custom(func(a, b): return a.x < b.x)
	return out


static func daily_averages(entries: Array, week_start: Dictionary) -> Array:
	var out: Array = []
	for i in 7:
		var day := DateUtils.add_days(week_start, i)
		var matching: Array = []
		for entry in entries:
			if DateUtils.is_same_day(entry.timestamp, DateUtils.to_iso(day)):
				matching.append(entry)
		if matching.is_empty():
			out.append(null)
		else:
			var total := 0.0
			for entry in matching:
				total += entry.signed_value()
			out.append(total / matching.size())
	return out


static func group_by_day(entries: Array) -> Array:
	var by_day := {}
	for entry in entries:
		var key := DateUtils.day_key(DateUtils.parse_iso(entry.timestamp))
		if not by_day.has(key):
			by_day[key] = []
		by_day[key].append(entry)
	var keys: Array = by_day.keys()
	keys.sort_custom(func(a, b): return a > b)
	var out: Array = []
	for key in keys:
		out.append({"day": key, "entries": by_day[key]})
	return out


static func filter(entries: Array, emotion: String) -> Array:
	if emotion == "":
		return entries.duplicate()
	var out: Array = []
	for entry in entries:
		if entry.emotion == emotion:
			out.append(entry)
	return out
