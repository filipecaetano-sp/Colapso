extends Control
const Challenges = preload("res://systems/challenges.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Daily = preload("res://systems/daily_challenge.gd")
const Profile = preload("res://systems/profile.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Loader = preload("res://systems/scene_loader.gd")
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
	page.add_theme_constant_override("separation",12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	_button(top,"‹ MENU","menu")
	var title := _label(top,"SOBREVIVÊNCIA / DESAFIOS",28,Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var data := Profile.read()
	var difficulty: String = data["difficulty_id"]
	_label(top,Difficulty.title(difficulty).to_upper(),20,Color("#dfba79"))
	_button(top,"EVENTOS","events")
	_label(page,"Desafios sem reviver. Recompensas únicas por dificuldade; recordes separados.",18,Color("#a9b7c5"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	scroll.add_child(list)
	_card(list,"SOBREVIVÊNCIA INFINITA","Modo clássico, sem limite de ondas. Recorde: %d" % int(data["best_wave_"+difficulty]),"endless")
	var day := Daily.today()
	var daily_spec: Dictionary = Challenges.spec(Daily.contract(day))
	var daily_reward := "Prêmio: $%d · %d XP · %d peças" % [int(Daily.REWARD["cash"])+Difficulty.bonus(difficulty,int(Daily.REWARD["cash"]),true),int(Daily.REWARD["xp"])+Difficulty.bonus(difficulty,int(Daily.REWARD["xp"]),true),int(Daily.REWARD["parts"])+Difficulty.bonus(difficulty,int(Daily.REWARD["parts"]),true)] if Daily.claimable(day,int(data["challenge_daily_claimed_day"])) else "Prêmio diário indisponível ou já recebido"
	var daily_record := float(data["challenge_daily_time_"+difficulty]) if day==int(data["challenge_daily_claimed_day"]) else 0.0
	var daily_note := " · Recorde: %d:%02d" % [floori(daily_record/60.0),int(daily_record)%60] if daily_record>0.0 else ""
	_card(list,"DESAFIO DIÁRIO · "+Daily.day_label(day),str(daily_spec["name"])+" · "+str(Daily.value(day,"name",""))+"\n"+str(daily_spec["brief"])+" "+str(Daily.value(day,"brief",""))+"\n"+daily_reward+daily_note+" · Dias vencidos: %d · 00:00 UTC" % int(data["challenge_daily_days"]),"challenge_daily")
	for id in Challenges.all_ids():
		if id==Challenges.SPECIAL_IDS[0]:
			_label(list,"OPERAÇÕES ESPECIAIS",23,Color("#dfba79"))
		var spec: Dictionary = Challenges.spec(id)
		var waves := int(data[Challenges.record_key(id,difficulty,"waves")])
		var best := float(data[Challenges.record_key(id,difficulty,"time")])
		var wins := int(data[Challenges.record_key(id,difficulty,"wins")])
		var reward := "Recompensa inicial: $%d · %d XP · %d peças" % [int(spec["cash"])+Difficulty.bonus(difficulty,int(spec["cash"]),true),int(spec["xp"])+Difficulty.bonus(difficulty,int(spec["xp"]),true),int(spec["parts"])+Difficulty.bonus(difficulty,int(spec["parts"]),true)] if wins==0 else "Recompensa inicial recebida"
		var record := "Recorde: %d:%02d" % [floori(best/60.0),int(best)%60] if best>0.0 else "Melhor: %d/%d ondas" % [waves,int(spec["waves"])]
		_card(list,str(spec["name"]).to_upper(),str(spec["brief"])+"\n"+record+" · "+reward,"challenge_"+id)
func _label(parent: Control,value: String,points: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _button(parent: Control,value: String,route: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(145,48)
	parent.add_child(button)
	button.pressed.connect(func(): Loader.go(get_tree(),"res://scenes/"+route+".tscn"))
	return button
func _card(parent: Control,title: String,brief: String,route: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.frame(Color("#202932"),Color("#46545e"),12.0))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	_label(info,title,22,Color.WHITE)
	var desc := _label(info,brief,16,Color("#b5c0ca"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.primary(_button(row,"INICIAR",route))
