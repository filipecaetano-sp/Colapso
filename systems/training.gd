extends Control
const Profile = preload("res://systems/profile.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Classes = preload("res://systems/classes.gd")
const Abilities = preload("res://systems/class_abilities.gd")
var profile_path := Profile.PATH
var cards: HBoxContainer
var balance: Label
var feedback: Label
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.build()
	Branding.add_backdrop(self,Branding.WALLPAPER,0.82)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,24)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",16)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	_button(top,"‹ MENU",func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	if Atlas.available():
		Atlas.picture(top,"icon_training",Vector2(36,36))
	var heading := _label(top,"TREINAMENTO / CLASSES",28,Color.WHITE)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance = _label(top,"",20,Color("#e5c78e"))
	feedback = _label(page,"Ganhe 1 ponto a cada 100 XP. As melhorias permanecem ao trocar de classe.",18,Color("#adb9c8"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	cards = HBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation",12)
	scroll.add_child(cards)
	_refresh()
func _label(parent: Control,value: String,font_size: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _button(parent: Control,value: String,callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(120,52)
	button.add_theme_font_size_override("font_size",18)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
func _refresh() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	var data := Profile.read(profile_path)
	var points := Classes.available(data)
	balance.text = "NÍVEL %d  /  %d PONTOS" % [Classes.level(int(data["xp"])),points]
	for id in Classes.IDS:
		var spec: Dictionary = Classes.DATA[id]
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#1d242e")
		style.border_color = spec["color"] if data["class_id"]==id else Color("#46515e")
		style.set_border_width_all(2)
		style.set_corner_radius_all(5)
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			style.set_content_margin(side,16.0)
		panel.add_theme_stylebox_override("panel",style)
		cards.add_child(panel)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 290
		col.add_theme_constant_override("separation",12)
		panel.add_child(col)
		_label(col,str(spec["name"]).to_upper(),28,spec["color"])
		var desc := _label(col,str(spec["description"]),18,Color.WHITE)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(col,"Recarga: %ds · 30 energia" % int(spec["cooldown"]),16,Color("#b5c1d0"))
		var pick := _button(col,"SELECIONADA" if data["class_id"]==id else "SELECIONAR",_select.bind(id))
		pick.disabled = data["class_id"]==id
		if not pick.disabled:
			UI.primary(pick)
		for skill in Classes.SKILLS:
			var rank := Classes.rank(data,id,skill)
			var unlocked := Classes.prerequisites(data,id,skill)
			var skill_row := HBoxContainer.new()
			col.add_child(skill_row)
			var skill_art: String = str({"passive":"skill_armor","active":"skill_heal" if id=="medic" else ("skill_blast" if id=="heavy" else "skill_ammo"),"mastery":"rank_gold","handling":"skill_aim","logistics":"skill_grenade" if id=="heavy" else ("skill_heal" if id=="medic" else "skill_ammo"),"resilience":"skill_armor","specialist":"rank_skull"}.get(skill,"skill_aim"))
			if skill in Abilities.SLOTS:
				skill_art = str(Abilities.spec(id,skill)["art"])
			if Atlas.modern(skill_art)!=null:
				Atlas.picture(skill_row,skill_art,Vector2(38,38))
			var skill_title := _label(skill_row,Classes.skill_name(id,skill),18,spec["color"] if unlocked else UI.MUTED)
			skill_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			skill_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var detail := _label(col,Classes.skill_description(id,skill),16,Color("#c1cbd7"))
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if not unlocked:
				var requirement := _label(col,Classes.prerequisite_text(id,skill),14,UI.GOLD)
				requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var meter := ProgressBar.new()
			meter.max_value = Classes.MAX_RANK
			meter.value = rank
			meter.show_percentage = false
			meter.custom_minimum_size.y = 10
			col.add_child(meter)
			var upgrade := _button(col,"NÍVEL %d/%d · +1" % [rank,Classes.MAX_RANK],_train.bind(id,skill))
			upgrade.disabled = not Classes.can_train(data,id,skill)
		var reset := _button(col,"REDISTRIBUIR %d PONTOS" % Classes.spent_in_class(data,id),_confirm_reset.bind(id))
		reset.disabled = Classes.spent_in_class(data,id)==0

func _confirm_reset(id: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Redistribuir treinamento"
	dialog.dialog_text = "Devolver os pontos desta classe? XP, equipamentos e outras classes serão preservados."
	add_child(dialog)
	dialog.confirmed.connect(func():
		feedback.text = "Pontos devolvidos." if Profile.reset_training(id,profile_path)==OK else "Falha ao salvar."
		_refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(560,190))

func _select(id: String) -> void:
	feedback.text = "Classe selecionada." if Profile.select_class(id,profile_path)==OK else "Não foi possível salvar."
	_refresh()
func _train(id: String,skill: String) -> void:
	feedback.text = "Melhoria permanente adquirida." if Profile.train(id,skill,profile_path)==OK else "Pontos insuficientes ou falha ao salvar."
	_refresh()
