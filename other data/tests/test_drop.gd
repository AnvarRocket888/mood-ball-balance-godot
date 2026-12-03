extends RefCounted


func run(t) -> void:
	t.eq(DropModel.REWARDS.size(), 9, "9 bins")
	t.eq(DropModel.reward_for(0), 15, "left edge")
	t.eq(DropModel.reward_for(4), 1, "center")
	t.eq(DropModel.reward_for(8), 15, "right edge")
	t.eq(DropModel.reward_for(99), 15, "clamped")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p := DropModel.path(rng)
	t.eq(p.size(), 8, "8 rows")
	t.ok(DropModel.bin_for(p) >= 0 and DropModel.bin_for(p) <= 8, "bin range")
	t.eq(DropModel.bin_for([0, 0, 0, 0, 0, 0, 0, 0]), 0, "all left")
	t.eq(DropModel.bin_for([1, 1, 1, 1, 1, 1, 1, 1]), 8, "all right")
	var scene = load("res://game/scenes/screens/drop.tscn")
	t.ok(scene != null, "drop scene loads")
