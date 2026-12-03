class_name RetroModel

## Данные еженедельного обзора.

const MIN_DAYS := 3


static func week_entries(entries: Array, now: Dictionary) -> Array:
	var start := DateUtils.start_of_week(now)
	var end := DateUtils.add_days(start, 7)
	var out: Array = []
	for entry in entries:
		var stamp := DateUtils.parse_iso(entry.timestamp)
		if DateUtils.epoch(stamp) >= DateUtils.epoch(start) and DateUtils.epoch(stamp) < DateUtils.epoch(end):
			out.append(entry)
	return out


static func distinct_days(entries: Array) -> int:
	var days := {}
	for entry in entries:
		days[DateUtils.day_key(DateUtils.parse_iso(entry.timestamp))] = true
	return days.size()


static func locked(week_entries: Array) -> bool:
	return distinct_days(week_entries) < MIN_DAYS


static func dip_and_peak(entries: Array) -> Dictionary:
	var dip = null
	var peak = null
	for entry in entries:
		if entry.signed_value() < -0.1 and (dip == null or entry.signed_value() < dip.signed_value()):
			dip = entry
		if entry.signed_value() > 0.1 and (peak == null or entry.signed_value() > peak.signed_value()):
			peak = entry
	return {"dip": dip, "peak": peak}
