class_name ShopCatalog

## Косметика магазина. ID, категории и цены — дословно из Flutter.

const CATEGORIES := ["ballAura", "backdrop", "stringGlow", "landscapePalette"]

const CATEGORY_LABELS := {
	"ballAura": "Ball Aura",
	"backdrop": "Now Backdrop",
	"stringGlow": "String Glow",
	"landscapePalette": "Landscape Palette",
}

const ITEMS := [
	{"id": "aura_classic", "category": "ballAura", "label": "Classic", "price": 0},
	{"id": "aura_aurora", "category": "ballAura", "label": "Aurora", "price": 120},
	{"id": "aura_ember", "category": "ballAura", "label": "Ember", "price": 120},
	{"id": "aura_moonlight", "category": "ballAura", "label": "Moonlight", "price": 150},
	{"id": "backdrop_soft", "category": "backdrop", "label": "Soft Nebula", "price": 0},
	{"id": "backdrop_horizon", "category": "backdrop", "label": "Horizon", "price": 100},
	{"id": "string_classic", "category": "stringGlow", "label": "Classic", "price": 0},
	{"id": "string_gold", "category": "stringGlow", "label": "Gold", "price": 120},
	{"id": "string_frost", "category": "stringGlow", "label": "Frost", "price": 120},
	{"id": "landscape_classic", "category": "landscapePalette", "label": "Classic", "price": 0},
	{"id": "landscape_sunrise", "category": "landscapePalette", "label": "Sunrise", "price": 150},
	{"id": "landscape_deepsea", "category": "landscapePalette", "label": "Deep Sea", "price": 150},
]


static func by_id(id: String) -> Dictionary:
	for item in ITEMS:
		if item.id == id:
			return item
	return {}


static func items_for(category: String) -> Array:
	return ITEMS.filter(func(item): return item.category == category)


static func default_id(category: String) -> String:
	for item in ITEMS:
		if item.category == category and item.price == 0:
			return item.id
	return ""
