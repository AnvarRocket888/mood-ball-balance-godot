class_name ToggleSwitch
extends Control

signal toggled(value: bool)

var value := false


func _ready() -> void:
	custom_minimum_size = Vector2(UiScale.px(70), UiScale.px(40))
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()


func setup(initial: bool) -> void:
	value = initial
	queue_redraw()


func toggle() -> void:
	value = not value
	queue_redraw()
	toggled.emit(value)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle()
	elif event is InputEventScreenTouch and event.pressed:
		toggle()


func _draw() -> void:
	var width := size.x
	var height := size.y
	var track := StyleBoxFlat.new()
	track.bg_color = AppColors.PRIMARY if value else Color(AppColors.SURFACE_ELEVATED, 0.95)
	track.border_color = AppColors.PRIMARY.lightened(0.15) if value else AppColors.BORDER
	track.set_border_width_all(2)
	track.set_corner_radius_all(int(height * 0.32))
	draw_style_box(track, Rect2(0, height * 0.18, width, height * 0.64))
	var radius := height * 0.42
	var center := Vector2(width - radius - UiScale.px(3) if value else radius + UiScale.px(3), height * 0.5)
	draw_circle(center, radius + UiScale.px(1), Color(0, 0, 0, 0.25))
	draw_circle(center, radius, AppColors.TEXT_PRIMARY)
