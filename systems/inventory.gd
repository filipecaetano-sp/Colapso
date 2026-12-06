extends Control
const Career = preload("res://systems/career.gd")
const Loot = preload("res://systems/loot_catalog.gd")
var quantities: Dictionary = {}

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
	var career := Career.read()
	_label(column,"$ %d   •   %d suprimentos" % [career["cash"],career["supplies"]],24,Color(0.76,0.82,0.56))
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
	_label(column,"Use os materiais na bancada de armas.",19,Color(0.71,0.74,0.65))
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
