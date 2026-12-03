class_name Insights

## Наблюдения из записей: 4 правила, как во Flutter.

const PERIODS := ["morning", "afternoon", "evening", "night"]
const PERIOD_LABELS := {
	"morning": "This morning",
	"afternoon": "This afternoon",
	"evening": "This evening",
	"night": "Tonight",
}


static func generate(entries: Array, now: Dictionary) -> Array:
	if entries.is_empty():
		return []
	var out: Array = []
	out.append_array(_today_by_period(entries, now))
	var timing := _most_frequent_timing(entries)
	if not timing.is_empty():
		out.append(timing)
	var weekend := _weekend_vs_weekday(entries)
	if not weekend.is_empty():
		out.append(weekend)
	var tag := _tag_pattern(entries)
	if not tag.is_empty():
		out.append(tag)
	return out


static func _today_by_period(entries: Array, now: Dictionary) -> Array:
	var today: Array = []
	for entry in entries:
		if DateUtils.is_same_day(entry.timestamp, DateUtils.to_iso(now)):
			today.append(entry)
	if today.is_empty():
		return []

	var out: Array = []
	for period in PERIODS:
		var best = null
		for entry in today:
			if DateUtils.period(DateUtils.parse_iso(entry.timestamp)) != period:
				continue
			if best == null or entry.intensity >= best.intensity:
				best = entry
		if best == null:
			continue
		var percent := int(round(best.intensity * 100.0))
		out.append({
			"text": "%s you leaned %s (%d%%)." % [
				PERIOD_LABELS[period], Emotion.label(best.emotion).to_lower(), percent,
			],
			"emotion": best.emotion,
		})
	return out


static func _most_frequent_timing(entries: Array) -> Dictionary:
	var best_name := ""
	var best_list: Array = []
	for name in Emotion.all():
		var list: Array = []
		for entry in entries:
			if entry.emotion == name:
				list.append(entry)
		if list.size() >= 2 and list.size() > best_list.size():
			best_name = name
			best_list = list
	if best_name == "":
		return {}

	var hours: Array = []
	for entry in best_list:
		hours.append(int(DateUtils.parse_iso(entry.timestamp).hour))
	hours.sort()
	var start_hour: int = hours[0]
	var end_hour: int = hours[hours.size() - 1]
	if end_hour == start_hour:
		end_hour = start_hour + 1
	return {
		"text": "Your %s shows up most often between %02d:00 and %02d:00." % [
			Emotion.label(best_name).to_lower(), start_hour, end_hour,
		],
		"emotion": best_name,
	}


static func _weekend_vs_weekday(entries: Array) -> Dictionary:
	var weekend: Array = []
	var weekday: Array = []
	for entry in entries:
		if DateUtils.weekday_index(DateUtils.parse_iso(entry.timestamp)) >= 5:
			weekend.append(entry)
		else:
			weekday.append(entry)
	if weekend.size() < 3 or weekday.size() < 3:
		return {}
	var weekend_avg := _average_signed(weekend)
	var weekday_avg := _average_signed(weekday)
	var diff := weekend_avg - weekday_avg
	if absf(diff) < 0.15:
		return {}
	return {
		"text": "You tend to feel noticeably better on weekends than on weekdays." if diff > 0 else "Weekdays tend to lift your mood more than weekends do.",
		"emotion": "",
	}


static func _tag_pattern(entries: Array) -> Dictionary:
	var by_tag := {}
	for entry in entries:
		for tag in entry.tags:
			if not by_tag.has(tag):
				by_tag[tag] = []
			by_tag[tag].append(entry)
	if by_tag.is_empty():
		return {}

	var overall_avg := _average_signed(entries)
	var best_tag := ""
	var best_diff := 0.0
	var best_avg := 0.0
	for tag in by_tag:
		var list: Array = by_tag[tag]
		if list.size() < 3:
			continue
		var avg := _average_signed(list)
		var diff := absf(avg - overall_avg)
		if diff > best_diff:
			best_diff = diff
			best_tag = tag
			best_avg = avg
	if best_tag == "" or best_diff < 0.18:
		return {}

	var direction := "lighter" if best_avg > overall_avg else "heavier"
	return {
		"text": "Entries tagged '%s' tend to feel %s than the rest." % [MoodTags.label(best_tag), direction],
		"emotion": "",
	}


static func _average_signed(entries: Array) -> float:
	var total := 0.0
	for entry in entries:
		total += entry.signed_value()
	return total / entries.size()
