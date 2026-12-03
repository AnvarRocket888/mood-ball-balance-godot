class_name DemoDataService

## Детерминированное наполнение для скриншотов App Store.

const NOTES := [
	"Good call cutting that meeting short.",
	"Slept badly, felt it by noon.",
	"Long walk after dinner helped a lot.",
	"Coffee with an old friend — needed that.",
	"Deadline stress finally eased off.",
	"Quiet morning, nothing eventful.",
	"Small win at work, felt proud of it.",
	"Rain all day, stayed in and read.",
	"Argument this morning is still sitting with me.",
	"Family dinner ran long, in a good way.",
]

const WEIGHTED := [
	"joy", "joy", "joy", "calm", "calm", "calm", "gratitude", "gratitude",
	"interest", "interest", "sadness", "sadness", "anxiety", "anxiety",
	"anger", "fear",
]


static func seed(store: MoodStore, now: Dictionary = {}) -> void:
	store.reset()
	var today := now if not now.is_empty() else Time.get_datetime_dict_from_system()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var entries: Array = []
	var counter := 0

	for offset in range(41, -1, -1):
		var day := DateUtils.add_days(today, -offset)
		if offset == 0:
			entries.append(_entry(day, 8, 45, _pick_emotion(rng), 0.35 + rng.randf() * 0.6, counter, 1))
			counter += 1
			entries.append(_entry(day, 14, 20, _pick_emotion(rng), 0.35 + rng.randf() * 0.6, counter, 0))
			counter += 1
			entries.append(_entry(day, 21, 10, _pick_emotion(rng), 0.35 + rng.randf() * 0.6, counter, 1, true))
			counter += 1
			continue

		var recent := offset <= 11
		if not recent and rng.randf() < 0.15:
			continue
		var count := 1 + rng.randi_range(0, 2 if recent else 1)
		for i in count:
			var hour := rng.randi_range(7, 21)
			var note := rng.randf() < 0.25
			var tag_count := 1 if rng.randf() < 0.5 else 0
			entries.append(_entry(day, hour, rng.randi_range(0, 59), _pick_emotion(rng), 0.35 + rng.randf() * 0.6, counter, tag_count, note))
			counter += 1

	var seen := {}
	for entry in entries:
		seen[entry.emotion] = true
	var extra_day := 45
	for name in Emotion.all():
		if seen.has(name):
			continue
		entries.append(_entry(DateUtils.add_days(today, -extra_day), 13, 0, name, 0.55, counter, 0))
		extra_day += 1
		counter += 1

	for i in 10:
		entries.append(_entry(DateUtils.add_days(today, -(60 + i)), 23, 15, _pick_emotion(rng), 0.5, counter, 0))
		counter += 1
		entries.append(_entry(DateUtils.add_days(today, -(80 + i)), 6, 30, _pick_emotion(rng), 0.5, counter, 0))
		counter += 1

	store.entries.assign(entries)
	store.sort_entries()
	store.stardust_balance = 340
	store.stardust_total_earned = 1380
	store.shop_unlocked.assign(["aura_aurora", "backdrop_horizon", "string_gold", "landscape_sunrise"])
	store.shop_selected = {}
	for category in ShopCatalog.CATEGORIES:
		store.shop_selected[category] = ShopCatalog.default_id(category)
	for id in ["aura_aurora", "backdrop_horizon", "string_gold", "landscape_sunrise"]:
		store.shop_selected[ShopCatalog.by_id(id).category] = id
	store.atlas_unlocked.assign(["quiet_anchor", "ember_drift", "hollow_tide", "glass_horizon", "slow_bloom"])
	store.quests_claimed.clear()
	for id in ["check_in", "three_checkins", "add_note"]:
		store.quests_claimed.append(QuestService.key_for(today, id))
	store.sound_enabled = true
	store.haptics_enabled = true
	store.entries_changed.emit()
	store.wallet_changed.emit()
	store.shop_changed.emit()
	store.quests_changed.emit()
	store.atlas_changed.emit()
	store.settings_changed.emit()
	store.save()


static func _pick_emotion(rng: RandomNumberGenerator) -> String:
	return WEIGHTED[rng.randi_range(0, WEIGHTED.size() - 1)]


static func _entry(day: Dictionary, hour: int, minute: int, emotion: String, intensity: float, counter: int, tag_count: int, with_note := false) -> MoodEntry:
	var e := MoodEntry.new()
	e.id = "demo_%d" % counter
	e.emotion = emotion
	e.intensity = intensity
	e.timestamp = DateUtils.to_iso({
		"year": day.year, "month": day.month, "day": day.day,
		"hour": hour, "minute": minute, "second": 0,
	})
	if with_note:
		e.note = NOTES[counter % NOTES.size()]
	for i in tag_count:
		e.tags.append(MoodTags.all()[(counter + i) % MoodTags.all().size()])
	return e
