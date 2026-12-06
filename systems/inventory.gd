extends Control
const Career = preload("res://systems/career.gd")
const Loot = preload("res://systems/loot_catalog.gd")
var quantities: Dictionary = {}
var career_path := Career.FILE
const Recycling = preload("res://systems/recycling_catalog.gd")
var exchange_buttons: Dictionary = {}
var status: Label
var balance: Label
var milestone: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.075,0.09,0.075)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,32)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_theme_constant_override("separation",18)
	_label(column,"DEPÓSITO",42,Color(0.91,0.91,0.83))
	_label(column,"Materiais recuperados durante as missões",20,Color(0.73,0.76,0.67))
	var career := Career.read(career_path)
	balance = _label(column,"$ %d   •   %d suprimentos" % [career["cash"],career["supplies"]],24,Color(0.76,0.82,0.56))
	var scroll := ScrollContainer.new()
	column.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",12)
	for key in Loot.ITEMS:
		var spec: Dictionary = Loot.ITEMS[key]
		var color: Color = spec["color"]
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.13,0.15,0.12)
		style.border_color = color.darkened(0.5)
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			style.set_content_margin(side,14.0)
		panel.add_theme_stylebox_override("panel",style)
		list.add_child(panel)
		var row := HBoxContainer.new()
		panel.add_child(row)
		var info := VBoxContainer.new()
		row.add_child(info)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(info,str(spec["label"]),25,color.lightened(0.2))
		_label(info,str(spec["rarity"]),19,Color(0.72,0.74,0.68))
		var amount := _label(row,str(career["loot_"+key]),32,Color(0.94,0.94,0.86))
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		quantities[key] = amount
	_label(list,"RECICLAGEM",28,Color(0.91,0.91,0.83))
	_label(list,"Conversões sem retorno. Utilize apenas excedentes.",19,Color(0.71,0.74,0.65))
	for id in Recycling.RECIPES:
		var recipe: Dictionary = Recycling.RECIPES[id]
		var lines := PackedStringArray()
		for key in recipe["cost"]:
			lines.append("%d %s" % [recipe["cost"][key],Loot.ITEMS[key]["label"]])
		var button := Button.new()
		button.text = "%s → %d %s" % [" + ".join(lines),recipe["output"],Loot.ITEMS[id]["label"]]
		button.custom_minimum_size.y = 64
		button.add_theme_font_size_override("font_size",20)
		list.add_child(button)
		button.pressed.connect(_exchange.bind(str(id)))
		exchange_buttons[id] = button
	milestone = _label(list,"",19,Color(0.78,0.84,0.57))
	status = _label(column,"",19,Color(0.78,0.84,0.57))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh()
	var bench := Button.new()
	bench.text = "BANCADA DE ARMAS"
	bench.custom_minimum_size.y = 68
	bench.add_theme_font_size_override("font_size",24)
	column.add_child(bench)
	bench.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/arsenal.tscn"))
	var back := Button.new()
	back.text = "VOLTAR"
	back.custom_minimum_size.y = 76
	back.add_theme_font_size_override("font_size",26)
	column.add_child(back)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _label(parent: Control,value: String,size: int,color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _refresh() -> void:
	var career := Career.read(career_path)
	balance.text = "$ %d   •   %d suprimentos" % [career["cash"],career["supplies"]]
	for key in quantities:
		quantities[key].text = str(career["loot_"+key])
	for id in exchange_buttons:
		exchange_buttons[id].disabled = not Recycling.can_exchange(career,id)
	milestone.text = "Projeto garantido: %d / %d extrações do Colosso" % [int(career["colossus_extractions"])%Career.PROJECT_MILESTONE,Career.PROJECT_MILESTONE]

func _exchange(id: String) -> void:
	var result: Dictionary = Career.recycle(id,1,career_path)
	status.text = str(result["message"])
	_refresh()
