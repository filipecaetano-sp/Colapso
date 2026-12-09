extends Control
const UI = preload("res://systems/ui_theme.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Branding = preload("res://systems/branding.gd")
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
const Masteries = preload("res://systems/masteries.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Campaign = preload("res://systems/campaign.gd")
const InfectedRoles = preload("res://systems/infected_roles.gd")
const EliteTraits = preload("res://systems/elite_traits.gd")
var profile_path := Profile.PATH
var data: Dictionary
var list: VBoxContainer
var tabs: Array[Button] = []
var section := 0
var catalog_grid: GridContainer
var skin_grid: GridContainer
const SKINS := ["button_normal","button_hover","button_pressed","button_disabled","panel","primary_normal","primary_hover","primary_pressed","progress_bg","progress_fill"]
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
	for i in range(5):
		var tab := Button.new()
		tab.text = ["CARREIRA","MARCOS","AMEAÇAS / FUTURO","CATÁLOGO VISUAL","MAESTRIAS"][i]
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
	section = clampi(index,0,4)
	catalog_grid = null
	skin_grid = null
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
		card("OPERADOR / "+str(Classes.DATA[data["class_id"]]["name"]).to_upper(),"Patente: "+Masteries.career_rank(Classes.level(int(data["xp"])))+" · Experiência permanente registrada no aparelho.","operator_portrait","NÍVEL %d  ·  %d XP" % [Classes.level(int(data["xp"])),data["xp"]])
		card("OPERAÇÕES","Partidas registradas e extrações bem-sucedidas.","result_extraction","%d / %d" % [data["wins"],data["runs"]])
		card("COMBATE","Total de eliminações e chefes registrados.","hud_boss","%d ABATES · %d CHEFES" % [data["kills"],int(data["boss_kills"])+int(data["survival_bosses"])])
		card("CAMPANHA","Estrelas conquistadas nos capítulos existentes.","campaign_city","%d / %d" % [stars,Campaign.max_stars()])
		card("SOBREVIVÊNCIA","Maior onda registrada.","survival","ONDA %d" % data["best_wave"])
		for id in Difficulty.IDS:
			var total: int = 0
			for i in range(Campaign.STAGES.size()):
				total += int(data.get("campaign_"+str(id)+"_stars_"+str(i),0))
			card(Difficulty.title(id).to_upper(),Difficulty.description(id),"medal_survival","ONDA %d · %d/%d ESTRELAS" % [data["best_wave_"+str(id)],total,Campaign.max_stars()])
	elif section==1:
		card("PRIMEIRA EXTRAÇÃO","Conclua uma operação. Marco de referência, sem recompensa extra fictícia.","medal_extraction","%d / 1" % mini(int(data["wins"]),1))
		card("VETERANO","Registre 100 abates.","medal_hunter","%d / 100" % mini(int(data["kills"]),100))
		card("CONQUISTA DA REGIÃO","Complete todas as estrelas da campanha.","medal_containment","%d / %d" % [stars,Campaign.max_stars()])
		card("RESISTÊNCIA","Chegue à onda 10 na sobrevivência.","medal_survival","%d / 10" % mini(int(data["best_wave"]),10))
	elif section==2:
		for role in InfectedRoles.LIVE:
			var info: Array = InfectedRoles.DATA[role]
			card(str(info[0]).to_upper(),str(info[1]),"hud_boss","INFECTADO")
		for trait_id in EliteTraits.ORDER:
			var trait_data: Dictionary = EliteTraits.DATA[trait_id]
			card(str(trait_data["name"]).to_upper(),str(trait_data["description"]),"hud_boss","ELITE")
		card("ARAUTO","Em fases avançadas, marca uma área de impacto. Saia do círculo antes da detonação.","hud_boss","CHEFE")
		card("SENTINELA","Chefe pesado. Em fases avançadas, anuncia quatro faixas de impacto; esquive pelas diagonais.","hud_boss","CHEFE")
		card("ONDAS ESPECIAIS","No Difícil e Pesadelo, ondas elegíveis alternam Couraçados, Investida e Frenesi. Ondas de chefe não acumulam modificadores.","future_event_horde","DISPONÍVEL")
		card("INSTALAÇÕES EXTERNAS","Pátios, postos de apoio, triagem e depósitos variáveis nos quatro mapas abertos. Cobertura física e rotas preservadas.","icon_target","DISPONÍVEL")
		card("CONTRATOS DE CAMPO","Até três pontos opcionais por mapa aberto. Suprimentos, inteligência e contenção, com recompensas e posições variáveis.","icon_target","DISPONÍVEL")
		card("NOVAS REGIÕES","Identidade visual preparada para novas áreas da campanha.","region_port","PLANEJADO")
		card("GRANADAS TÁTICAS","Alterne fragmentação, fogo e gelo no HUD. Todos os tipos usam a mesma reserva de granadas.","hud_grenade","DISPONÍVEL")
		card("ENERGIA E HABILIDADES","Cada classe possui três habilidades ativas. Desbloqueie as adicionais em Treinamento. A energia é regenerável e compartilhada entre as habilidades.","skill_ammo","DISPONÍVEL")
		card("ARMADURAS ESPECIALIZADAS","Variações de peso, proteção física, química, explosiva e térmica. A resistência térmica está preparada para futuras ameaças.","mod_chip","DISPONÍVEL")
		card("TORRE AUTOMÁTICA","Instalação por $90 durante a missão. Até duas torres; 36 disparos, 24 segundos ou até ser destruída por contato.","mod_chip","DISPONÍVEL")
		card("RECONHECIMENTOS","Patentes por nível de carreira e peças por evolução de maestria.","rank_emblem","DISPONÍVEL")
		card("COFRES SELADOS","Chaves obtidas por primeiras conclusões, chefes extraídos e ondas de chefe concluídas. Abra cofres no depósito, sem compras reais.","crate_basic","DISPONÍVEL")
		card("TEMPORADAS","Referência visual para conteúdo futuro exclusivamente local, sem serviço online.","future_season","PLANEJADO")

	elif section==4:
		label(list,"MAESTRIAS · PROGRESSÃO POR UTILIZAÇÃO",24,UI.GOLD)
		label(list,"Dano efetivo ou vida preservada. Bônus e 2 peças por novo nível; salvos ao encerrar a partida.",16,UI.MUTED)
		for track in Masteries.TRACKS:
			var rank: int = Masteries.rank(data,track)
			var points: float = Masteries.points(data,track)
			var next: float = Masteries.next_threshold(data,track)
			card(str(Masteries.NAMES[track]).to_upper(),Masteries.bonus_text(track,rank),"rank_emblem","%d/5 · %d/%d" % [rank,roundi(minf(points,next)),roundi(next)])
			var meter := ProgressBar.new()
			meter.max_value = next
			meter.value = minf(points,next)
			meter.show_percentage = false
			meter.custom_minimum_size.y = 8
			list.add_child(meter)
	else:
		_build_catalog()

func _catalog_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	list.add_child(grid)
	return grid

func _catalog_tile(grid: GridContainer,id: String,texture: Texture2D) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(panel)
	var body := VBoxContainer.new()
	panel.add_child(body)
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(0,72)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(art)
	var name_label := label(body,id.replace("_"," ").to_upper(),13,UI.MUTED)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _build_catalog() -> void:
	label(list,"BIBLIOTECA DE ARTE · %d RECORTES" % Atlas.catalog_ids().size(),24,UI.GOLD)
	var explanation := label(list,"Acervo de interface atual e conceitos reservados. A arte não representa desbloqueio, item comprável ou recurso jogável.",16,UI.MUTED)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	catalog_grid = _catalog_grid()
	for id in Atlas.catalog_ids():
		_catalog_tile(catalog_grid,str(id),Atlas.art(str(id)))
	label(list,"ESTILOS VETORIAIS · %d" % SKINS.size(),24,UI.GOLD)
	skin_grid = _catalog_grid()
	for id in SKINS:
		_catalog_tile(skin_grid,id,load(UI.KIT+id+".svg") as Texture2D)
