class_name PlayScreen
extends Control

signal journal_requested
signal menu_requested

const GRAVITY_BOOST := 1.0
const CHUNK_HEIGHT := 650.0

var app: GameApp

var _world: Node2D
var _world_layer: CanvasLayer
var _ball: RigidBody2D
var _aim_line: Line2D
var _trail: Line2D
var _objects: Array[Node2D] = []
var _start_pad: SwingPad
var _active_pad: SwingPad

var _hud: Control
var _score_label: Label
var _best_label: Label
var _stardust_label: Label
var _hint: Label
var _game_over_panel: Control
var _hazard_grace_until := 0
var _boost_label: Label
var _boost_charges := 3
var _boost_grace_until := 0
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
var _last_contact_y := 620.0
var _aiming := true
var _dragging := false
var _pointer := Vector2.ZERO
var _drag_start := Vector2.ZERO
var _aim := Vector2.ZERO
var _game_over := false
var _awarded := false
var _rng := RandomNumberGenerator.new()
var _round_id := 0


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
	_world_layer = CanvasLayer.new()
	_world_layer.layer = 1
	add_child(_world_layer)
	_world = Node2D.new()
	_world_layer.add_child(_world)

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

	_aim_line = Line2D.new()
	_aim_line.width = 4.0
	_aim_line.default_color = Color(AppColors.GRADIENT_END, 0.8)
	_aim_line.z_index = 2
	_world.add_child(_aim_line)



func _spawn_ball() -> void:
	_ball = RigidBody2D.new()
	_ball.add_to_group("swing_ball")
	_ball.gravity_scale = GRAVITY_BOOST
	_ball.linear_damp = 0.15
	_ball.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var material := PhysicsMaterial.new()
	material.bounce = 0.42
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

	_boost_label = Label.new()
	_boost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_boost_label.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	stats.add_child(_boost_label)

	var journal := AppButton.new()
	journal.setup("Journal", "secondary")
	journal.custom_minimum_size = Vector2(UiScale.px(96), UiScale.px(38))
	journal.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	journal.pressed.connect(func(): journal_requested.emit())
	row.add_child(journal)

	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.text = "Drag anywhere and release to launch"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_bottom = -UiScale.px(28)
	_hint.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	_hint.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	_hud.add_child(_hint)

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
	title.text = "Lost in Space"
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
	_boost_grace_until = _hazard_grace_until


func _reset_round(keep_panel := false) -> void:
	_round_id += 1
	for node in _objects:
		if is_instance_valid(node):
			node.queue_free()
	_objects.clear()
	_start_pad = null
	_score = 0
	_deepest = _start_y
	_last_contact_y = _start_y
	_next_y = 1100.0
	_aiming = true
	_dragging = false
	_aim = Vector2.ZERO
	_pointer = Vector2.ZERO
	_drag_start = Vector2.ZERO
	_game_over = false
	_awarded = false
	_hazard_grace_until = 0
	_boost_charges = 3
	_game_over_panel.visible = keep_panel
	_hint.visible = true
	_aim_line.clear_points()
	_trail.clear_points()
	if is_instance_valid(_ball):
		_ball.collision_layer = 0
		_ball.queue_free()
	_spawn_ball()
	_ball.visible = true
	_ball.freeze = true
	_ball.linear_velocity = Vector2.ZERO
	_ball.angular_velocity = 0.0
	_ball.position = Vector2(_screen_w / 2.0, _start_y - 70.0)
	_cam_y = _start_y + _screen_h * 0.16
	_world.position = Vector2(0.0, _screen_h / 2.0 - _cam_y)
	_start_pad = _spawn_pad(Vector2(_screen_w / 2.0, _start_y))
	_active_pad = _start_pad
	_update_hud()
	_generate_until(_ball.position.y + 3000.0)


func _process(delta: float) -> void:
	if _game_over:
		return
	_deepest = maxf(_deepest, _ball.position.y)
	var target_y := _ball.position.y + _screen_h * 0.16
	_cam_y = lerpf(_cam_y, target_y, minf(1.0, delta * 5.0))
	_world.position.y = _screen_h / 2.0 - _cam_y

	if _ball.linear_velocity.length() > 40.0:
		_trail.add_point(_ball.position)
		while _trail.get_point_count() > 16:
			_trail.remove_point(0)
	_generate_until(_ball.position.y + 3000.0)
	_cleanup()
	_check_pads()
	update_aim_line()

	if not _game_over and _ball.position.y - _last_contact_y > 2600.0:
		_finish_game("You drifted too far without a slingshot.")


func _generate_until(bottom: float) -> void:
	while _next_y < bottom:
		_spawn_chunk(_next_y)
		_next_y += CHUNK_HEIGHT


func _spawn_chunk(y: float) -> void:
	var index := int((y - _start_y) / CHUNK_HEIGHT)
	var pad: SwingPad = null
	# Рогатки реже: одна на два участка, чтобы падение было свободнее.
	if index % 2 == 0:
		var pad_x := _rng.randf_range(180.0, _screen_w - 180.0)
		var pad_y := y + _rng.randf_range(40.0, 220.0)
		pad = _spawn_pad(Vector2(pad_x, pad_y))

	var hazard_count := clampi(1 + int((y - _start_y) / 6000.0), 1, 4)
	for i in hazard_count:
		var pos := Vector2(_rng.randf_range(140.0, _screen_w - 140.0), y + _rng.randf_range(280.0, 560.0))
		if pad == null or pos.distance_to(pad.position) > 220.0:
			_spawn_hazard(pos)

	for i in 3:
		var pos := Vector2(_rng.randf_range(150.0, _screen_w - 150.0), y + _rng.randf_range(100.0, 560.0))
		if pad == null or pos.distance_to(pad.position) > 150.0:
			_spawn_score(pos, _rng.randi_range(1, 3))

	for i in 4:
		var pos := Vector2(_rng.randf_range(110.0, _screen_w - 110.0), y + _rng.randf_range(80.0, 620.0))
		if pad == null or pos.distance_to(pad.position) > 120.0:
			_spawn_peg(pos)


func _spawn_pad(pos: Vector2) -> SwingPad:
	var pad := SwingPad.new()
	pad.position = pos
	pad.caught.connect(_on_pad_caught)
	_world.add_child(pad)
	_objects.append(pad)
	return pad


func _spawn_score(pos: Vector2, value: int) -> void:
	var star := SwingScore.new()
	star.value = value
	star.position = pos
	star.collected.connect(_on_score_collected)
	_world.add_child(star)
	_objects.append(star)


func _spawn_peg(pos: Vector2) -> void:
	var peg := SwingPeg.new()
	peg.position = pos
	_world.add_child(peg)
	_objects.append(peg)


func _check_pads() -> void:
	if _game_over or _aiming:
		return
	for node in _objects:
		if not is_instance_valid(node):
			continue
		if node is SwingPad and not node.armed and _ball.position.distance_to(node.position) > UiScale.px(90):
			node.armed = true
		if node is SwingPad and node.armed:
			if _ball.position.distance_to(node.position) < UiScale.px(58):
				node.capture()
				return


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
	_last_contact_y = maxf(_last_contact_y, _ball.position.y)
	app.feedback.select()
	_update_hud()


func _on_pad_caught(pad: SwingPad) -> void:
	if _game_over:
		return
	if _aiming:
		# Шар уже стоит на рогатке; чужой сигнал не должен её тратить.
		pad.armed = true
		return
	_active_pad = pad
	_aiming = true
	_dragging = false
	_aim = Vector2.ZERO
	_pointer = Vector2.ZERO
	_drag_start = Vector2.ZERO
	_aim_line.clear_points()
	_hint.visible = true
	# Сигнал Area2D приходит во время physics flush: тело меняем отложенно.
	_apply_pad_capture.call_deferred(pad, _round_id)
	app.feedback.select()


func _apply_pad_capture(pad: SwingPad, round_id: int) -> void:
	if round_id != _round_id or not is_instance_valid(pad):
		return
	_ball.freeze = true
	_ball.linear_velocity = Vector2.ZERO
	_ball.position = pad.position + Vector2(0, -UiScale.px(28))
	_last_contact_y = _ball.position.y


func _on_hazard_hit() -> void:
	if Time.get_ticks_msec() < _hazard_grace_until:
		return
	_finish_game("A dark star got you.")


func _finish_game(reason: String) -> void:
	if _game_over:
		return
	_game_over = true
	_ball.set_deferred("freeze", true)
	_ball.visible = false
	_aim_line.clear_points()
	_hint.visible = false
	_score += int(maxf(0.0, _deepest - _start_y) / 100.0)
	app.store.add_swing_run(_score, Time.get_datetime_string_from_system())
	var best := int(app.store.swing_best)
	if _score > best:
		best = _score
		app.store.set_swing_best(_score)
	var gain := int(_score / 10.0)
	if gain > 0:
		app.store.add_stardust(gain)
	_awarded = true
	_final_reason.text = reason
	_final_score.text = "Score %d" % _score
	_final_best.text = "Best %d" % best
	_final_stardust.text = "+%d Stardust" % gain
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
	if _boost_label != null:
		_boost_label.text = "Boost ×%d · tap" % _boost_charges
	_score_label.text = str(_score)
	_best_label.text = "Best %d" % int(app.store.swing_best)
	_stardust_label.text = "✦ %d" % app.store.stardust_balance


func _gui_input(event: InputEvent) -> void:
	if _game_over:
		return
	if not _aiming:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_try_boost()
		elif event is InputEventScreenTouch and event.pressed:
			_try_boost()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_pointer = event.position
			_drag_start = event.position
		elif _dragging:
			_release()
	elif event is InputEventMouseMotion and _dragging:
		_pointer = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_pointer = event.position
			_drag_start = event.position
		else:
			_release()
	elif event is InputEventScreenDrag and _dragging:
		_pointer = event.position


func _try_boost() -> void:
	if _boost_charges <= 0 or Time.get_ticks_msec() < _boost_grace_until:
		return
	_boost_charges -= 1
	var v := _ball.linear_velocity
	_ball.linear_velocity = Vector2(v.x * 0.7, -950.0)
	_boost_grace_until = Time.get_ticks_msec() + 250
	app.feedback.select()
	_update_hud()


func update_aim_line() -> void:
	if not _aiming or not _dragging:
		return
	_aim = (_drag_start - _pointer) * 2.0
	if _aim.length() > 520.0:
		_aim = _aim.normalized() * 520.0
	_aim_line.points = PackedVector2Array([_ball.position, _ball.position + _aim * 1.4])


func _release() -> void:
	if _dragging:
		_aim = (_drag_start - _pointer) * 2.0
		if _aim.length() > 520.0:
			_aim = _aim.normalized() * 520.0
	_dragging = false
	_drag_start = Vector2.ZERO
	if _aim.length() < 24.0:
		_aim_line.clear_points()
		return
	if _active_pad != null and is_instance_valid(_active_pad):
		_active_pad.armed = false
	_ball.freeze = false
	_ball.sleeping = false
	_ball.linear_velocity = (_aim * 5.2).limit_length(2200.0)
	_last_contact_y = _ball.position.y
	_aiming = false
	_aim_line.clear_points()
	_hint.visible = false


func show_screen(shown: bool) -> void:
	visible = shown
	# Camera2D двигает весь canvas layer 0, включая старый Journal.
	# Поэтому камеру выключаем, когда игра не на экране.
	if _world_layer != null:
		_world_layer.visible = shown
	if _bg_layer != null:
		_bg_layer.visible = shown
	if _hud_layer != null:
		_hud_layer.visible = shown


func set_paused(paused: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
