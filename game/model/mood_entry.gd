class_name MoodEntry

## Одна запись настроения. Поля — snake_case, JSON-ключи — как во Flutter.

var id := ""
var emotion := ""
var intensity := 0.0
var timestamp := ""
var note := ""
var tags: Array[String] = []
var photo_path := ""
var voice_note_path := ""


static func create(emotion_name: String, value: float, now: Dictionary = {}) -> MoodEntry:
	var e := MoodEntry.new()
	e.id = _new_id()
	e.emotion = emotion_name
	e.intensity = clampf(value, 0.0, 1.0)
	e.timestamp = DateUtils.to_iso(now if not now.is_empty() else Time.get_datetime_dict_from_system())
	return e


static func _new_id() -> String:
	var micros := int(Time.get_unix_time_from_system() * 1000000.0)
	return "%d_%d" % [micros, Time.get_ticks_usec() % 1000]


func signed_value() -> float:
	return intensity if Emotion.is_positive(emotion) else -intensity


func intensity_bucket() -> String:
	if intensity < 0.34:
		return "mild"
	if intensity < 0.67:
		return "moderate"
	return "strong"


func to_dict() -> Dictionary:
	return {
		"id": id,
		"emotion": emotion,
		"intensity": intensity,
		"timestamp": timestamp,
		"note": null if note.is_empty() else note,
		"tags": tags.duplicate(),
		"photoPath": null if photo_path.is_empty() else photo_path,
		"voiceNotePath": null if voice_note_path.is_empty() else voice_note_path,
	}


static func from_dict(d: Dictionary) -> MoodEntry:
	var e := MoodEntry.new()
	e.id = str(d.get("id", ""))
	e.emotion = str(d.get("emotion", "joy"))
	e.intensity = float(d.get("intensity", 0.0))
	e.timestamp = str(d.get("timestamp", "1970-01-01T00:00:00"))
	e.note = _string_or_empty(d.get("note"))
	e.photo_path = _string_or_empty(d.get("photoPath"))
	e.voice_note_path = _string_or_empty(d.get("voiceNotePath"))
	var raw_tags = d.get("tags", [])
	if raw_tags is Array:
		for tag in raw_tags:
			e.tags.append(str(tag))
	return e


static func _string_or_empty(value) -> String:
	return "" if value == null else str(value)


func copy_with(changes: Dictionary) -> MoodEntry:
	var e := MoodEntry.new()
	e.id = id
	e.emotion = emotion
	e.intensity = intensity
	e.timestamp = timestamp
	e.note = changes.get("note", note)
	var next_tags = changes.get("tags", tags)
	e.tags = next_tags.duplicate()
	e.photo_path = "" if changes.get("clear_photo", false) else changes.get("photo_path", photo_path)
	e.voice_note_path = "" if changes.get("clear_voice_note", false) else changes.get("voice_note_path", voice_note_path)
	return e
