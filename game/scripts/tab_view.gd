class_name TabView
extends Control

## Стек экранов одной вкладки. Базовый экран остаётся, пуши живут сверху.

signal stack_changed

var app: GameApp
var host: Control
var stack: Array[Control] = []

var _drag_from := -1.0


func setup(app_ref: GameApp, base_scene: PackedScene) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	host = Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	var base := base_scene.instantiate()
	_push_node(base, {})


func stack_size() -> int:
	return stack.size()


func is_root() -> bool:
	return stack.size() <= 1


func push(scene: PackedScene, params: Dictionary = {}) -> Control:
	var node := scene.instantiate()
	_push_node(node, params)
	return node


func pop() -> void:
	if stack.size() <= 1:
		return
	var node: Control = stack.pop_back()
	var tween := create_tween()
	tween.tween_property(node, "position:x", size.x, 0.25)
	tween.tween_callback(node.queue_free)
	stack_changed.emit()


func pop_to_root() -> void:
	while stack.size() > 1:
		pop()


func current() -> Control:
	return stack.back() if not stack.is_empty() else null


func _push_node(node: Control, params: Dictionary) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(node)
	if node.has_method("setup"):
		node.setup(app, params)
	AppTheme.pad_scroll_content(node)
	stack.append(node)
	node.position.x = maxf(size.x, 1.0)
	var tween := create_tween()
	tween.tween_property(node, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	stack_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if stack.size() <= 1:
		return
	if event is InputEventScreenTouch and event.pressed:
		if event.position.x < UiScale.px(24):
			_drag_from = event.position.x
	elif event is InputEventScreenDrag and _drag_from >= 0.0:
		if event.position.x - _drag_from > UiScale.px(60):
			_drag_from = -1.0
			pop()
	elif event is InputEventScreenTouch and not event.pressed:
		_drag_from = -1.0
