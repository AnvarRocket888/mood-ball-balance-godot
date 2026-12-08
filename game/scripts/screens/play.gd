class_name PlayScreen
extends Control

signal journal_requested
signal menu_requested

const GRAVITY_BOOST := 1.0
const CHUNK_HEIGHT := 650.0
const MAX_FALL_SPEED := 1050.0
const START_FALL_SPEED := 220.0

var app: GameApp

var _world: Node2D
var _camera: Camera2D
var _ball: RigidBody2D
var _trail: Line2D
var _objects: Array[Node2D] = []

var _hud: Control
var _score_label: Label
var _best_label: Label
var _stardust_label: Label
var _game_over_panel: Control
var _hazard_grace_until := 0
var _arrow_left: Control
var _arrow_right: Control
var _left_held := false
var _right_held := false
var _touch_sides: Dictionary = {}
var _mouse_side := 0
var _background_texture: TextureRect
var _bg_layer: CanvasLayer
var _hud_layer: CanvasLayer
var _ball_sprite: Sprite2D
var _final_score: Label
var _final_best: Label
var _final_stardust: Label
var _final_reason: Label

var _screen_w := 1080.0
var _screen_h := 1920.0
var _cam_y := 620.0
var _start_y := 620.0
var _next_y := 1100.0
var _score := 0
var _deepest := 620.0
var _game_over := false
var _awarded := false
var _stuck_time := 0.0
var _rng := RandomNumberGenerator.new()


func setup(app_ref: GameApp) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_screen_w = 1080.0
	_screen_h = 1920.0
	if is_inside_tree():
		var viewport_size := get_viewport_rect().size
		if viewport_size.x > 0.0 and viewport_size.y > 0.0:
			_screen_w = viewport_size.x
			_screen_h = viewport_size.y
	_rng.randomize()
	_build_background()
	_build_world()
	_build_hud()
	_reset_round()


func _selected_skin() -> String:
	return str(SwingShopCatalog.selected(app.store, "skin").get("asset", "res://game/assets/images/emotions/ball_neutral.png"))


func _selected_background() -> String:
	return str(SwingShopCatalog.selected(app.store, "background").get("asset", "res://game/assets/images/backgrounds/background_nebula_horizon.png"))


func _refresh_cosmetics() -> void:
	if _background_texture != null:
		_background_texture.texture = load(_selected_background())
	if _ball_sprite != null:
		var texture: Texture2D = load(_selected_skin())
		_ball_sprite.texture = texture
		_ball_sprite.scale = Vector2.ONE * (UiScale.px(54) / float(texture.get_width()))
	var trail := SwingShopCatalog.selected(app.store, "trail")
	if _trail != null:
		_trail.default_color = Color(str(trail.get("color", "f5a93a")), 0.35)


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_bg_layer = layer
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var texture := TextureRect.new()
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture.texture = load(_selected_background())
	_background_texture = texture
	root.add_child(texture)
	AppTheme.add_shade(root)


func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_camera = Camera2D.new()
	_camera.position = Vector2(_screen_w / 2.0, _start_y)
	_camera.enabled = true
	_world.add_child(_camera)

	for x in [40.0, _screen_w - 40.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(x, 0.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(8.0, 200000.0)
		shape.shape = rect
		wall.add_child(shape)
		_world.add_child(wall)
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(x, -100000), Vector2(x, 100000)])
		line.width = 3.0
		line.default_color = Color(AppColors.BORDER, 0.55)
		_world.add_child(line)

	_trail = Line2D.new()
	_trail.width = 4.0
	_trail.default_color = Color(AppColors.GRADIENT_END, 0.35)
	_trail.z_index = -1
	_world.add_child(_trail)



func _spawn_ball() -> void:
	_ball = RigidBody2D.new()
	_ball.add_to_group("swing_ball")
	_ball.gravity_scale = GRAVITY_BOOST
	_ball.linear_damp = 0.15
	_ball.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var material := PhysicsMaterial.new()
	material.bounce = 0.55
	material.friction = 0.1
	_ball.physics_material_override = material
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(14)
	shape.shape = circle
	_ball.add_child(shape)
	var sprite := Sprite2D.new()
	var texture: Texture2D = load(_selected_skin())
	sprite.texture = texture
	sprite.scale = Vector2.ONE * (UiScale.px(54) / float(texture.get_width()))
	_ball.add_child(sprite)
	_ball_sprite = sprite
	_world.add_child(_ball)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_layer = layer
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.theme = AppTheme.build()
	layer.add_child(_hud)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_left = UiScale.px(16)
	top_margin.offset_right = -UiScale.px(16)
	top_margin.offset_top = maxf(UiScale.px(12), float(app.safe_area().top))
	top_margin.offset_bottom = top_margin.offset_top + UiScale.px(56)
	_hud.add_child(top_margin)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(row)

	var stats := VBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", 0)
	row.add_child(stats)
	_score_label = Label.new()
	_score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_label.text = "0"
	_score_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	_score_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	stats.add_child(_score_label)
	_best_label = Label.new()
	_best_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_best_label.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	stats.add_child(_best_label)

	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_stardust_label = Label.new()
	_stardust_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stardust_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_stardust_label.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	row.add_child(_stardust_label)

	var journal := AppButton.new()
	journal.setup("Journal", "secondary")
	journal.custom_minimum_size = Vector2(UiScale.px(96), UiScale.px(38))
	journal.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	journal.pressed.connect(func(): journal_requested.emit())
	row.add_child(journal)

	_build_arrows()

	_game_over_panel = Control.new()
	_game_over_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over_panel.visible = false
	_game_over_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud.add_child(_game_over_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over_panel.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(UiScale.px(310), 0)
	card.add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY, 0.95))
	center.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(18)))
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(column)
	var title := Label.new()
	title.text = "Run Over"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(title)
	_final_reason = Label.new()
	_final_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_final_reason.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_final_reason.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(_final_reason)
	_final_score = Label.new()
	_final_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_score.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_final_score.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	column.add_child(_final_score)
	_final_best = Label.new()
	_final_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_best.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_final_best.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	column.add_child(_final_best)
	_final_stardust = Label.new()
	_final_stardust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_stardust.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_final_stardust.add_theme_color_override("font_color", AppColors.PRIMARY)
	column.add_child(_final_stardust)
	var again := AppButton.new()
	again.setup("Play Again")
	again.pressed.connect(start_game)
	column.add_child(again)
	var menu_button := AppButton.new()
	menu_button.setup("Menu", "secondary")
	menu_button.pressed.connect(func(): menu_requested.emit())
	column.add_child(menu_button)
	var journal_button := AppButton.new()
	journal_button.setup("Journal", "secondary")
	journal_button.pressed.connect(func(): journal_requested.emit())
	column.add_child(journal_button)


func start_game() -> void:
	_refresh_cosmetics()
	_reset_round()
	_hazard_grace_until = Time.get_ticks_msec() + 800


func _build_arrows() -> void:
	var bottom := maxf(UiScale.px(24), float(app.safe_area().bottom) + UiScale.px(12))
	var side := UiScale.px(24)
	var size := Vector2(UiScale.px(120), UiScale.px(110))
	_arrow_left = _make_arrow("←")
	_arrow_left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_arrow_left.offset_left = side
	_arrow_left.offset_right = side + size.x
	_arrow_left.offset_top = -bottom - size.y
	_arrow_left.offset_bottom = -bottom
	_hud.add_child(_arrow_left)

	_arrow_right = _make_arrow("→")
	_arrow_right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_arrow_right.offset_left = -side - size.x
	_arrow_right.offset_right = -side
	_arrow_right.offset_top = -bottom - size.y
	_arrow_right.offset_bottom = -bottom
	_hud.add_child(_arrow_right)
	_sync_arrows()


func _make_arrow(text: String) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", AppTheme.secondary_button())
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_LARGE_TITLE)
	label.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	panel.add_child(label)
	return panel


func _sync_arrows() -> void:
	_left_held = _mouse_side < 0
	_right_held = _mouse_side > 0
	for touch_side in _touch_sides.values():
		if touch_side < 0:
			_left_held = true
		elif touch_side > 0:
			_right_held = true
	if _arrow_left != null:
		_arrow_left.modulate = Color(1, 1, 1, 1.0 if _left_held else 0.55)
	if _arrow_right != null:
		_arrow_right.modulate = Color(1, 1, 1, 1.0 if _right_held else 0.55)


func _arrow_side(pos: Vector2) -> int:
	if pos.y < _screen_h * 0.55:
		return 0
	return -1 if pos.x < _screen_w * 0.5 else 1


func _input(event: InputEvent) -> void:
	if _game_over:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var side := _arrow_side(event.position)
			if side != 0:
				_touch_sides[event.index] = side
		else:
			_touch_sides.erase(event.index)
		_sync_arrows()
	elif event is InputEventScreenDrag:
		if _touch_sides.has(event.index):
			var side := _arrow_side(event.position)
			if side != 0:
				_touch_sides[event.index] = side
			_sync_arrows()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_side = _arrow_side(event.position) if event.pressed else 0
		_sync_arrows()


func _reset_round(keep_panel := false) -> void:
	for node in _objects:
		if is_instance_valid(node):
			node.queue_free()
	_objects.clear()
	_score = 0
	_deepest = _start_y
	_next_y = 1100.0
	_game_over = false
	_awarded = false
	_stuck_time = 0.0
	_hazard_grace_until = 0
	_touch_sides.clear()
	_mouse_side = 0
	_sync_arrows()
	_game_over_panel.visible = keep_panel
	_arrow_left.visible = not keep_panel
	_arrow_right.visible = not keep_panel
	_trail.clear_points()
	if is_instance_valid(_ball):
		_ball.collision_layer = 0
		_ball.queue_free()
	_spawn_ball()
	_ball.visible = true
	_ball.linear_velocity = Vector2(0.0, START_FALL_SPEED)
	_ball.angular_velocity = 0.0
	_ball.position = Vector2(_screen_w / 2.0, _start_y - 70.0)
	_cam_y = _start_y + _screen_h * 0.10
	_camera.position = Vector2(_screen_w / 2.0, _cam_y)
	_update_hud()
	_generate_until(_ball.position.y + 3000.0)


func _physics_process(delta: float) -> void:
	if _game_over:
		return
	var direction := BallControl.direction(_left_held, _right_held)
	if Input.is_action_pressed("ui_left"):
		direction -= 1
	if Input.is_action_pressed("ui_right"):
		direction += 1
	direction = clampi(direction, -1, 1)
	var velocity := _ball.linear_velocity
	velocity.x = BallControl.horizontal_velocity(velocity.x, direction, delta)
	velocity.y = minf(velocity.y, MAX_FALL_SPEED)
	if absf(velocity.y) < 35.0:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time >= 0.75:
		velocity = BallControl.unstuck_velocity(velocity)
		_stuck_time = 0.0
	_ball.linear_velocity = velocity


func _process(delta: float) -> void:
	if _game_over:
		return
	_deepest = maxf(_deepest, _ball.position.y)
	# Камера плавно следует за шаром.
	var target_y := _ball.position.y + _screen_h * 0.10
	_cam_y = lerpf(_cam_y, target_y, minf(1.0, delta * 12.0))
	_camera.position.y = _cam_y

	if _ball.linear_velocity.length() > 40.0:
		_trail.add_point(_ball.position)
		while _trail.get_point_count() > 16:
			_trail.remove_point(0)
	_generate_until(_ball.position.y + 3000.0)
	_cleanup()


func _generate_until(bottom: float) -> void:
	while _next_y < bottom:
		_spawn_chunk(_next_y)
		_next_y += CHUNK_HEIGHT


func _spawn_chunk(y: float) -> void:
	var hazard_count := clampi(1 + int((y - _start_y) / 6000.0), 1, 4)
	for i in hazard_count:
		var pos := Vector2(_rng.randf_range(140.0, _screen_w - 140.0), y + _rng.randf_range(280.0, 560.0))
		_spawn_hazard(pos)

	for i in 3:
		var pos := Vector2(_rng.randf_range(150.0, _screen_w - 150.0), y + _rng.randf_range(100.0, 560.0))
		_spawn_score(pos, _rng.randi_range(1, 3))

	for i in 4:
		var pos := Vector2(_rng.randf_range(110.0, _screen_w - 110.0), y + _rng.randf_range(80.0, 620.0))
		_spawn_peg(pos)


func _spawn_score(pos: Vector2, value: int) -> void:
	var star := SwingScore.new()
	star.value = value
	star.position = pos
	star.collected.connect(_on_score_collected)
	_world.add_child(star)
	_objects.append(star)


func _spawn_peg(pos: Vector2) -> void:
	for node in _objects:
		if node is SwingPeg and node.position.distance_to(pos) < UiScale.px(40):
			return
	var peg := SwingPeg.new()
	peg.position = pos
	_world.add_child(peg)
	_objects.append(peg)


func _spawn_hazard(pos: Vector2) -> void:
	var hazard := SwingHazard.new()
	hazard.position = pos
	hazard.hit.connect(_on_hazard_hit)
	_world.add_child(hazard)
	_objects.append(hazard)


func _cleanup() -> void:
	var limit := _cam_y - _screen_h
	for i in range(_objects.size() - 1, -1, -1):
		var node = _objects[i]
		if not is_instance_valid(node):
			_objects.remove_at(i)
		elif node.position.y < limit:
			node.queue_free()
			_objects.remove_at(i)


func _on_score_collected(value: int) -> void:
	if _game_over:
		return
	_score += value
	app.feedback.select()
	_update_hud()


func _on_hazard_hit() -> void:
	if Time.get_ticks_msec() < _hazard_grace_until:
		return
	_finish_game("A red spike got you.")


func _finish_game(reason: String) -> void:
	if _game_over:
		return
	_game_over = true
	_ball.set_deferred("freeze", true)
	_ball.visible = false
	_touch_sides.clear()
	_mouse_side = 0
	_sync_arrows()
	_arrow_left.visible = false
	_arrow_right.visible = false
	_score += int(maxf(0.0, _deepest - _start_y) / 100.0)
	app.store.add_swing_run(_score, Time.get_datetime_string_from_system())
	var best := int(app.store.swing_best)
	if _score > best:
		best = _score
		app.store.set_swing_best(_score)
	var gain := int(_score / 10.0)
	if gain > 0:
		app.store.add_stardust(gain)
	var chips := maxi(5, int(_score / 5.0))
	app.store.add_lucky_chips(chips)
	_awarded = true
	_final_reason.text = reason
	_final_score.text = "Score %d" % _score
	_final_best.text = "Best %d" % best
	_final_stardust.text = "+%d Stardust · +%d chips" % [gain, chips]
	_game_over_panel.visible = true
	_update_hud()
	# Нельзя менять физическое дерево прямо внутри body_entered.
	call_deferred("_prepare_next_round")
	app.feedback.warn()


func _prepare_next_round() -> void:
	if not _game_over:
		return
	_reset_round(true)
	_game_over = true
	_awarded = true
	_game_over_panel.visible = true


func _update_hud() -> void:
	_score_label.text = str(_score)
	_best_label.text = "Best %d" % int(app.store.swing_best)
	_stardust_label.text = "✦ %d" % app.store.stardust_balance


func show_screen(shown: bool) -> void:
	visible = shown
	if _camera != null:
		_camera.enabled = shown
	if _bg_layer != null:
		_bg_layer.visible = shown
	if _hud_layer != null:
		_hud_layer.visible = shown


func set_paused(paused: bool) -> void:
	# PROCESS_MODE_DISABLED выключает и физику тела, после включения она
	# иногда не оживает. Гасим только обработку и замораживаем шар.
	set_process(not paused)
	set_physics_process(not paused)
	set_process_input(not paused)
	if _ball != null and is_instance_valid(_ball):
		_ball.freeze = paused
