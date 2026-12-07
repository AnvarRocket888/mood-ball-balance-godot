class_name SwingPeg
extends StaticBody2D

## Plinko-пег: упругий барьер, который меняет траекторию шара.


func _ready() -> void:
	var material := PhysicsMaterial.new()
	material.bounce = 1.05
	material.friction = 0.05
	physics_material_override = material
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = UiScale.px(16)
	shape.shape = circle
	add_child(shape)


func _draw() -> void:
	# Бледные точки-пеги, чтобы их не путали с золотыми звёздами-очками.
	draw_circle(Vector2.ZERO, UiScale.px(15), Color(AppColors.PRIMARY, 0.10))
	draw_colored_polygon(StarPath.build(Vector2.ZERO, UiScale.px(7), 4), Color(0.72, 0.80, 1.0, 0.9))
	draw_circle(Vector2.ZERO, UiScale.px(1.6), Color.WHITE)
