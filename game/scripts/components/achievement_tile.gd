class_name AchievementTile
extends PanelContainer

var _icon: IconLabel
var _title: Label
var _description: Label


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(10)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(10)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(10)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(10)))
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiScale.px(8)))
	margin.add_child(row)
	_icon = IconLabel.new()
	_icon.setup(Icons.SPARKLES, AppTextStyles.SIZE_BODY, AppColors.GRADIENT_END)
	row.add_child(_icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	_title.add_theme_color_override("font_color", AppColors.TEXT_PRIMARY)
	column.add_child(_title)
	_description = Label.new()
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TAB)
	_description.add_theme_color_override("font_color", AppColors.TEXT_TERTIARY)
	column.add_child(_description)


func setup(achievement: Dictionary) -> void:
	if _title == null:
		_ready()
	_icon.setup(int(achievement.icon), AppTextStyles.SIZE_BODY, AppColors.GRADIENT_END if achievement.unlocked else AppColors.TEXT_DISABLED)
	_title.text = achievement.title
	_description.text = achievement.description
	add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY if achievement.unlocked else AppColors.BORDER))
	modulate = Color(1, 1, 1, 1) if achievement.unlocked else Color(0.65, 0.65, 0.65, 0.8)
