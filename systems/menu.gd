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
	_label(list,"EQUIPAMENTO",19)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation",8)
	list.add_child(slots)
	for slot in Profile.SLOTS:
		var toggle := CheckButton.new()
		toggle.text = str(Profile.LABELS[slot])
		toggle.disabled = not career["owned_"+slot]
		toggle.button_pressed = career["equip_"+slot]
		toggle.add_theme_font_size_override("font_size",16)
		slots.add_child(toggle)
		toggle.toggled.connect(_equip.bind(slot,toggle))
	_label(list,"Encontre equipamentos nas casas e extraia para desbloquear.",16)
	_label(list,"WASD + mouse no PC | Dois controles no celular",17)
	_label(list,"Protótipo 0.3.0 · Offline",16)
func _label(parent: Control,value: String,font: int) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font)
	parent.add_child(label)

func _equip(enabled: bool,slot: String,toggle: CheckButton) -> void:
	if Profile.set_equipped(slot,enabled)!=OK:
		toggle.set_pressed_no_signal(not enabled)
