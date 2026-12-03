class_name QuestService

## Прогресс ежедневных квестов и ключи claim-состояния.


static func key_for(day: Dictionary, id: String) -> String:
	return DateUtils.to_iso_ms(DateUtils.day_start(day)) + ":" + id


static func progress(id: String, entries: Array) -> int:
	match id:
		"check_in":
			return mini(entries.size(), 1)
		"three_checkins":
			return mini(entries.size(), 3)
		"add_note":
			for entry in entries:
				if not entry.note.strip_edges().is_empty():
					return 1
			return 0
		"add_tag":
			for entry in entries:
				if not entry.tags.is_empty():
					return 1
			return 0
	return 0


static func target(id: String) -> int:
	return 3 if id == "three_checkins" else 1


static func is_complete(id: String, entries: Array) -> bool:
	return progress(id, entries) >= target(id)
