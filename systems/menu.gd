extends Control
const Profile = preload("res://systems/profile.gd")
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.075,0.092,0.085)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 440
	list.add_theme_constant_override("separation",16)
	center.add_child(list)
	_label(list,"OPERAÇÃO DE CONTENÇÃO",19)
	_label(list,"COLAPSO",72)
	_label(list,"SUBÚRBIO  /  01 · ROTA DE EXTRAÇÃO",22)
	var career := Profile.read()
	_label(list,"XP %d   •   $ %d   •   EXTRAÇÕES %d" % [career["xp"],career["cash"],career["wins"]],18)
	var play := Button.new()
	play.text = "INICIAR MISSÃO"
	play.custom_minimum_size.y = 65
	play.add_theme_font_size_override("font_size",25)
	list.add_child(play)
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/mission.tscn"))
	for mode in [["RESGATAR VIP","rescue"],["SOBREVIVÊNCIA INFINITA","endless"]]:
		var choice := Button.new()
		choice.text = mode[0]
		choice.custom_minimum_size.y = 52
		choice.add_theme_font_size_override("font_size",21)
		list.add_child(choice)
		choice.pressed.connect(_start.bind(str(mode[1])))
	_label(list,"Recorde de ondas: %d  •  Tokens: %d" % [career["best_wave"],career["tokens"]],16)
	var inventory := Button.new()
	inventory.text = "ARSENAL E EQUIPAMENTOS"
	inventory.custom_minimum_size.y = 56
	inventory.add_theme_font_size_override("font_size",22)
	list.add_child(inventory)
	inventory.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/inventory.tscn"))
	_label(list,"Peças: %d  •  Recupere equipamentos e aprimore suas armas." % career["parts"],16)
	_label(list,"WASD + mouse no PC | Dois controles no celular",17)
	_label(list,"Protótipo 0.6.0 · Offline",16)
func _label(parent: Control,value: String,font: int) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font)
	parent.add_child(label)


func _start(mode: String) -> void:
	get_tree().change_scene_to_file("res://scenes/"+mode+".tscn")
