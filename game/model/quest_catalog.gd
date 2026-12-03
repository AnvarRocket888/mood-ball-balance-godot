class_name QuestCatalog

## Ежедневные квесты. ID, награды и тексты — дословно из Flutter.

const DEFINITIONS := [
	{
		"id": "check_in",
		"title": "First Light",
		"description": "Log at least one mood today.",
		"reward": 5,
		"icon": 0xf400,
	},
	{
		"id": "three_checkins",
		"title": "Steady Rhythm",
		"description": "Log 3 moods today.",
		"reward": 10,
		"icon": 0xf7bf,
	},
	{
		"id": "add_note",
		"title": "Put It Into Words",
		"description": "Add a note to any entry today.",
		"reward": 8,
		"icon": 0xf37e,
	},
	{
		"id": "add_tag",
		"title": "Name the Cause",
		"description": "Tag any entry today with some context.",
		"reward": 8,
		"icon": 0xf48d,
	},
]


static func by_id(id: String) -> Dictionary:
	for quest in DEFINITIONS:
		if quest.id == id:
			return quest
	return {}
