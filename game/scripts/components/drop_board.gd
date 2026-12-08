class_name DropBoard
extends Control

signal landed(bin_index: int)

## Настоящий Plinko: RigidBody2D-шар, StaticBody2D-пеги и стенки корзин.

const ROWS := 8
const BINS := 9
const BIN_HEIGHT_PT := 64.0
const BALL_RADIUS_PT := 15.0
const PEG_RADIUS_PT := 4.0
const TOP_MARGIN_PT := 38.0
const BALL_START_Y_PT := 8.0

var ball_texture: Texture2D
var bin_labels: Array[String] = []
var autostart := true

var _ball: RigidBody2D
var _pegs: Array[Vector2] = []
var _peg_bodies: Array[StaticBody2D] = []
var _built := false
var _finished := false
var _started := false
var _elapsed := 0.0
var _stuck_time := 0.0
var _last_progress_y := 0.0
var _peg_ignore_until := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_try_build)


func _try_build() -> void:
	if _built or size.x < UiScale.px(80) or size.y < UiScale.px(120):
		return
	_built = true
	_build_bins()
	_build_pegs()
	_build_ball()


func _build_pegs() -> void:
	var bin_height := UiScale.px(BIN_HEIGHT_PT)
	var board_height := size.y - bin_height
	var row_height := (board_height - UiScale.px(TOP_MARGIN_PT) - UiScale.px(8)) / float(ROWS)
	for row in ROWS:
		var count := 6 if row % 2 == 0 else 5
		for i in count:
			var x := size.x * (i + 0.5) / float(count)
			if row % 2 == 1:
				x = size.x * (i + 1.0) / float(count + 1)
			var pos := Vector2(x, UiScale.px(TOP_MARGIN_PT) + row_height * (row + 0.5))
			_pegs.append(pos)
			var body := StaticBody2D.new()
			body.position = pos
			var shape := CollisionShape2D.new()
			var circle := CircleShape2D.new()
			circle.radius = UiScale.px(PEG_RADIUS_PT)
			shape.shape = circle
			body.add_child(shape)
			add_child(body)
			_peg_bodies.append(body)


func _build_bins() -> void:
	var bin_height := UiScale.px(BIN_HEIGHT_PT)
	var bin_width := size.x / float(BINS)
	for i in range(1, BINS):
		var wall := StaticBody2D.new()
		wall.position = Vector2(bin_width * i, size.y - bin_height / 2.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(UiScale.px(4), bin_height)
		shape.shape = rect
		wall.add_child(shape)
		add_child(wall)
	for x in [2.0, size.x - 2.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(x, size.y / 2.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(UiScale.px(4), size.y)
		shape.shape = rect
		wall.add_child(shape)
		add_child(wall)

	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(size.x / 2.0, size.y - UiScale.px(2))
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(size.x, UiScale.px(6))
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	var sensor := Area2D.new()
	sensor.position = Vector2(size.x / 2.0, size.y - UiScale.px(22))
	var sensor_shape := CollisionShape2D.new()
	var sensor_rect := RectangleShape2D.new()
	sensor_rect.size = Vector2(size.x, UiScale.px(44))
	sensor_shape.shape = sensor_rect
	sensor.add_child(sensor_shape)
	sensor.body_entered.connect(_on_sensor_body_entered)
	add_child(sensor)


func _build_ball() -> void:
	_ball = RigidBody2D.new()
	_ball.position = Vector2(size.x / 2.0, UiScale.px(BALL_START_Y_PT))
	_ball.lock_rotation = true
	_ball.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var material := PhysicsMaterial.new()
	material.bounce = 0.22
	material.friction = 0.1
	_ball.physics_material_override = material
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(BALL_RADIUS_PT)
	shape.shape = circle
	_ball.add_child(shape)
	if ball_texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = ball_texture
		var diameter := UiScale.px(BALL_RADIUS_PT * 2.0)
		sprite.scale = Vector2.ONE * (diameter / float(ball_texture.get_width()))
		_ball.add_child(sprite)
	add_child(_ball)
	if autostart:
		start()
	else:
		_ball.freeze = true


func start() -> void:
	if _started or _finished or _ball == null:
		return
	_started = true
	_ball.freeze = false
	_last_progress_y = _ball.position.y
	_ball.linear_velocity = Vector2(randf_range(-140.0, 140.0), 0.0)


func _physics_process(delta: float) -> void:
	if _finished or _ball == null or not _started:
		return
	_elapsed += delta
	if _peg_ignore_until > 0 and Time.get_ticks_msec() >= _peg_ignore_until:
		_set_pegs_enabled(true)
		_peg_ignore_until = 0
	if _ball.position.y > _last_progress_y + UiScale.px(8):
		_last_progress_y = _ball.position.y
		_stuck_time = 0.0
	else:
		_stuck_time += delta
		if _stuck_time >= 0.35:
			_unstick()
	if _ball.position.y > size.y + UiScale.px(20) or _elapsed > 7.0:
		_land_at_x(_ball.position.x)


func _unstick() -> void:
	_set_pegs_enabled(false)
	_peg_ignore_until = Time.get_ticks_msec() + 250
	var direction := 1.0 if randf() < 0.5 else -1.0
	_ball.linear_velocity = Vector2(direction * randf_range(140.0, 260.0), 520.0)
	_stuck_time = 0.0
	_last_progress_y = _ball.position.y


func _set_pegs_enabled(enabled: bool) -> void:
	for peg in _peg_bodies:
		if is_instance_valid(peg):
			peg.collision_layer = 1 if enabled else 0


func _on_sensor_body_entered(body: Node2D) -> void:
	if body == _ball:
		_land_at_x(_ball.position.x)


func _land_at_x(x: float) -> void:
	if _finished:
		return
	_finished = true
	_set_pegs_enabled(true)
	_peg_ignore_until = 0
	var bin_width := size.x / float(BINS)
	var index := clampi(int(floor(clampf(x, 0.0, size.x - 1.0) / bin_width)), 0, BINS - 1)
	if _ball != null:
		_ball.set_deferred("freeze", true)
	landed.emit(index)
	queue_redraw()


func skip() -> void:
	if _finished:
		return
	var x := _ball.position.x if _ball != null else size.x / 2.0
	_land_at_x(x)


func is_finished() -> bool:
	return _finished


func can_start() -> bool:
	return _ball != null and not _started and not _finished


func _draw() -> void:
	var bin_height := UiScale.px(BIN_HEIGHT_PT)
	var bin_width := size.x / float(BINS)
	var bin_top := size.y - bin_height
	var font := ThemeDB.fallback_font

	for i in BINS:
		var x := bin_width * i
		var shade := Color(AppColors.SURFACE, 0.55 if i % 2 == 0 else 0.35)
		draw_rect(Rect2(x, bin_top, bin_width, bin_height), shade)
		draw_line(Vector2(x, bin_top), Vector2(x, size.y), Color(AppColors.BORDER, 0.7), 1.0)
		var label := bin_labels[i] if i < bin_labels.size() else str(DropModel.REWARDS[i])
		draw_string(
			font,
			Vector2(x, size.y - UiScale.px(14)),
			label,
			HORIZONTAL_ALIGNMENT_CENTER,
			bin_width,
			AppTextStyles.SIZE_CAPTION,
			AppColors.TEXT_SECONDARY,
		)

	for pos in _pegs:
		draw_circle(pos, UiScale.px(8), Color(AppColors.GRADIENT_END, 0.12))
		draw_colored_polygon(StarPath.build(pos, UiScale.px(5), 4), Color(AppColors.GRADIENT_END, 0.95))

	if _ball != null and not _finished:
		draw_circle(_ball.position, UiScale.px(24), Color(AppColors.PRIMARY, 0.22))
