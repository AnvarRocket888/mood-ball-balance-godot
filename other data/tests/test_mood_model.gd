extends RefCounted


func run(t) -> void:
	t.eq(Emotion.from_angle(0.0), "joy", "zero")
	t.eq(Emotion.from_angle(-22.5), "fear", "left band 1")
	t.eq(Emotion.from_angle(22.5), "calm", "right band 1")
	t.eq(Emotion.from_angle(45.0), "interest", "right band 2")
	t.eq(Emotion.from_angle(90.0), "gratitude", "max")
	t.nearly(Emotion.rest_angle("sadness"), -11.25, 0.01, "rest angle")
	t.eq(Emotion.all().size(), 8, "eight emotions")
	t.eq(Emotion.label("sadness"), "Sadness", "label")
	t.eq(Emotion.is_positive("joy"), true, "positive")
	t.eq(Emotion.is_positive("anger"), false, "negative")

	var e := MoodEntry.create("sadness", 0.7, DateUtils.parse_iso("2026-12-03T10:00:00"))
	t.nearly(e.signed_value(), -0.7, 0.001, "signed")
	t.eq(e.intensity_bucket(), "strong", "bucket strong")
	t.eq(DateUtils.parse_iso(e.timestamp).hour, 10, "timestamp")
	var back := MoodEntry.from_dict(e.to_dict())
	t.eq(back.emotion, "sadness", "roundtrip emotion")
	t.eq(back.timestamp, "2026-12-03T10:00:00", "roundtrip timestamp")
	e.note = "Привет 🌙"
	t.eq(MoodEntry.from_dict(e.to_dict()).note, "Привет 🌙", "unicode note")

	var nulls := MoodEntry.from_dict({
		"id": "x", "emotion": "joy", "intensity": 0.339,
		"timestamp": "2026-12-03T10:00:00", "note": null, "tags": [],
		"photoPath": null, "voiceNotePath": null,
	})
	t.eq(nulls.intensity_bucket(), "mild", "nulls")
	t.eq(nulls.note, "", "null note")
	t.ok(nulls.to_dict().has("photoPath"), "camelCase photo key")
	t.ok(nulls.to_dict().has("voiceNotePath"), "camelCase voice key")
	t.eq(MoodEntry.from_dict({"id": "y", "emotion": "joy", "intensity": 0.5, "timestamp": "2026-12-03T10:00:00"}).tags.size(), 0, "missing tags")

	t.eq(MoodTags.all().size(), 8, "eight tags")
	t.eq(MoodTags.label("work"), "Work", "tag label")
	t.ok(MoodTags.icon_code("weather") > 0, "tag icon")
	t.eq(e.copy_with({"note": "changed"}).note, "changed", "copy note")
	t.eq(e.copy_with({"clear_photo": true}).photo_path, "", "clear photo")
