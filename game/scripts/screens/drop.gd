class_name DropOverlay
extends Control

signal finished(stardust: int, tags: Array)

var app: GameApp
var entry: MoodEntry
var check_in_number := 1
var balance_before := 0

var _board: DropBoard
var _card: RewardCard
var _skip_button: Button
var _meta: Label
var _tween: Tween
var _path: Array[int] = []
var _bin := 4
var _landed := false


func setup(app_ref: GameApp, entry_ref: MoodEntry, number: int, balance: int) -> void:
	app = app_ref
	entry = entry_ref
	check_in_number = number
	balance_before = balance
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_start()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.06, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = UiScale.px(16)
	column.offset_right = -UiScale.px(16)
	column.offset_top = UiScale.px(150)
	column.add_theme_constant_override("separation", int(UiScale.px(8)))
	add_child(column)

	_meta = Label.new()
	var meta := _meta
	meta.text = "%s · %s · #%d · %d Stardust\n%s %s" % [
		Emotion.label(entry.emotion),
		entry.intensity_bucket().capitalize(),
		check_in_number,
		balance_before,
		DateUtils.friendly_day(entry.timestamp, Time.get_datetime_dict_from_system()),
		DateUtils.friendly_time(DateUtils.parse_iso(entry.timestamp)),
	]
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	meta.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	column.add_child(meta)

	_board = DropBoard.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.ball_texture = load(Emotion.ball_asset(entry.emotion))
	column.add_child(_board)

	_skip_button = Button.new()
	_skip_button.text = AppStrings.STARDUST_DROP_SKIP
	_skip_button.flat = true
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	_skip_button.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	_skip_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_button.offset_left = -UiScale.px(110)
	_skip_button.offset_top = UiScale.px(10)
	_skip_button.offset_right = -UiScale.px(16)
	_skip_button.offset_bottom = UiScale.px(58)
	_skip_button.pressed.connect(_skip)
	add_child(_skip_button)

	var card_center := CenterContainer.new()
	card_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card_center)
	_card = RewardCard.new()
	_card.visible = false
	_card.continued.connect(_finish)
	card_center.add_child(_card)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_path = DropModel.path(rng)
	_bin = DropModel.bin_for(_path)
	_board.setup(_path, _bin)


func _start() -> void:
	_tween = create_tween()
	_tween.tween_interval(0.5)
	for i in 8:
		_tween.tween_method(
			func(value: float): _board.set_progress(value),
			float(i) / 8.0,
			float(i + 1) / 8.0,
			0.22,
		)
	_tween.tween_callback(_land)


func _skip() -> void:
	if _tween != null:
		_tween.kill()
	_board.set_progress(1.0)
	_land()


func _land() -> void:
	if _landed:
		return
	_landed = true
	app.feedback.reward()
	_meta.visible = false
	_card.setup(DropModel.reward_for(_bin))
	_card.visible = true
	_skip_button.visible = false


func _finish() -> void:
	finished.emit(DropModel.reward_for(_bin), _card.selected_tags())
	queue_free()
