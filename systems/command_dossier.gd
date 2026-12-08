extends Control
const UI = preload("res://systems/ui_theme.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Branding = preload("res://systems/branding.gd")
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
const Campaign = preload("res://systems/campaign.gd")
var profile_path := Profile.PATH
var data: Dictionary
var list: VBoxContainer
var tabs: Array[Button] = []
var section := 0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.build()
	data = Profile.read(profile_path)
	Branding.add_backdrop(self,Branding.WALLPAPER,0.84)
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
	back.custom_minimum_size = Vector2(130,48)
	top.add_child(back)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	var title := label(top,"DOSSIÊ / OPERADOR",30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(top,"DADOS LOCAIS · OFFLINE",16,UI.MUTED)
	var strip := HBoxContainer.new()
	page.add_child(strip)
	for i in range(3):
		var tab := Button.new()
		tab.text = ["CARREIRA","MARCOS","EM DESENVOLVIMENTO"][i]
		tab.custom_minimum_size = Vector2(0,48)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(tab)
		tab.pressed.connect(show_section.bind(i))
		tabs.append(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	scroll.add_child(list)
	show_section(0)

func label(parent: Control,value: String,font_size: int=18,tint: Color=UI.TEXT) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",tint)
	parent.add_child(item)
	return item

func card(title: String,description: String,art_id: String,value: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.skin("panel",14.0))
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",15)
	panel.add_child(row)
	if Atlas.available():
		Atlas.picture(row,art_id,Vector2(126,76))
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	label(body,title,22,UI.GOLD)
	var desc := label(body,description,17,UI.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(row,value,21)

func show_section(index: int) -> void:
	section = clampi(index,0,2)
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for i in range(tabs.size()):
		var button: Button = tabs[i]
		for state in ["normal","hover","pressed"]:
			button.remove_theme_stylebox_override(state)
		if i==section:
			UI.primary(button)
	var stars := 0
	for i in range(Campaign.STAGES.size()):
		stars += int(data["campaign_stars_"+str(i)])
	if section==0:
		card("OPERADOR / "+str(Classes.DATA[data["class_id"]]["name"]).to_upper(),"Experiência permanente registrada no aparelho.","operator_portrait","NÍVEL %d  ·  %d XP" % [Classes.level(int(data["xp"])),data["xp"]])
		card("OPERAÇÕES","Partidas registradas e extrações bem-sucedidas.","result_extraction","%d / %d" % [data["wins"],data["runs"]])
		card("COMBATE","Total de eliminações e chefes registrados.","hud_boss","%d ABATES · %d CHEFES" % [data["kills"],int(data["boss_kills"])+int(data["survival_bosses"])])
		card("CAMPANHA","Estrelas conquistadas nos capítulos existentes.","campaign_city","%d / 15" % stars)
		card("SOBREVIVÊNCIA","Maior onda registrada.","survival","ONDA %d" % data["best_wave"])
	elif section==1:
		card("PRIMEIRA EXTRAÇÃO","Conclua uma operação. Marco de referência, sem recompensa extra fictícia.","medal_extraction","%d / 1" % mini(int(data["wins"]),1))
		card("VETERANO","Registre 100 abates.","medal_hunter","%d / 100" % mini(int(data["kills"]),100))
		card("CONQUISTA DA REGIÃO","Complete as 15 estrelas da campanha.","medal_containment","%d / 15" % stars)
		card("RESISTÊNCIA","Chegue à onda 10 na sobrevivência.","medal_survival","%d / 10" % mini(int(data["best_wave"]),10))
	else:
		card("EVENTOS LOCAIS","Área reservada para desafios futuros; não há calendário ou evento ativo fictício.","future_event_horde","PLANEJADO")
		card("NOVAS REGIÕES","Identidade visual preparada para novas áreas da campanha.","region_port","PLANEJADO")
		card("EQUIPAMENTOS AVANÇADOS","Arte de referência para expansões de inventário; sem itens compráveis fictícios.","mod_chip","PLANEJADO")
		card("RECONHECIMENTOS","Emblemas e recompensas de carreira em planejamento.","rank_emblem","PLANEJADO")
		card("TEMPORADAS","Referência visual para conteúdo futuro exclusivamente local, sem serviço online.","future_season","PLANEJADO")
