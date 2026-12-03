class_name MoodTags

## Контекстные теги записи. Имена — строки, как во Flutter.

const NAMES := ["work", "sleep", "family", "friends", "health", "exercise", "money", "weather"]

const LABELS := {
	"work": "Work",
	"sleep": "Sleep",
	"family": "Family",
	"friends": "Friends",
	"health": "Health",
	"exercise": "Exercise",
	"money": "Money",
	"weather": "Weather",
}

## Codepoints из CupertinoIcons (cupertino_icons 1.0.8).
const ICONS := {
	"work": 0xf5a2,
	"sleep": 0xf71d,
	"family": 0xf6ca,
	"friends": 0xf741,
	"health": 0xf443,
	"exercise": 0xf598,
	"money": 0xf8e9,
	"weather": 0xf5fb,
}


static func all() -> Array[String]:
	return NAMES.duplicate()


static func label(name: String) -> String:
	return LABELS.get(name, name)


static func icon_code(name: String) -> int:
	return ICONS.get(name, 0)
