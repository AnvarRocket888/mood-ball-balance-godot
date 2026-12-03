class_name ShopItemTile
extends Button

var item_id := ""
var state := "locked"


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, UiScale.px(52))
	add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)


func setup(item: Dictionary, owned: bool, equipped: bool, balance: int) -> void:
	item_id = item.id
	if equipped:
		state = "equipped"
	elif owned:
		state = "owned"
	elif balance >= int(item.price):
		state = "available"
	else:
		state = "locked"
	var suffix := ""
	match state:
		"equipped":
			suffix = AppStrings.SHOP_EQUIPPED
		"owned":
			suffix = AppStrings.SHOP_OWNED
		"available":
			suffix = AppStrings.shop_locked(int(item.price))
		"locked":
			suffix = AppStrings.shop_locked(int(item.price))
	text = "%s — %s" % [item.label, suffix]
	disabled = state == "locked"
	modulate = Color(1, 1, 1, 0.6) if state == "locked" else Color.WHITE
