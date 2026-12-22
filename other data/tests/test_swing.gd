extends RefCounted

func run(t) -> void:
	var store := MoodStore.new()
	store.memory_only = true
	store.reset()

	t.eq(store.swing_best, 0, "no best yet")
	t.eq(store.swing_runs.size(), 0, "no runs yet")
	t.eq(store.swing_history.size(), 0, "no history yet")

	store.add_swing_run(10, "2026-12-07T10:00:00")
	store.add_swing_run(50, "2026-12-07T11:00:00")
	store.add_swing_run(20, "2026-12-07T12:00:00")
	t.eq(store.swing_runs.size(), 3, "three runs")
	t.eq(int(store.swing_runs[0].score), 50, "best first")
	t.eq(int(store.swing_runs[2].score), 10, "worst last")
	t.eq(store.swing_history.size(), 3, "history kept")
	t.eq(str(store.swing_history[0].date), "2026-12-07T12:00:00", "history newest first")

	store.set_swing_best(50)
	store.add_swing_run(50, "2026-12-07T13:00:00")
	t.eq(int(store.swing_runs[0].score), 50, "ties stay")
	store.set_swing_best(30)
	t.eq(store.swing_best, 50, "best never drops")

	t.ok(not store.game_owned.has("skin_joy"), "skin not owned")
	store.own_game_item("skin_joy")
	t.ok(store.game_owned.has("skin_joy"), "skin owned")
	var skin := SwingShopCatalog.selected(store, "skin")
	store.game_selected["skin"] = "skin_joy"
	t.eq(SwingShopCatalog.selected(store, "skin").id, "skin_joy", "skin selected")
	t.eq(SwingShopCatalog.selected(store, "trail").id, "trail_gold", "trail default")
	t.eq(skin.id, "skin_neutral", "skin default")

	var data := store.to_dict()
	t.eq(data.swing_runs.size(), 4, "runs serialized")
	t.eq(data.swing_history.size(), 4, "history serialized")
	t.ok(data.game_owned.has("skin_joy"), "owned serialized")

	store.reset()
	t.eq(store.swing_runs.size(), 0, "runs reset")
	t.eq(store.swing_history.size(), 0, "history reset")
	t.eq(store.game_owned.size(), 0, "owned reset")
	test_ball_control(t)
	test_lucky_drop(t)
	test_pegs(t)


func test_ball_control(t) -> void:
	var control = load("res://game/scripts/game/ball_control.gd")
	if control == null:
		t.ok(false, "BallControl exists")
		return
	t.ok(control.MAX_FALL_SPEED >= 5000.0, "fall speed cap is very high")
	t.nearly(control.clamp_fall_speed(control.MAX_FALL_SPEED + 500.0), control.MAX_FALL_SPEED, 0.01, "fall speed clamped to cap")
	t.nearly(control.clamp_fall_speed(1200.0), 1200.0, 0.01, "normal fall speed untouched")
	t.nearly(control.horizontal_velocity(0.0, 0, 0.1), 0.0, 0.01, "idle keeps zero")
	t.nearly(control.horizontal_velocity(420.0, 0, 0.1), 0.0, 0.01, "release decays to zero")
	t.nearly(control.horizontal_velocity(0.0, 1, 1.0), control.MAX_SPEED, 0.01, "right reaches max")
	t.nearly(control.horizontal_velocity(0.0, -1, 1.0), -control.MAX_SPEED, 0.01, "left reaches max")
	t.nearly(control.horizontal_velocity(control.MAX_SPEED, 1, 0.1), control.MAX_SPEED, 0.01, "clamps at max")
	t.eq(control.direction(true, false), -1, "left direction")
	t.eq(control.direction(false, true), 1, "right direction")
	t.eq(control.direction(true, true), 0, "both arrows cancel")
	t.eq(control.direction(false, false), 0, "no arrows idle")
	t.ok(control.MAX_SPEED >= 1300.0, "horizontal speed raised")
	var nudge: Vector2 = control.unstuck_velocity(Vector2.ZERO)
	t.ok(nudge.y >= 600.0, "stuck ball pushed down")
	t.ok(absf(nudge.x) >= 100.0, "stuck ball pushed sideways")
	t.eq(control.unstuck_velocity(Vector2(500.0, 100.0)).x, 500.0, "existing sideways speed kept")


func test_lucky_drop(t) -> void:
	var lucky := MoodStore.new()
	lucky.memory_only = true
	lucky.reset()
	t.eq(lucky.lucky_chips, 0, "no chips yet")
	t.eq(lucky.add_lucky_chips(12), 12, "chips added")
	t.eq(lucky.spend_lucky_chips(5), 7, "chips spent")
	t.eq(lucky.spend_lucky_chips(99), -1, "not enough chips")
	t.eq(int(lucky.to_dict().lucky_chips), 7, "chips serialized")

	var model = load("res://game/model/lucky_drop_model.gd")
	t.ok(model != null, "LuckyDropModel exists")
	if model == null:
		return
	t.eq(model.labels_for(model.COST).size(), 9, "nine prize bins")
	t.eq(model.COST, 5, "one drop costs five chips")
	model.apply(lucky, 1, model.COST)
	t.eq(lucky.lucky_chips, 12, "prize adds chips")
	model.apply(lucky, 4, model.COST)
	t.eq(lucky.stardust_balance, 25, "prize adds stardust")
	model.apply(lucky, 6, model.COST)
	t.ok(lucky.game_owned.has("trail_teal"), "prize unlocks trail")
	model.apply(lucky, 8, model.COST)
	t.eq(lucky.lucky_chips, 62, "jackpot adds chips")
	t.eq(lucky.stardust_balance, 225, "jackpot adds stardust")
	t.eq(model.BETS.size(), 4, "four bet sizes")
	t.eq(model.labels_for(10)[1], "+10◈", "labels scale with bet")
	var high := MoodStore.new()
	high.memory_only = true
	high.reset()
	model.apply(high, 1, 10)
	t.eq(high.lucky_chips, 10, "double bet doubles chip prize")
	t.ok(SwingShopCatalog.items_for("trail").size() >= 7, "more trails in shop")


func test_pegs(t) -> void:
	var peg := SwingPeg.new()
	peg._ready()
	t.ok(peg.physics_material_override.bounce >= 0.9, "peg bounce is bouncy")
	peg.free()
