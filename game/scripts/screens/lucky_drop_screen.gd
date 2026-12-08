class_name LuckyDropScreen
extends Control

signal back_requested

var app: GameApp
var _bar: ScreenBar
var _balance: Label
var _bet_minus: AppButton
var _bet_plus: AppButton
var _bet_label: Label
var _host: Control
var _result: Label
var _drop_button: AppButton
var _board: DropBoard
var _bet := LuckyDropModel.COST
var _busy := false


func setup(app_ref: GameApp) -> void:
	app = app_ref
	_bar = $Margin/Column/Bar
	_balance = $Margin/Column/Balance
	_bet_minus = $Margin/Column/BetRow/BetMinus
	_bet_plus = $Margin/Column/BetRow/BetPlus
	_bet_label = $Margin/Column/BetRow/BetLabel
	_host = $Margin/Column/BoardHost
	_result = $Margin/Column/Result
	_drop_button = $Margin/Column/DropButton
	_bar.setup("Lucky Drop")
	_bar.back_pressed.connect(func(): back_requested.emit())
	_bet_minus.setup("<", "secondary")
	_bet_minus.pressed.connect(func(): _change_bet(-1))
	_bet_minus.custom_minimum_size = Vector2(UiScale.px(52), UiScale.px(40))
	_bet_plus.setup(">", "secondary")
	_bet_plus.pressed.connect(func(): _change_bet(1))
	_bet_plus.custom_minimum_size = Vector2(UiScale.px(52), UiScale.px(40))
	_bet_label.text = "Bet %d chips" % _bet
	_drop_button.setup("Drop")
	_drop_button.pressed.connect(_drop)
	_new_board(false)
	refresh()


func refresh() -> void:
	_balance.text = "◈ %d chips" % app.store.lucky_chips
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


func _new_board(start_now: bool) -> void:
	if _board != null:
		_board.queue_free()
	_board = DropBoard.new()
	_board.ball_texture = load("res://game/assets/images/emotions/ball_neutral.png")
	_board.bin_labels.assign(LuckyDropModel.labels_for(_bet))
	_board.soft_pegs = true
	_board.autostart = start_now
	_board.landed.connect(_on_landed)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(_board)
	_board.call_deferred("_try_build")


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
