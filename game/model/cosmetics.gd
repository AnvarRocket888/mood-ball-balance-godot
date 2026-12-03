class_name Cosmetics

## Сопоставление выбранного предмета магазина и визуала.

const AURA_TINTS := {
	"aura_aurora": Color("4fd1c5"),
	"aura_ember": Color("ff7a45"),
	"aura_moonlight": Color("cbd5f5"),
}

const STRING_COLORS := {
	"string_gold": Color("f5c93a"),
	"string_frost": Color("8ed2e8"),
}

const BACKDROPS := {
	"backdrop_horizon": "res://game/assets/images/backgrounds/background_nebula_horizon.png",
}

const CLASSIC_BACKDROP := "res://game/assets/images/backgrounds/background_nebula_soft.png"

const LANDSCAPES := {
	"landscape_classic": ["f5a93c", "c41f8c", "2e7fe0"],
	"landscape_sunrise": ["ffd37a", "ff8a65", "6a3dbe"],
	"landscape_deepsea": ["22c2be", "2e7fe0", "0b1f4d"],
}


static func aura_tint(item_id: String) -> Variant:
	return AURA_TINTS.get(item_id, null)


static func string_color(item_id: String) -> Variant:
	return STRING_COLORS.get(item_id, null)


static func backdrop_asset(item_id: String) -> String:
	return BACKDROPS.get(item_id, CLASSIC_BACKDROP)


static func landscape_palette(item_id: String) -> Array[Color]:
	var out: Array[Color] = []
	for hex in LANDSCAPES.get(item_id, LANDSCAPES["landscape_classic"]):
		out.append(Color(hex))
	return out
