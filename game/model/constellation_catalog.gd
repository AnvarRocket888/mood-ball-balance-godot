class_name ConstellationCatalog

## Коллекция Star Atlas. ID, цены, seed и тексты — дословно из Flutter.

const ITEMS := [
	{
		"id": "quiet_anchor", "name": "The Quiet Anchor",
		"flavor": "For the nights that needed steadying.", "price": 40, "seed": 11,
	},
	{
		"id": "ember_drift", "name": "Ember Drift",
		"flavor": "What's left when the anger cools.", "price": 60, "seed": 23,
	},
	{
		"id": "hollow_tide", "name": "Hollow Tide",
		"flavor": "The pull of a low day, and the return after.", "price": 80, "seed": 37,
	},
	{
		"id": "glass_horizon", "name": "Glass Horizon",
		"flavor": "Calm enough to see straight through.", "price": 100, "seed": 42,
	},
	{
		"id": "slow_bloom", "name": "Slow Bloom",
		"flavor": "Gratitude rarely arrives all at once.", "price": 120, "seed": 58,
	},
	{
		"id": "paper_lantern", "name": "Paper Lantern",
		"flavor": "A small light carried through a long night.", "price": 150, "seed": 64,
	},
	{
		"id": "undertow", "name": "Undertow",
		"flavor": "Anxiety has its own current.", "price": 180, "seed": 79,
	},
	{
		"id": "soft_static", "name": "Soft Static",
		"flavor": "The in-between, neither good nor bad.", "price": 220, "seed": 85,
	},
	{
		"id": "long_exhale", "name": "Long Exhale",
		"flavor": "The moment just after relief.", "price": 260, "seed": 93,
	},
	{
		"id": "afterglow", "name": "Afterglow",
		"flavor": "What joy leaves behind.", "price": 300, "seed": 104,
	},
	{
		"id": "tidepool", "name": "Tidepool",
		"flavor": "A quiet pool where feelings settle.", "price": 350, "seed": 118,
	},
	{
		"id": "northbound", "name": "Northbound",
		"flavor": "Interest, pointing somewhere new.", "price": 400, "seed": 131,
	},
]


static func by_id(id: String) -> Dictionary:
	for item in ITEMS:
		if item.id == id:
			return item
	return {}
