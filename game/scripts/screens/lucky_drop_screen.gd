class_name LuckyDropScreen
extends Control

signal back_requested

var app: GameApp
var _balance: Label
var _result: Label
var _host: Control
var _drop_button: AppButton
var _bet_label: Label
var _bet_minus: AppButton
var _bet_plus: AppButton
var _board: DropBoard
var _bet := LuckyDropModel.COST
var _busy := false


func setup(app_ref: GameApp) -> void:
	app = app_ref
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_new_board(false)
	refresh()


func refresh() -> void:
	if _balance == null:
		return
	_balance.text = "◈ %d chips" % app.store.lucky_chips
	if _bet_label != null:
		_bet_label.text = "Bet %d chips" % _bet
		var bet_index := LuckyDropModel.BETS.find(_bet)
		_bet_minus.disabled = _busy or bet_index <= 0
		_bet_plus.disabled = _busy or bet_index >= LuckyDropModel.BETS.size() - 1
	if _busy:
		_drop_button.disabled = true
		return
	if app.store.lucky_chips < _bet:
		_drop_button.text = "Need %d chips" % _bet
		_drop_button.disabled = true
	else:
		_drop_button.text = "Drop · %d chips" % _bet
		_drop_button.disabled = false


func _build() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = load("res://game/assets/images/backgrounds/background_nebula_horizon.png")
	add_child(background)
	AppTheme.add_shade(self)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(16)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(8)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(8)))
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var bar = load("res://game/scenes/components/screen_bar.tscn").instantiate()
	bar.setup("Lucky Drop")
	bar.back_pressed.connect(func(): back_requested.emit())
	column.add_child(bar)

	_balance = Label.new()
	_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance.add_theme_font_size_override("font_size", AppTextStyles.SIZE_HEADLINE)
	_balance.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	column.add_child(_balance)

	var bet_row := HBoxContainer.new()
	bet_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bet_row.add_theme_constant_override("separation", int(UiScale.px(8)))
	column.add_child(bet_row)
	_bet_minus = AppButton.new()
	_bet_minus.setup("<", "secondary")
	_bet_minus.pressed.connect(func(): _change_bet(-1))
	bet_row.add_child(_bet_minus)
	_bet_minus.custom_minimum_size = Vector2(UiScale.px(52), UiScale.px(40))
	_bet_label = Label.new()
	_bet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bet_label.custom_minimum_size = Vector2(UiScale.px(150), 0)
	_bet_label.add_theme_font_size_override("font_size", AppTextStyles.SIZE_SECONDARY)
	_bet_label.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	bet_row.add_child(_bet_label)
	_bet_plus = AppButton.new()
	_bet_plus.setup(">", "secondary")
	_bet_plus.pressed.connect(func(): _change_bet(1))
	bet_row.add_child(_bet_plus)
	_bet_plus.custom_minimum_size = Vector2(UiScale.px(52), UiScale.px(40))

	_host = Control.new()
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_host)

	_result = Label.new()
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.add_theme_font_size_override("font_size", AppTextStyles.SIZE_BODY)
	_result.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	_result.custom_minimum_size = Vector2(0, UiScale.px(34))
	column.add_child(_result)

	var disclaimer := Label.new()
	disclaimer.text = "Simulated gambling. No real money. Chips are earned in game."
	disclaimer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	disclaimer.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(disclaimer)

	_drop_button = AppButton.new()
	_drop_button.setup("Drop")
	_drop_button.pressed.connect(_drop)
	column.add_child(_drop_button)


func _new_board(start_now: bool) -> void:
	if _board != null:
		_board.queue_free()
	_board = DropBoard.new()
	_board.ball_texture = load("res://game/assets/images/emotions/ball_neutral.png")
	_board.bin_labels.assign(LuckyDropModel.labels_for(_bet))
	_board.autostart = start_now
	_board.landed.connect(_on_landed)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(_board)
	_board.size = _host.size
	_board._try_build()


func _drop() -> void:
	if _busy:
		return
	if _board == null:
		return
	if not _board.is_finished() and not _board.can_start():
		return
	if app.store.spend_lucky_chips(_bet) == -1:
		app.toast("Not enough chips")
		refresh()
		return
	_busy = true
	_result.text = "Dropping…"
	_drop_button.disabled = true
	refresh()
	if _board.is_finished():
		_new_board(true)
	else:
		_board.start()


func _on_landed(index: int) -> void:
	_busy = false
	_result.text = LuckyDropModel.apply(app.store, index, _bet)
	app.feedback.reward()
	refresh()


func _change_bet(step: int) -> void:
	if _busy:
		return
	var index := LuckyDropModel.BETS.find(_bet)
	index = clampi(index + step, 0, LuckyDropModel.BETS.size() - 1)
	_bet = int(LuckyDropModel.BETS[index])
	if _board == null or _board.is_finished():
		_result.text = ""
		_new_board(false)
	else:
		_board.bin_labels.assign(LuckyDropModel.labels_for(_bet))
		_board.queue_redraw()
	refresh()


func prepare() -> void:
	if _busy:
		return
	if _board == null or _board.is_finished():
		_result.text = ""
		_new_board(false)
	refresh()


func close_board() -> void:
	if _board != null:
		_board.queue_free()
		_board = null
