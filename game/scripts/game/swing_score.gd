class_name SwingScore
extends Area2D

signal collected(value: int)

var value := 1
var _t := 0.0


func setup(points: int) -> void:
	value = points


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(22)
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body(body: Node2D) -> void:
	if body.is_in_group("swing_ball"):
		collected.emit(value)
		queue_free()


func _draw() -> void:
	var pulse := 1.0 + sin(_t * 3.0) * 0.08
	draw_circle(Vector2.ZERO, UiScale.px(20) * pulse, Color(AppColors.GRADIENT_END, 0.12))
	draw_colored_polygon(StarPath.build(Vector2.ZERO, UiScale.px(10) * pulse, 4), AppColors.GRADIENT_END)
	draw_circle(Vector2.ZERO, UiScale.px(2), Color.WHITE)
