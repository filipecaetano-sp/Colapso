extends Control
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.045,0.048,0.055)
	var trim := ColorRect.new()
	trim.color = Color("#9f343a")
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trim)
	trim.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	trim.offset_bottom = 4
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 440
	list.add_theme_constant_override("separation",10)
	center.add_child(list)
	_label(list,"OPERAÇÃO DE CONTENÇÃO",19)
	_label(list,"COLAPSO",58)
	_label(list,"SUBÚRBIO  /  01 · ROTA DE EXTRAÇÃO",22)
	var career := Profile.read()
	_label(list,"XP %d   •   $ %d   •   EXTRAÇÕES %d" % [career["xp"],career["cash"],career["wins"]],18)
	var training := Button.new()
	training.text = "%s · NÍVEL %d · %d PONTOS" % [Classes.DATA[career["class_id"]]["name"].to_upper(),Classes.level(int(career["xp"])),Classes.available(career)]
	training.custom_minimum_size.y = 48
	training.add_theme_font_size_override("font_size",20)
	list.add_child(training)
	training.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/training.tscn"))
	var play := Button.new()
	play.text = "CAMPANHA · 5 CAPÍTULOS"
	play.custom_minimum_size.y = 50
	play.add_theme_font_size_override("font_size",25)
	list.add_child(play)
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/campaign.tscn"))
	_label(list,"MISSÕES LIVRES",17)
	for mode in [["OPERAÇÃO DE CONTENÇÃO","operation"],["EXTRAÇÃO CLÁSSICA","mission"],["RESGATAR VIP","rescue"],["RESTABELECER ENERGIA","power"],["RECUPERAR VACINA","vaccine"],["SOBREVIVÊNCIA INFINITA","endless"]]:
		var choice := Button.new()
		choice.text = mode[0]
		choice.custom_minimum_size.y = 44
		choice.add_theme_font_size_override("font_size",21)
		list.add_child(choice)
		choice.pressed.connect(_start.bind(str(mode[1])))
	_label(list,"Ondas: %d  •  Tokens: %d  •  Chefes extraídos: %d" % [career["best_wave"],career["tokens"],career["boss_kills"]],16)
	var inventory := Button.new()
	inventory.text = "ARSENAL E EQUIPAMENTOS"
	inventory.custom_minimum_size.y = 48
	inventory.add_theme_font_size_override("font_size",22)
	list.add_child(inventory)
	inventory.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/inventory.tscn"))
	var workshop := Button.new()
	workshop.text = "OFICINA · MODIFICAÇÕES"
	workshop.custom_minimum_size.y = 48
	list.add_child(workshop)
	workshop.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn"))
	_label(list,"Peças: %d  •  Recupere equipamentos e aprimore suas armas." % career["parts"],16)
	_label(list,"WASD + mouse no PC | Dois controles no celular",17)
	_label(list,"Versão "+str(ProjectSettings.get_setting("application/config/version"))+" · Offline",16)
	var credits := Button.new()
	credits.text = "CRÉDITOS E LICENÇAS"
	credits.custom_minimum_size.y = 42
	list.add_child(credits)
	credits.pressed.connect(_credits)
func _label(parent: Control,value: String,font: int) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font)
	parent.add_child(label)


func _start(mode: String) -> void:
	get_tree().change_scene_to_file("res://scenes/"+mode+".tscn")

func _credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Créditos de recursos"
	dialog.dialog_text = "Animated Top Down Survivor Player — Riley Gombart\nCC BY 3.0 · https://creativecommons.org/licenses/by/3.0/\nhttps://opengameart.org/node/38111\nAdaptações: seleção de quadros, escala, composição e cor.\n\nAnimated Top Down Zombie — Riley Gombart (CC0)\nAsphalt Road Texture — ForKotLow (CC0)\nMateriais Concrete007 e Concrete031 — ambientCG (CC0)\nÁudio: amostras CC0 com proveniência no projeto.\nhttps://github.com/filipecaetano-sp/Colapso"
	add_child(dialog)
	dialog.popup_centered(Vector2i(800,430))
