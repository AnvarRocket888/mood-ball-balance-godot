class_name LuckyDropModel

const COST := 5
const LABELS := ["0", "+5◈", "+10◈", "+20◈", "+25✦", "+50✦", "TRAIL", "+100✦", "JACK"]


static func apply(store: MoodStore, bin_index: int) -> String:
	match clampi(bin_index, 0, LABELS.size() - 1):
		1:
			store.add_lucky_chips(5)
			return "+5 chips"
		2:
			store.add_lucky_chips(10)
			return "+10 chips"
		3:
			store.add_lucky_chips(20)
			return "+20 chips"
		4:
			store.add_stardust(25)
			return "+25 Stardust"
		5:
			store.add_stardust(50)
			return "+50 Stardust"
		6:
			if not store.game_owned.has("trail_teal"):
				store.own_game_item("trail_teal")
				return "Teal trail unlocked"
			store.add_lucky_chips(15)
			return "+15 chips"
		7:
			store.add_stardust(100)
			return "+100 Stardust"
		8:
			store.add_lucky_chips(50)
			store.add_stardust(200)
			return "JACKPOT! +50 chips +200 Stardust"
		_:
			return "Nothing"
