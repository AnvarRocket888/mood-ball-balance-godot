class_name SwingPad
extends Area2D

signal caught(pad: SwingPad)

var armed := true
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(52)
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body(body: Node2D) -> void:
	if not armed:
		return
	if body.is_in_group("swing_ball"):
		capture()


func capture() -> void:
	if not armed:
		return
	armed = false
	caught.emit(self)


func _draw() -> void:
	var pulse := 1.0 + sin(_t * 2.5) * 0.06
	draw_circle(Vector2.ZERO, UiScale.px(34) * pulse, Color(AppColors.PRIMARY, 0.12))
	draw_arc(Vector2.ZERO, UiScale.px(28) * pulse, 0.0, TAU, 40, AppColors.PRIMARY, 3.0)
	draw_arc(Vector2.ZERO, UiScale.px(21) * pulse, 0.0, TAU, 40, Color(AppColors.GRADIENT_END, 0.6), 1.0)
	if not armed:
		draw_arc(Vector2.ZERO, UiScale.px(32) * pulse, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 4.0)
	# Стилизованная рогатка.
	var base := Vector2(0, UiScale.px(10))
	draw_line(base, Vector2(-UiScale.px(7), -UiScale.px(8)), AppColors.GRADIENT_END, 3.0)
	draw_line(base, Vector2(UiScale.px(7), -UiScale.px(8)), AppColors.GRADIENT_END, 3.0)
	draw_line(Vector2(-UiScale.px(7), -UiScale.px(8)), Vector2(UiScale.px(7), -UiScale.px(8)), Color(AppColors.TEXT_SECONDARY, 0.7), 1.5)
