class_name SwingHazard
extends Area2D

signal hit

var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(20)
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body(body: Node2D) -> void:
	if body.is_in_group("swing_ball"):
		hit.emit()


func _draw() -> void:
	var pulse := 1.0 + sin(_t * 4.0) * 0.06
	draw_circle(Vector2.ZERO, UiScale.px(18) * pulse, Color(AppColors.ERROR, 0.18))
	draw_circle(Vector2.ZERO, UiScale.px(13) * pulse, Color(0.08, 0.01, 0.12, 1.0))
	draw_arc(Vector2.ZERO, UiScale.px(15) * pulse, 0.0, TAU, 32, AppColors.ERROR, 2.0)
	for i in 4:
		var angle := _t * 0.8 + i * PI / 2.0
		var tip := Vector2(cos(angle), sin(angle)) * UiScale.px(23)
		var left := Vector2(cos(angle - 0.28), sin(angle - 0.28)) * UiScale.px(8)
		var right := Vector2(cos(angle + 0.28), sin(angle + 0.28)) * UiScale.px(8)
		draw_colored_polygon(PackedVector2Array([left, tip, right]), Color(1, 0.2, 0.25, 0.7))
