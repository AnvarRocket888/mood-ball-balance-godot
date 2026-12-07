extends RefCounted


func run(t) -> void:
	var app = load("res://game/scenes/app.tscn").instantiate()
	t.root.add_child(app)
	if app.tab_count() == 0:
		app._ready()
	t.ok(app.has_method("push"), "app push")
	t.ok(app.has_signal("day_changed"), "day_changed signal")
	t.ok(app.has_method("safe_area"), "safe area")
	t.eq(app.tab_count(), 4, "four tabs")
	var before: int = app.tabs[0].stack_size()
	app.push(0, load("res://game/scenes/tabs/wave.tscn"))
	t.eq(app.tabs[0].stack_size(), before + 1, "pushed tab 0")
	t.eq(app.tabs[1].stack_size(), 1, "tab 1 untouched")
	app.pop(0)
	t.eq(app.tabs[0].stack_size(), before, "popped")
	app.set_tab(2)
	t.eq(app.current_tab, 2, "tab switched")
	t.ok(app.play != null, "play exists")
	app._show_play()
	t.ok(app.play.visible, "play visible")
	app._show_journal(0)
	t.ok(not app.play.visible, "journal visible")
	t.eq(app.current_tab, 0, "journal now")
	app._show_play()
	t.ok(app.play.visible, "back to play")
	app.queue_free()
