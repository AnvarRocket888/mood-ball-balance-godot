class_name FeedbackService
extends Node

## Звук и вибрация, гейтятся настройками store.

var store: MoodStore

var _players: Array[AudioStreamPlayer] = []

const LOGGED := preload("res://game/assets/sounds/log_confirm.wav")
const REWARD := preload("res://game/assets/sounds/stardust_land.wav")
const UNLOCK := preload("res://game/assets/sounds/unlock_chime.wav")


func _ready() -> void:
	for stream in [LOGGED, REWARD, UNLOCK]:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		add_child(player)
		_players.append(player)


func logged() -> void:
	_play(0)
	_haptic("medium")


func reward() -> void:
	_play(1)
	_haptic("medium")


func unlock() -> void:
	_play(2)
	_haptic("medium")


func select() -> void:
	_haptic("selection")


func warn() -> void:
	_haptic("light")


func _core() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return loop.root.get_node_or_null("HatchCore")
	return null


func _play(index: int) -> void:
	if store != null and not store.sound_enabled:
		return
	if index >= 0 and index < _players.size():
		_players[index].play()


func _haptic(kind: String) -> void:
	if store != null and not store.haptics_enabled:
		return
	var core := _core()
	if core != null and core.has_method("call_native"):
		core.call_native("HatchPlatform", "haptic", [kind])
	else:
		Input.vibrate_handheld(20)
