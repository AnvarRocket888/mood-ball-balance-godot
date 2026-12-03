class_name Achievements

## 8 достижений, вычисляемых на лету. Ничего не хранится.

const DEFINITIONS := [
	{"id": "first_light", "title": "First Light", "description": "Log your first mood.", "icon": 0xf7e8},
	{"id": "full_spectrum", "title": "Full Spectrum", "description": "Log all 8 moods at least once.", "icon": 0xf5ed},
	{"id": "steady_orbit", "title": "Steady Orbit", "description": "Reach a 7-day streak.", "icon": 0xf673},
	{"id": "deep_orbit", "title": "Deep Orbit", "description": "Reach a 30-day streak.", "icon": 0xf66f},
	{"id": "century", "title": "Century", "description": "Log 100 moods in total.", "icon": 0xf6c4},
	{"id": "stargazer", "title": "Stargazer", "description": "Earn 500 Stardust in total.", "icon": 0xf821},
	{"id": "night_owl", "title": "Night Owl", "description": "Log 10 moods between 10pm and 5am.", "icon": 0xf71b},
	{"id": "early_bird", "title": "Early Bird", "description": "Log 10 moods between 5am and 8am.", "icon": 0xf83f},
]


static func evaluate(entries: Array, total_stardust_earned: int) -> Array:
	var distinct := {}
	var night_count := 0
	var early_count := 0
	for entry in entries:
		distinct[entry.emotion] = true
		var hour: int = DateUtils.parse_iso(entry.timestamp).hour
		if hour >= 22 or hour < 5:
			night_count += 1
		if hour >= 5 and hour < 8:
			early_count += 1

	var streak := Streak.compute(entries, Time.get_datetime_dict_from_system())
	var unlocked := {
		"first_light": not entries.is_empty(),
		"full_spectrum": distinct.size() == Emotion.all().size(),
		"steady_orbit": streak.longest >= 7,
		"deep_orbit": streak.longest >= 30,
		"century": entries.size() >= 100,
		"stargazer": total_stardust_earned >= 500,
		"night_owl": night_count >= 10,
		"early_bird": early_count >= 10,
	}

	var out: Array = []
	for definition in DEFINITIONS:
		out.append({
			"id": definition.id,
			"title": definition.title,
			"description": definition.description,
			"icon": definition.icon,
			"unlocked": unlocked[definition.id],
		})
	return out
