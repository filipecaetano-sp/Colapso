extends Control
const Career = preload("res://systems/career.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const Mastery = preload("res://systems/mastery.gd")
const Loot = preload("res://systems/loot_catalog.gd")
const Weapons = preload("res://systems/runner/weapon_profiles.gd")
var career_path := Career.FILE
var cards: Dictionary = {}
var balance: Label
var status: Label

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
		margin.add_theme_constant_override("margin_"+side,28)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_theme_constant_override("separation",12)
	_label(column,"BANCADA DE ARMAS",40,Color(0.91,0.91,0.83))
	_label(column,"Fabrique uma vez. Equipe em qualquer missão.",20,Color(0.72,0.75,0.66))
	balance = _label(column,"",24,Color(0.78,0.84,0.57))
	var scroll := ScrollContainer.new()
	column.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",12)
	for kind in Arsenal.RECIPES:
		var recipe: Dictionary = Arsenal.RECIPES[kind]
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.13,0.15,0.12)
		style.border_color = Color(0.38,0.43,0.32)
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			style.set_content_margin(side,14.0)
		panel.add_theme_stylebox_override("panel",style)
		list.add_child(panel)
		var info := VBoxContainer.new()
		panel.add_child(info)
		info.add_theme_constant_override("separation",6)
		_label(info,str(kind),28,Color(0.91,0.91,0.83))
		_label(info,str(recipe["description"]),20,Color(0.73,0.76,0.68))
		var stats: Dictionary = Weapons.get_profile(kind)
		_label(info,"Dano %.0f  •  Tiros/s %.1f  •  Munição %d" % [stats["damage"],stats["rate"],stats["capacity"]],19,Color(0.78,0.81,0.71))
		var mastery := _label(info,"",20,Color(0.76,0.84,0.57))
		var mastery_bar := ProgressBar.new()
		mastery_bar.max_value = 100.0
		mastery_bar.show_percentage = false
		mastery_bar.custom_minimum_size.y = 10
		info.add_child(mastery_bar)
		var requirement := _label(info,"",20,Color(0.78,0.81,0.71))
		requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var action := _button(info,"FABRICAR")
		action.pressed.connect(_act.bind(str(kind)))
		cards[kind] = {"requirement":requirement,"action":action,"mastery":mastery,"mastery_bar":mastery_bar}
	status = _label(column,"",20,Color(0.78,0.84,0.57))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := _button(column,"VOLTAR")
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	refresh()

func refresh() -> void:
	var career := Career.read(career_path)
	balance.text = "$ %d   •   Inicial: %s" % [career["cash"],Arsenal.selected(career)]
	for kind in cards:
		var card: Dictionary = cards[kind]
		var recipe: Dictionary = Arsenal.RECIPES[kind]
		var req: Label = card["requirement"]
		var action: Button = card["action"]
		var mastery: Label = card["mastery"]
		var bar: ProgressBar = card["mastery_bar"]
		var owned: bool = Arsenal.owned(career,kind)
		mastery.visible = owned
		bar.visible = owned
		if owned:
			var xp: int = int(career[Mastery.key(kind)])
			var rank: int = Mastery.level(xp)
			mastery.text = "MAESTRIA %02d / %02d  •  %d / %d XP" % [rank,Mastery.MAX_LEVEL,xp,Mastery.threshold(rank+1)] if rank < Mastery.MAX_LEVEL else "MAESTRIA MÁXIMA  •  %d XP" % xp
			bar.value = Mastery.progress(xp)*100.0
			var selected: bool = Arsenal.selected(career) == kind
			req.text = "PERMANENTE  •  +%d%% dano  •  +%d%% cadência\n+%.1f%% velocidade de recarga" % [(rank-1)*2,rank-1,(rank-1)*1.5]
			action.text = "EQUIPADA" if selected else "EQUIPAR"
			action.disabled = selected
		else:
			var lines := PackedStringArray()
			lines.append("Fase %02d  •  $ %d / %d" % [recipe["stage"],career["cash"],recipe["cash"]])
			for key in recipe["materials"]:
				lines.append("%s: %d / %d" % [Loot.ITEMS[key]["label"],career["loot_"+key],recipe["materials"][key]])
			req.text = "\n".join(lines)
			action.text = "FABRICAR" if Arsenal.can_craft(career,kind) else "BLOQUEADA"
			action.disabled = not Arsenal.can_craft(career,kind)

func _act(kind: String) -> void:
	var career := Career.read(career_path)
	var result: Dictionary = Career.equip_weapon(kind,career_path) if Arsenal.owned(career,kind) else Career.craft_weapon(kind,career_path)
	status.text = str(result["message"])
	refresh()

func _label(parent: Control,value: String,size: int,color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _button(parent: Control,value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 64
	button.add_theme_font_size_override("font_size",24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20,0.27,0.18)
	style.border_color = Color(0.48,0.56,0.37)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal",style)
	parent.add_child(button)
	return button
