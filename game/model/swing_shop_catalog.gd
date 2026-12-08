class_name SwingShopCatalog

const CATEGORIES := ["skin", "trail", "background"]
const LABELS := {"skin": "Ball", "trail": "Trail", "background": "Backdrop"}

const ITEMS := [
	{"id": "skin_neutral", "category": "skin", "label": "Classic", "price": 0, "asset": "res://game/assets/images/emotions/ball_neutral.png"},
	{"id": "skin_joy", "category": "skin", "label": "Joy", "price": 80, "asset": "res://game/assets/images/emotions/ball_joy.png"},
	{"id": "skin_calm", "category": "skin", "label": "Calm", "price": 80, "asset": "res://game/assets/images/emotions/ball_calm.png"},
	{"id": "skin_anger", "category": "skin", "label": "Anger", "price": 80, "asset": "res://game/assets/images/emotions/ball_anger.png"},
	{"id": "skin_interest", "category": "skin", "label": "Interest", "price": 120, "asset": "res://game/assets/images/emotions/ball_interest.png"},
	{"id": "trail_gold", "category": "trail", "label": "Gold", "price": 0, "color": "f5a93a"},
	{"id": "trail_teal", "category": "trail", "label": "Teal", "price": 60, "color": "22c2be"},
	{"id": "trail_pink", "category": "trail", "label": "Pink", "price": 60, "color": "c41f8c"},
	{"id": "trail_mint", "category": "trail", "label": "Mint", "price": 80, "color": "5ee0a0"},
	{"id": "trail_ice", "category": "trail", "label": "Ice", "price": 80, "color": "8bd8ff"},
	{"id": "trail_ember", "category": "trail", "label": "Ember", "price": 100, "color": "ff7a45"},
	{"id": "trail_violet", "category": "trail", "label": "Violet", "price": 100, "color": "9b6cff"},
	{"id": "trail_lime", "category": "trail", "label": "Lime", "price": 120, "color": "b6ff4d"},
	{"id": "bg_horizon", "category": "background", "label": "Horizon", "price": 0, "asset": "res://game/assets/images/backgrounds/background_nebula_horizon.png"},
	{"id": "bg_soft", "category": "background", "label": "Soft Nebula", "price": 80, "asset": "res://game/assets/images/backgrounds/background_nebula_soft.png"},
]

const DEFAULTS := {
	"skin": "skin_neutral",
	"trail": "trail_gold",
	"background": "bg_horizon",
}


static func by_id(id: String) -> Dictionary:
	for item in ITEMS:
		if item.id == id:
			return item
	return {}


static func items_for(category: String) -> Array:
	var out: Array = []
	for item in ITEMS:
		if item.category == category:
			out.append(item)
	return out


static func selected(store: MoodStore, category: String) -> Dictionary:
	var id: String = store.game_selected.get(category, DEFAULTS[category])
	return by_id(id) if not by_id(id).is_empty() else by_id(DEFAULTS[category])
