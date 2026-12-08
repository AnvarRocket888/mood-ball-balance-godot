class_name LuckyDropModel

const COST := 5
const BETS := [5, 10, 20, 50]


static func labels_for(bet: int) -> Array[String]:
	var scale := _scale(bet)
	var out: Array[String] = [
		"0",
		"+%d◈" % _scaled(5, scale),
		"+%d◈" % _scaled(10, scale),
		"+%d◈" % _scaled(20, scale),
		"+%d✦" % _scaled(25, scale),
		"+%d✦" % _scaled(50, scale),
		"TRAIL",
		"+%d✦" % _scaled(100, scale),
		"JACK",
	]
	return out


static func apply(store: MoodStore, bin_index: int, bet: int = COST) -> String:
	var scale := _scale(bet)
	match clampi(bin_index, 0, 8):
		1:
			var chips := _scaled(5, scale)
			store.add_lucky_chips(chips)
			return "+%d chips" % chips
		2:
			var chips := _scaled(10, scale)
			store.add_lucky_chips(chips)
			return "+%d chips" % chips
		3:
			var chips := _scaled(20, scale)
			store.add_lucky_chips(chips)
			return "+%d chips" % chips
		4:
			var dust := _scaled(25, scale)
			store.add_stardust(dust)
			return "+%d Stardust" % dust
		5:
			var dust := _scaled(50, scale)
			store.add_stardust(dust)
			return "+%d Stardust" % dust
		6:
			if not store.game_owned.has("trail_teal"):
				store.own_game_item("trail_teal")
				return "Teal trail unlocked"
			var chips := _scaled(15, scale)
			store.add_lucky_chips(chips)
			return "+%d chips" % chips
		7:
			var dust := _scaled(100, scale)
			store.add_stardust(dust)
			return "+%d Stardust" % dust
		8:
			var chips := _scaled(50, scale)
			var dust := _scaled(200, scale)
			store.add_lucky_chips(chips)
			store.add_stardust(dust)
			return "JACKPOT! +%d chips +%d Stardust" % [chips, dust]
		_:
			return "Nothing"


static func _scale(bet: int) -> float:
	return maxf(1.0, float(bet) / float(COST))


static func _scaled(base: int, scale: float) -> int:
	return maxi(1, int(round(float(base) * scale)))
