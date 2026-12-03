class_name StatsModel

## Метрики полной истории.


static func emotion_counts(entries: Array) -> Dictionary:
	var out := {}
	for entry in entries:
		out[entry.emotion] = int(out.get(entry.emotion, 0)) + 1
	return out


static func average_intensity(entries: Array) -> float:
	if entries.is_empty():
		return 0.0
	var total := 0.0
	for entry in entries:
		total += entry.intensity
	return total / entries.size()


static func active_days(entries: Array) -> int:
	return RetroModel.distinct_days(entries)


static func busiest_period(entries: Array) -> String:
	var counts := {"morning": 0, "afternoon": 0, "evening": 0, "night": 0}
	for entry in entries:
		var period := DateUtils.period(DateUtils.parse_iso(entry.timestamp))
		counts[period] = int(counts[period]) + 1
	var best := "morning"
	for period in ["morning", "afternoon", "evening", "night"]:
		if int(counts[period]) > int(counts[best]):
			best = period
	return best


static func top_tags(entries: Array, limit: int) -> Array:
	var counts := {}
	for entry in entries:
		for tag in entry.tags:
			counts[tag] = int(counts.get(tag, 0)) + 1
	var rows: Array = []
	for tag in counts:
		rows.append({"tag": tag, "count": counts[tag]})
	rows.sort_custom(func(a, b):
		if a.count == b.count:
			return a.tag < b.tag
		return a.count > b.count
	)
	return rows.slice(0, limit)
