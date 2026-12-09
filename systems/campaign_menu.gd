extends Control
const Campaign = preload("res://systems/campaign.gd")
const Profile = preload("res://systems/profile.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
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
	var back := Button.new()
	back.text = "‹ MENU"
	back.custom_minimum_size = Vector2(120,48)
	top.add_child(back)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	var heading := _label(top,"CAMPANHA / SETORES",28,Color.WHITE)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var data := Profile.read()
	var picker := OptionButton.new()
	for id in Difficulty.IDS:
		picker.add_item(Difficulty.title(id))
	picker.select(Difficulty.IDS.find(data["difficulty_id"]))
	picker.custom_minimum_size = Vector2(145,42)
	picker.tooltip_text = Difficulty.description(data["difficulty_id"])
	top.add_child(picker)
	var total := 0
	for i in range(Campaign.STAGES.size()):
		total += int(data["campaign_stars_"+str(i)])
	_label(top,"ESTRELAS %d / %d" % [total,Campaign.max_stars()],20,Color("#dfba79"))
	var progress := ProgressBar.new()
	progress.max_value = Campaign.max_stars()
	progress.value = total
	progress.show_percentage = false
	progress.custom_minimum_size.y = 9
	page.add_child(progress)
	var difficulty_note := _label(page,Difficulty.description(data["difficulty_id"]),16,Color("#a9b7c5"))
	difficulty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	picker.item_selected.connect(func(index: int):
		var id: String = Difficulty.IDS[index]
		if Profile.set_difficulty(id)==OK:
			data["difficulty_id"] = id
			difficulty_note.text = Difficulty.description(id)
			picker.tooltip_text = difficulty_note.text
		else:
			picker.select(Difficulty.IDS.find(data["difficulty_id"])))
	_label(page,"Conclua cada capítulo para abrir o próximo. Estrelas gerais preservadas.",18,Color("#a9b7c5"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	scroll.add_child(list)
	for i in range(Campaign.STAGES.size()):
		var spec: Dictionary = Campaign.STAGES[i]
		var unlocked := Campaign.unlocked(data,i)
		var stars: int = data["campaign_stars_"+str(i)]
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#202932") if unlocked else Color("#181d22")
		style.border_color = spec["tint"] if unlocked else Color("#394048")
		style.set_border_width_all(1)
		style.border_width_left = 4
		style.set_corner_radius_all(4)
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			style.set_content_margin(side,14.0)
		panel.add_theme_stylebox_override("panel",style)
		list.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",20)
		panel.add_child(row)
		_label(row,"%02d" % (i+1),38,spec["tint"])
		if Atlas.available():
			Atlas.picture(row,["campaign_city","power","vaccine","region_port","extraction","region_port","campaign_city"][i],Vector2(140,76))
		var content := VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(content)
		_label(content,str(spec["name"]).to_upper()+" · "+str(spec["area"]),22,Color.WHITE)
		_label(content,str(spec["brief"]),17,Color("#b5c0ca"))
		var best: float = data["campaign_time_"+str(i)]
		_label(content,"★".repeat(stars)+"☆".repeat(3-stars)+"  |  "+("Recorde: %d:%02d" % [floori(best/60.0),int(best)%60] if best>0.0 else "Sem recorde")+"  |  Bônus inicial $%d / %d XP / %d peças" % [spec["cash"],spec["xp"],spec["parts"]],16,Color("#ddc396"))
		var launch := Button.new()
		launch.text = "REJOGAR" if stars>0 else ("INICIAR" if unlocked else "BLOQUEADO")
		launch.disabled = not unlocked
		if unlocked and stars==0:
			UI.primary(launch)
		launch.custom_minimum_size = Vector2(155,52)
		row.add_child(launch)
		launch.pressed.connect(_launch.bind(i))
func _label(parent: Control,value: String,font_size: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _launch(index: int) -> void:
	if Campaign.unlocked(Profile.read(),index):
		Loader.go(get_tree(),Campaign.scene_path(index))
