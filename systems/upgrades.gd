extends Control
const Career = preload("res://systems/career.gd")
var balance: Label
var status: Label
var buttons: Dictionary = {}

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.075,0.09,0.075)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		margin.add_theme_constant_override("margin_"+side,36)
	for side in ["top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,32)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_theme_constant_override("separation",18)
	_label(column,"ARSENAL DO SOBREVIVENTE",32)
	balance = _label(column,"",26)
	for key in Career.UPGRADES:
		var profile: Dictionary = Career.UPGRADES[key]
		var panel := PanelContainer.new()
		column.add_child(panel)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.14,0.18,0.13)
		style.border_color = Color(0.36,0.43,0.30)
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		panel.add_theme_stylebox_override("panel",style)
		var row := VBoxContainer.new()
		panel.add_child(row)
		row.add_theme_constant_override("separation",6)
		_label(row,str(profile["title"]),25)
		_label(row,str(profile["description"]),19)
		var button := Button.new()
		button.custom_minimum_size.y = 58
		button.add_theme_font_size_override("font_size",21)
		row.add_child(button)
		buttons[key] = button
		button.pressed.connect(_purchase.bind(key))
	status = _label(column,"",20)
	var back := Button.new()
	back.text = "VOLTAR AO MENU"
	back.custom_minimum_size.y = 70
	back.add_theme_font_size_override("font_size",24)
	column.add_child(back)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	_refresh()

func _label(parent: Control, value: String, size_value: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size_value)
	label.add_theme_color_override("font_color",Color(0.89,0.90,0.82))
	parent.add_child(label)
	return label

func _purchase(key: String) -> void:
	var result := Career.purchase(key)
	status.text = str(result["message"])
	_refresh()

func _refresh() -> void:
	var career := Career.read()
	balance.text = "%d SUPRIMENTOS" % career["supplies"]
	for key in buttons:
		var level: int = int(career["upgrade_"+key])
		var price := Career.cost(key,level)
		var button: Button = buttons[key]
		button.disabled = price < 0 or int(career["supplies"]) < price
		button.text = "NÍVEL %d/%d — MÁXIMO" % [level,Career.MAX_LEVEL] if price < 0 else "NÍVEL %d/%d  •  %d SUPRIMENTOS" % [level,Career.MAX_LEVEL,price]
