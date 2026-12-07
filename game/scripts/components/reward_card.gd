class_name RewardCard
extends PanelContainer

signal continued

var _title: Label
var _chips: GridContainer
var _tags: Array[String] = []
var _selected: Array[String] = []


func _ready() -> void:
	custom_minimum_size = Vector2(UiScale.px(330), 0)
	add_theme_stylebox_override("panel", AppTheme.card_style(AppColors.PRIMARY, 0.95))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_right", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_top", int(UiScale.px(18)))
	margin.add_theme_constant_override("margin_bottom", int(UiScale.px(18)))
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiScale.px(12)))
	margin.add_child(column)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", AppTextStyles.SIZE_TITLE)
	_title.add_theme_color_override("font_color", AppColors.GRADIENT_END)
	column.add_child(_title)
	var prompt := Label.new()
	prompt.text = AppStrings.STARDUST_TAGS_PROMPT
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", AppTextStyles.SIZE_CAPTION)
	prompt.add_theme_color_override("font_color", AppColors.TEXT_SECONDARY)
	column.add_child(prompt)
	_chips = GridContainer.new()
	_chips.columns = 4
	_chips.add_theme_constant_override("h_separation", int(UiScale.px(6)))
	_chips.add_theme_constant_override("v_separation", int(UiScale.px(6)))
	column.add_child(_chips)
	var button := AppButton.new()
	button.text = AppStrings.STARDUST_DROP_CONTINUE
	button.pressed.connect(func(): continued.emit())
	column.add_child(button)


func setup(reward: int) -> void:
	if _title == null:
		_ready()
	_title.text = AppStrings.stardust_earned(reward)
	_selected.clear()
	for tag in MoodTags.all():
		var chip := TagChip.new()
		_chips.add_child(chip)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.setup(tag, false)
		chip.toggled.connect(func(on: bool):
			if on:
				if not _selected.has(chip.tag):
					_selected.append(chip.tag)
			else:
				_selected.erase(chip.tag)
		)


func selected_tags() -> Array[String]:
	return _selected.duplicate()
