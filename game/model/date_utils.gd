class_name DateUtils

## Локальные даты приложения. Все вычисления идут по настенным значениям,
## без перевода в UTC: так же, как DateTime во Flutter.

const WEEKDAY_NAMES := [
	"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday",
]

const MONTH_NAMES := [
	"Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
]


static func parse_iso(iso: String) -> Dictionary:
	var s := iso.strip_edges()
	if s.ends_with("Z"):
		s = s.substr(0, s.length() - 1)
	var date_part := s
	var time_part := "00:00:00"
	var split_at := s.find("T")
	if split_at == -1:
		split_at = s.find(" ")
	if split_at != -1:
		date_part = s.substr(0, split_at)
		time_part = s.substr(split_at + 1)

	var date_bits := date_part.split("-")
	var time_bits := time_part.split(":")
	if date_bits.size() < 3:
		date_bits = ["1970", "01", "01"]
	if time_bits.size() < 2:
		time_bits = ["00", "00", "00"]
	var second := 0
	if time_bits.size() > 2:
		second = int(time_bits[2].split(".")[0])

	return {
		"year": int(date_bits[0]),
		"month": int(date_bits[1]),
		"day": int(date_bits[2]),
		"hour": int(time_bits[0]),
		"minute": int(time_bits[1]),
		"second": second,
	}


static func is_valid_iso(value) -> bool:
	if not (value is String) or str(value).strip_edges().length() < 10:
		return false
	var text := str(value).strip_edges()
	var date_bits := text.substr(0, 10).split("-")
	return date_bits.size() == 3 and int(date_bits[0]) > 0


static func to_iso(d: Dictionary) -> String:
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [
		d.year, d.month, d.day, d.hour, d.minute, d.second,
	]


static func to_iso_ms(d: Dictionary) -> String:
	return to_iso(d) + ".000"


static func epoch(d: Dictionary) -> int:
	return Time.get_unix_time_from_datetime_dict({
		"year": d.year, "month": d.month, "day": d.day,
		"hour": d.hour, "minute": d.minute, "second": d.second,
	})


static func day_start(d: Dictionary) -> Dictionary:
	return {
		"year": d.year, "month": d.month, "day": d.day,
		"hour": 0, "minute": 0, "second": 0,
	}


static func day_key(d: Dictionary) -> String:
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


static func add_days(d: Dictionary, n: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(epoch(d) + n * 86400)


static func start_of_week(d: Dictionary) -> Dictionary:
	return add_days(day_start(d), -weekday_index(d))


static func weekday_index(d: Dictionary) -> int:
	var weekday: int = Time.get_datetime_dict_from_unix_time(epoch(d)).weekday
	return (weekday + 6) % 7


static func is_same_day(iso_a: String, iso_b: String) -> bool:
	return day_key(parse_iso(iso_a)) == day_key(parse_iso(iso_b))


static func period(d: Dictionary) -> String:
	if d.hour >= 5 and d.hour < 12:
		return "morning"
	if d.hour >= 12 and d.hour < 17:
		return "afternoon"
	if d.hour >= 17 and d.hour < 22:
		return "evening"
	return "night"


static func friendly_day(iso: String, now: Dictionary) -> String:
	var target := parse_iso(iso)
	var today := day_start(now)
	if day_key(target) == day_key(today):
		return "Today"
	if day_key(target) == day_key(add_days(today, -1)):
		return "Yesterday"
	return "%s, %s %d" % [
		WEEKDAY_NAMES[weekday_index(target)], MONTH_NAMES[target.month - 1], target.day,
	]


static func friendly_time(d: Dictionary) -> String:
	var hour12: int = int(d.hour) % 12
	if hour12 == 0:
		hour12 = 12
	var suffix: String = "AM" if d.hour < 12 else "PM"
	return "%d:%02d %s" % [hour12, d.minute, suffix]


static func short_date(d: Dictionary) -> String:
	return "%s %d" % [MONTH_NAMES[d.month - 1], d.day]


static func weekday_short(d: Dictionary) -> String:
	return WEEKDAY_NAMES[weekday_index(d)].substr(0, 3)
