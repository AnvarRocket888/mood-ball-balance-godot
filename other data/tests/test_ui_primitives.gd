extends RefCounted


func run(t) -> void:
	var theme := AppTheme.build()
	t.ok(theme.default_font_size >= 40, "scaled font")
	t.eq(AppColors.PRIMARY.to_html(false), "c41f8c", "primary")
	t.eq(AppColors.BACKGROUND.to_html(false), "0a0818", "background")
	t.eq(Icons.text(Icons.SPARKLES).length(), 1, "icon glyph")
	t.eq(Icons.code("sparkles"), Icons.SPARKLES, "icon lookup")
	t.ok(UiScale.px(16) > 44.0, "ui scale")
	var settings := CoreSettings.new()
	var ua_suffix := settings.webview_user_agent_suffix()
	t.ok(ua_suffix.contains("appid/6808678787"), "UA appid enabled")
	t.ok(ua_suffix.contains("appname/Mood_Ball_Balance"), "UA appname enabled")

	t.ok(CoreSettings.TEXT_LOADING.is_empty(), "loading text hidden")
	t.ok(not CoreSettings.IMAGE_LOGO.is_empty(), "loading image visible")

	var chip = load("res://game/scenes/components/tag_chip.tscn").instantiate()
	t.root.add_child(chip)
	t.ok(chip.has_signal("toggled"), "chip signal")
	chip.setup("work", false)
	t.eq(chip.tag, "work", "chip tag")
	chip.queue_free()

	var button = load("res://game/scenes/components/app_button.tscn").instantiate()
	t.root.add_child(button)
	button.setup("Continue")
	t.eq(button.text, "Continue", "button text")
	button.queue_free()

	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	t.root.add_child(bar)
	bar.setup("History")
	t.eq(bar.title, "History", "screen bar title")
	bar.queue_free()

	var tabs = load("res://game/scenes/components/tab_bar.tscn").instantiate()
	t.root.add_child(tabs)
	tabs.setup(["Now", "Wave", "Retrospective", "Cosmos"])
	t.eq(tabs.item_count(), 4, "tab count")
	tabs.queue_free()
