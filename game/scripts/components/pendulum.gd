class_name Pendulum
extends Control

signal committed(emotion: String, intensity: float)

var aura_tint: Variant = null
var string_color: Variant = null
var today_entries: Array = []

var _angle := 0.0
var _angle_velocity := 0.0
var _radius := 0.0
var _radius_velocity := 0.0
var _dragging := false
var _active_emotion := ""
var _feedback: Label
var _ball: TextureRect

const PIVOT_Y := 30.0
const BALL_BASE := 78.0
const BALL_GROWTH := 26.0


func _ready() -> void:
	custom_minimum_size = Vector2(UiScale.px(390), UiScale.px(340))
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	_ball = TextureRect.new()
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_ball)
	_feedback = Label.new()
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feedback.position.y = 0
	_feedback.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_feedback.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_feedback.modulate.a = 0.0
	add_child(_feedback)


func setup(entries: Array, aura: Variant, glow: Variant) -> void:
	today_entries = entries
	aura_tint = aura
	string_color = glow
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragging = false
		_active_emotion = ""
		_angle_velocity = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	if _dragging:
		return
	var max_radius := _max_radius()
	var rest := max_radius * 0.42
	if _radius <= 0.0:
		_radius = rest

	_angle_velocity += (-170.0 * _angle - 11.0 * _angle_velocity) * delta
	_angle += _angle_velocity * delta
	_radius_velocity += (-240.0 * (_radius - rest) - 26.0 * _radius_velocity) * delta
	_radius += _radius_velocity * delta

	if absf(_angle) < 0.001 and absf(_angle_velocity) < 0.01:
		_angle = 0.0
		_angle_velocity = 0.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_update_drag(event.position)
		else:
			_release()
	elif event is InputEventMouseMotion and _dragging:
		_update_drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_update_drag(event.position)
		else:
			_release()
	elif event is InputEventScreenDrag and _dragging:
		_update_drag(event.position)


func _update_drag(point: Vector2) -> void:
	var pivot := _pivot()
	var max_radius := _max_radius()
	var min_radius := max_radius * 0.16
	var angle_deg := PendulumModel.angle_deg(pivot, point)
	_angle = clampf(deg_to_rad(angle_deg), -PI / 2.0, PI / 2.0)
	_radius = clampf(pivot.distance_to(point), min_radius, max_radius)
	var fraction := _intensity_fraction(_radius)
	_active_emotion = Emotion.from_angle(angle_deg) if fraction >= PendulumModel.COMMIT_THRESHOLD else ""
	queue_redraw()


func _release() -> void:
	if not _dragging:
		return
	_dragging = false
	var fraction := _intensity_fraction(_radius)
	if PendulumModel.is_commit(fraction) and absf(_angle) > 0.02:
		var emotion := Emotion.from_angle(rad_to_deg(_angle))
		committed.emit(emotion, fraction)
		_feedback.text = "Logged %s · %s" % [Emotion.label(emotion), fraction_bucket(fraction).capitalize()]
		_feedback.modulate.a = 1.0
		var timer := get_tree().create_timer(2.0)
		timer.timeout.connect(func(): _feedback.modulate.a = 0.0)
	_active_emotion = ""
	queue_redraw()


func fraction_bucket(fraction: float) -> String:
	if fraction < 0.34:
		return "mild"
	if fraction < 0.67:
		return "moderate"
	return "strong"


func _pivot() -> Vector2:
	return Vector2(size.x / 2.0, UiScale.px(PIVOT_Y))


func _max_radius() -> float:
	if size.y <= 0.0:
		return UiScale.px(340) - UiScale.px(PIVOT_Y) - UiScale.px(46)
	return size.y - UiScale.px(PIVOT_Y) - UiScale.px(46)


func _intensity_fraction(radius: float) -> float:
	var max_radius := _max_radius()
	return PendulumModel.fraction_radius(radius, max_radius, max_radius * 0.16)


func _draw() -> void:
	var max_radius := _max_radius()
	var rest := max_radius * 0.42
	if _radius <= 0.0:
		_radius = rest
	var pivot := _pivot()
	var ball := pivot + Vector2(sin(_angle) * _radius, cos(_angle) * _radius)
	var fraction := _intensity_fraction(_radius)

	draw_arc(pivot, max_radius, 0.0, PI, 72, Color(AppColors.BORDER, 0.6), 2.0)
	draw_rect(Rect2(pivot - Vector2(UiScale.px(23), UiScale.px(4)), Vector2(UiScale.px(46), UiScale.px(8))), AppColors.SURFACE_ELEVATED)
	var base_color: Color = string_color if string_color != null else AppColors.TEXT_TERTIARY
	var active_color := Emotion.color(_active_emotion) if _active_emotion != "" else base_color
	draw_line(pivot, ball, base_color.lerp(active_color, 0.65), 3.0)
	draw_circle(pivot, 5.0, AppColors.TEXT_SECONDARY)

	for entry in today_entries:
		var entry_angle := deg_to_rad(Emotion.rest_angle(entry.emotion))
		var entry_radius: float = max_radius * 0.16 + entry.intensity * (max_radius - max_radius * 0.16)
		var pos := pivot + Vector2(sin(entry_angle) * entry_radius, cos(entry_angle) * entry_radius)
		var color := Color(Emotion.color(entry.emotion), 0.9)
		draw_circle(pos, UiScale.px(10), Color(color, 0.15))
		draw_colored_polygon(StarPath.build(pos, UiScale.px(7), 4), color)

	var diameter := UiScale.px(BALL_BASE + BALL_GROWTH * fraction)
	var rect := Rect2(ball - Vector2(diameter, diameter) / 2.0, Vector2(diameter, diameter))
	var glow := Emotion.color(_active_emotion) if _active_emotion != "" else AppColors.PRIMARY
	draw_circle(ball, diameter * 0.62, Color(glow, 0.18))
	var asset := Emotion.ball_asset(_active_emotion) if _active_emotion != "" else "res://game/assets/images/emotions/ball_neutral.png"
	var texture: Texture2D = load(asset)
	if texture != null:
		_ball.texture = texture
		_ball.position = rect.position
		_ball.size = rect.size
		_ball.modulate = aura_tint if (_active_emotion == "" and aura_tint != null) else Color.WHITE
		_ball.visible = true
	else:
		_ball.visible = false
		draw_circle(ball, diameter / 2.0, glow)
