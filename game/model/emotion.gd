class_name Emotion

## 8 настроений маятника: 4 противоположные пары. Имя эмоции — строка,
## чтобы JSON совпадал с Flutter.

const NAMES := [
	"sadness", "joy", "fear", "calm", "anger", "interest", "anxiety", "gratitude",
]
const AXIS := [0, 0, 1, 1, 2, 2, 3, 3]
const POSITIVE := [false, true, false, true, false, true, false, true]
const LABELS := [
	"Sadness", "Joy", "Fear", "Calm", "Anger", "Interest", "Anxiety", "Gratitude",
]
const COLORS := [
	"2e7fe0", "f5c93a", "6f5ce0", "a79bf5", "e6391b", "22c2be", "5fc1e0", "f5a93c",
]

const BAND_DEGREES := 22.5


static func all() -> Array[String]:
	return NAMES.duplicate()


static func _index(name: String) -> int:
	return NAMES.find(name)


static func label(name: String) -> String:
	var i := _index(name)
	return LABELS[i] if i != -1 else name


static func color(name: String) -> Color:
	var i := _index(name)
	return Color(COLORS[i]) if i != -1 else Color.WHITE


static func axis(name: String) -> int:
	var i := _index(name)
	return AXIS[i] if i != -1 else 0


static func is_positive(name: String) -> bool:
	var i := _index(name)
	return POSITIVE[i] if i != -1 else false


static func ball_asset(name: String) -> String:
	return "res://game/assets/images/emotions/ball_%s.png" % name


static func rest_angle(name: String) -> float:
	var magnitude := BAND_DEGREES * axis(name) + BAND_DEGREES / 2.0
	return magnitude if is_positive(name) else -magnitude


static func from_angle(deg: float) -> String:
	var positive := deg >= 0.0
	var magnitude := clampf(absf(deg), 0.0, 90.0)
	var axis_index := clampi(int(floor(magnitude / BAND_DEGREES)), 0, 3)
	for name in NAMES:
		if axis(name) == axis_index and is_positive(name) == positive:
			return name
	return "joy"
