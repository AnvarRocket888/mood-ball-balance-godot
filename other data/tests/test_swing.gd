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
	test_pads_and_pegs(t)


func test_pads_and_pegs(t) -> void:
	var pad := SwingPad.new()
	t.root.add_child(pad)
	var caught: Array = []
	pad.caught.connect(func(_pad): caught.append(true))
	t.ok(pad.armed, "pad armed")
	pad.capture()
	t.ok(not pad.armed, "pad disarmed after capture")
	pad.capture()
	t.eq(caught.size(), 1, "pad cannot recapture while armed is false")
	pad.armed = true
	pad.capture()
	t.eq(caught.size(), 2, "pad rearmed")
	pad.queue_free()

	var peg := SwingPeg.new()
	t.root.add_child(peg)
	t.ok(peg.physics_material_override.bounce < 0.8, "peg bounce is soft")
	peg.queue_free()
