extends Control
const Profile = preload("res://systems/profile.gd")
const Graphics = preload("res://systems/graphics.gd")
var graphics_button: Button
const Classes = preload("res://systems/classes.gd")
const Masteries = preload("res://systems/masteries.gd")
const Weapons = preload("res://systems/weapons.gd")
const Campaign = preload("res://systems/campaign.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Loot = preload("res://systems/loot.gd")
const Items = preload("res://systems/items.gd")
const UI = preload("res://systems/ui_theme.gd")
const Art = preload("res://systems/actor_art.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Branding = preload("res://systems/branding.gd")
const Loader = preload("res://systems/scene_loader.gd")
const ICONS = [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]
var profile_path := Profile.PATH
var preview
var preview_area: Control
var career: Dictionary
var primary_button: Button
var multiplayer_button: Button
var mode_buttons: Array[Button] = []
var nav_buttons: Array[Button] = []
var header: HBoxContainer
var dashboard: HBoxContainer
var footer: HBoxContainer
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_feature("android"):
		get_window().mode = Window.MODE_FULLSCREEN
	theme = UI.build()
	career = Profile.read(profile_path)
	Branding.add_backdrop(self,Branding.WALLPAPER,0.89)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,12)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",5)
	margin.add_child(page)
	dashboard = HBoxContainer.new()
	dashboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dashboard.add_theme_constant_override("separation",12)
	page.add_child(dashboard)
	_build_rail(dashboard)
	_build_operations(dashboard)
	_build_operator(dashboard)
	footer = HBoxContainer.new()
	page.add_child(footer)
	_label(footer,"OFFLINE · "+str(ProjectSettings.get_setting("application/config/version")),12,UI.MUTED)

func _build_rail(parent: Control) -> void:
	var rail := VBoxContainer.new()
	rail.custom_minimum_size.x = 76
	rail.add_theme_constant_override("separation",5)
	parent.add_child(rail)
	var mark := TextureRect.new()
	mark.texture = Atlas.modern_or("logo",Branding.texture(Branding.LOGO))
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(76,66)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.add_child(mark)
	var routes := [["Início","icon_home","home"],["Campanha","icon_target","campaign"],["Arsenal","icon_arsenal","inventory"],["Estoque","ammo_rifle","recovery"],["Oficina","icon_workshop","workshop"],["Treinamento","icon_training","training"],["Dossiê","icon_dossier","dossier"],["Coleção","icon_book","collection"]]
	for route in routes:
		var id: String = str(route[2])
		var button := Button.new()
		button.custom_minimum_size = Vector2(76,55)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = str(route[0])
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size",11)
		var captions := {"home":"INÍCIO","campaign":"MISSÕES","inventory":"ARSENAL","recovery":"ESTOQUE","workshop":"OFICINA","training":"TREINO","dossier":"DOSSIÊ","collection":"COLEÇÃO"}
		button.text = str(captions.get(id,route[0]))
		rail.add_child(button)
		var art := Atlas.art(str(route[1]))
		if art!=null:
			Atlas.icon(button,str(route[1]),25)
		else:
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		if id=="home":
			UI.primary(button)
			button.pressed.connect(func(): primary_button.grab_focus())
		else:
			button.pressed.connect(_start.bind(id))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_child(spacer)
	var exit := _button(rail,"",_confirm_exit,Vector2(64,48))
	exit.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Atlas.icon(exit,"icon_exit",30)
	if exit.icon==null:
		exit.text = "SAIR"

func _confirm_exit() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Encerrar COLAPSO"
	dialog.dialog_text = "Sair do jogo? Seu progresso permanece salvo."
	add_child(dialog)
	dialog.confirmed.connect(func(): get_tree().quit())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(460,180))

func _label(parent: Control,value: String,font_size: int=18,tint: Color=UI.TEXT) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _button(parent: Control,value: String,callback: Callable,minimum: Vector2=Vector2(0,48)) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = minimum
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
func _panel(parent: Control,edge: Color=UI.EDGE) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.skin("panel",8.0))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",5)
	panel.add_child(content)
	return content
func _metric(parent: Control,caption: String,value: String,id: String) -> void:
	var block := _panel(parent)
	block.custom_minimum_size.x = 91
	block.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(block,caption,12,UI.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	block.add_child(row)
	if Atlas.available():
		Atlas.picture(row,id,Vector2(23,23))
	_label(row,value,21,UI.GOLD)
func _build_operator(parent: Control) -> void:
	var col := _panel(parent)
	var panel := col.get_parent() as PanelContainer
	panel.custom_minimum_size.x = 398
	panel.size_flags_horizontal = Control.SIZE_FILL
	col.add_theme_constant_override("separation",10)
	var class_id: String = career["class_id"]
	var spec: Dictionary = Classes.DATA[class_id]
	_label(col,"// OPERADOR / "+str(spec["name"]).to_upper(),19,Color("#f2a05c"))
	var operator_row := HBoxContainer.new()
	operator_row.add_theme_constant_override("separation",12)
	col.add_child(operator_row)
	preview_area = Control.new()
	preview_area.custom_minimum_size = Vector2(170,150)
	preview_area.clip_contents = true
	preview_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	operator_row.add_child(preview_area)
	preview = Art.new()
	preview.operator_enabled = true
	var ranks := {}
	for slot in Profile.SLOTS:
		ranks[slot] = career.get("armor_rank_"+slot,0)
	preview.configure_identity(class_id,ranks)
	preview.weapon = int(career["weapon_start"])
	preview.weapon_tier = Items.weapon_tier(career,preview.weapon)
	for slot in Profile.SLOTS:
		preview.equipment[slot] = career["equip_"+slot]
	preview.scale = Vector2(2.2,2.2)
	preview.facing = -0.65
	preview.gait_angle = -0.65
	preview_area.add_child(preview)
	var portrait := Atlas.art("operator_portrait")
	if portrait==null:
		portrait = Branding.texture(Branding.ICON)
	if portrait!=null:
		preview.hide()
		var image := TextureRect.new()
		image.texture = portrait
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_area.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_area.resized.connect(_center_preview)
	_center_preview.call_deferred()
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",10)
	operator_row.add_child(details)
	_label(details,Masteries.career_rank(Classes.level(int(career["xp"]))).to_upper(),15,UI.GOLD)
	_label(details,"NÍVEL %d  ·  %d XP" % [Classes.level(int(career["xp"])),career["xp"]],15,UI.TEXT)
	var xp := ProgressBar.new()
	xp.max_value = Classes.XP_PER_POINT
	xp.value = int(career["xp"])%Classes.XP_PER_POINT
	xp.show_percentage = false
	xp.custom_minimum_size.y = 10
	details.add_child(xp)
	var weapon: int = career["weapon_start"]
	var icon := TextureRect.new()
	icon.texture = Weapons.preview_texture(weapon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(96,42)
	details.add_child(icon)
	var weapon_name := _label(details,str(Weapons.DATA[weapon]["name"]),16,Weapons.COLORS[preview.weapon_tier])
	weapon_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(details,"ARMA INICIAL · +%d" % career["weapon_rank_"+str(weapon)],12,UI.MUTED)
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",7)
	col.add_child(metrics)
	_metric(metrics,"CRÉDITOS","$ %d" % career["cash"],"currency_credit")
	_metric(metrics,"PEÇAS",str(career["parts"]),"currency_parts")
	_metric(metrics,"TOKENS",str(career["tokens"]),"currency_token")
	_label(col,"// AÇÕES RÁPIDAS",17,UI.MUTED)
	var quick := GridContainer.new()
	quick.columns = 2
	quick.add_theme_constant_override("h_separation",8)
	quick.add_theme_constant_override("v_separation",8)
	col.add_child(quick)
	for item in [["TREINAMENTO · %d P" % Classes.available(career),"training","icon_training"],["ARSENAL /\nEQUIPAMENTOS","inventory","icon_arsenal"],["OFICINA TÁTICA","workshop","icon_workshop"],["DOSSIÊ /\nCATÁLOGO","dossier","icon_achievement"]]:
		var b := _button(quick,str(item[0]),_start.bind(str(item[1])),Vector2(0,58))
		b.add_theme_font_size_override("font_size",14)
		Atlas.icon(b,str(item[2]),27)
		if str(item[1])!="dossier":
			nav_buttons.append(b)
	var stretch := Control.new()
	stretch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stretch)
	_label(col,"// UTILITÁRIOS",17,UI.MUTED)
	var utilities := GridContainer.new()
	utilities.columns = 4
	utilities.add_theme_constant_override("h_separation",6)
	col.add_child(utilities)
	var recovery := _utility(utilities,"ESTOQUE\n%d" % Loot.count(career),"crate_basic",_start.bind("recovery"))
	if Loot.count(career)>0:
		UI.primary(recovery)
	graphics_button = _utility(utilities,"GRÁFICOS\n"+Graphics.NAMES[Graphics.read(profile_path)].to_upper(),"icon_settings",_graphics)
	_utility(utilities,"CONTROLES","icon_controls",_controls)
	_utility(utilities,"CRÉDITOS","icon_credits",_credits)

func _utility(parent: Control,value: String,id: String,callback: Callable) -> Button:
	var b := _button(parent,value,callback,Vector2(86,84))
	b.add_theme_font_size_override("font_size",12)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	Atlas.icon(b,id,28)
	return b

func _center_preview() -> void:
	if is_instance_valid(preview_area) and is_instance_valid(preview):
		preview.position = preview_area.size*0.5
func _process(delta: float) -> void:
	if is_instance_valid(preview) and preview.visible:
		preview.update_art(delta,Vector2.ZERO,Vector2.from_angle(-0.65))
func _build_operations(parent: Control) -> void:
	var right := _panel(parent)
	var shell := right.get_parent() as PanelContainer
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.custom_minimum_size.x = 565
	right.add_theme_constant_override("separation",5)
	header = HBoxContainer.new()
	right.add_child(header)
	var chapter := _button(header,"CAMPANHA / REGIÃO 01",_start.bind("campaign"),Vector2(224,34))
	chapter.size_flags_horizontal = Control.SIZE_FILL
	chapter.add_theme_font_size_override("font_size",14)
	UI.primary(chapter)
	var difficulty_picker := OptionButton.new()
	for id in Difficulty.IDS:
		difficulty_picker.add_item(Difficulty.title(id))
	difficulty_picker.select(Difficulty.IDS.find(career["difficulty_id"]))
	difficulty_picker.custom_minimum_size = Vector2(145,34)
	difficulty_picker.tooltip_text = Difficulty.description(career["difficulty_id"])
	header.add_child(difficulty_picker)
	difficulty_picker.item_selected.connect(func(index: int):
		var id: String = Difficulty.IDS[index]
		if Profile.set_difficulty(id,profile_path)==OK:
			career["difficulty_id"] = id
			difficulty_picker.tooltip_text = Difficulty.description(id)
		else:
			difficulty_picker.select(Difficulty.IDS.find(career["difficulty_id"])))
	var hero := _panel(right,Color("#a25950"))
	var hero_panel := hero.get_parent() as PanelContainer
	hero_panel.size_flags_vertical = Control.SIZE_FILL
	var headline := HBoxContainer.new()
	headline.add_theme_constant_override("separation",12)
	hero.add_child(headline)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headline.add_child(title_box)
	_label(title_box,"COLAPSO URBANO",32,UI.TEXT)
	if Atlas.available():
		Atlas.picture(headline,"campaign_city",Vector2(214,68))
	var total := 0
	var next_index := 0
	for i in range(Campaign.STAGES.size()):
		var stars: int = career["campaign_stars_"+str(i)]
		total += stars
		if stars>0 and i<Campaign.STAGES.size()-1:
			next_index = i+1
	var next_stage: Dictionary = Campaign.STAGES[next_index]
	var next_label := _label(title_box,"PRÓXIMO CAPÍTULO · "+str(next_stage["name"]).to_upper() if total<Campaign.max_stars() else "CAMPANHA CONCLUÍDA · REJOGUE",16,UI.MUTED)
	next_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var brief := _label(hero,str(next_stage["brief"]),14,UI.MUTED)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := ProgressBar.new()
	bar.max_value = Campaign.max_stars()
	bar.value = total
	bar.show_percentage = false
	bar.custom_minimum_size.y = 9
	var stars_row := HBoxContainer.new()
	hero.add_child(stars_row)
	Atlas.picture(stars_row,"icon_star",Vector2(23,23))
	_label(stars_row,"%d / %d ESTRELAS" % [total,Campaign.max_stars()],14,UI.GOLD)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stars_row.add_child(bar)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	hero.add_child(actions)
	primary_button = _button(actions,"INICIAR OPERAÇÃO  ›",_start.bind("campaign"),Vector2(0,54))
	multiplayer_button = _button(actions,"MULTIPLAYER · LAN",_start.bind("multiplayer"),Vector2(194,54))
	multiplayer_button.add_theme_font_size_override("font_size",16)
	Atlas.icon(multiplayer_button,"radio",24)
	multiplayer_button.tooltip_text = "Lobby LAN e treinamento de movimento sincronizado; combate cooperativo ainda indisponível."
	Atlas.icon(primary_button,"icon_play")
	UI.primary(primary_button)
	_label(right,"// MISSÕES LIVRES",17,UI.MUTED)
	var grid := GridContainer.new()
	grid.columns = 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",4)
	right.add_child(grid)
	for mode in [["CONTENÇÃO","operation","containment"],["EXTRAÇÃO","mission","extraction"],["RESGATE VIP","rescue","vip"],["REDE ELÉTRICA","power","power"],["RECUPERAR VACINA","vaccine","vaccine"],["SOBREVIVÊNCIA","challenges","survival"]]:
		var mission_button := _button(grid,str(mode[0]),_start.bind(str(mode[1])),Vector2(0,43))
		mission_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mission_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mission_button.add_theme_font_size_override("font_size",17)
		Atlas.icon(mission_button,str(mode[2]),190)
		mission_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		mission_button.add_theme_constant_override("icon_max_width",190)
		mission_button.add_theme_constant_override("h_separation",12)
		mode_buttons.append(mission_button)
	var record := _panel(right)
	var record_label := _label(record,"CARREIRA · %d EXTRAÇÕES · ONDA %d · %d CHEFES" % [career["wins"],career["best_wave"],career["boss_kills"]+career["survival_bosses"]],15,UI.MUTED)
	record_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
func _start(mode: String) -> void:
	Loader.go(get_tree(),"res://scenes/"+mode+".tscn")
func _graphics() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Qualidade gráfica"
	dialog.ok_button_text = "APLICAR"
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(580,160)
	content.add_theme_constant_override("separation",16)
	dialog.add_child(content)
	var choices := OptionButton.new()
	choices.custom_minimum_size.y = 48
	for name_text in Graphics.NAMES:
		choices.add_item(name_text)
	choices.select(Graphics.read(profile_path))
	content.add_child(choices)
	var description := Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = Graphics.DESCRIPTION[choices.selected]+" Aplique antes de iniciar a próxima missão."
	content.add_child(description)
	var diagnostics := CheckButton.new()
	diagnostics.text = "Diagnóstico de desempenho"
	diagnostics.button_pressed = Graphics.diagnostic_enabled(profile_path)
	diagnostics.custom_minimum_size.y = 48
	content.add_child(diagnostics)
	choices.item_selected.connect(func(index: int): description.text = Graphics.DESCRIPTION[index]+" Aplique antes de iniciar a próxima missão.")
	dialog.confirmed.connect(func():
		if Graphics.save_diagnostic(profile_path,diagnostics.button_pressed)!=OK:
			push_warning("Não foi possível salvar o diagnóstico.")
		if Graphics.save(profile_path,choices.selected)==OK:
			graphics_button.text = "GRÁFICOS\n"+Graphics.NAMES[choices.selected].to_upper()
		else:
			push_warning("Não foi possível salvar qualidade gráfica.")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(640,320))
func _controls() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Controles"
	dialog.dialog_text = "Celular: controle esquerdo para mover. Controle direito: região interna mira sem disparar; região externa mira e dispara.\nBotões inferiores: recarregar, trocar arma, faca (campanha), granada, ação e habilidade.\nPC: WASD + mouse, R recarrega, Q troca, G granada, E ação, F habilidade, V faca (campanha)."
	add_child(dialog)
	dialog.popup_centered(Vector2i(820,260))
func _credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Créditos de recursos"
	dialog.dialog_text = "Animated Top Down Survivor Player — Riley Gombart\nCC BY 3.0 · https://creativecommons.org/licenses/by/3.0/\nhttps://opengameart.org/node/38111\nAdaptações: seleção de quadros, escala, composição e cor.\n\nAnimated Top Down Zombie — Riley Gombart (CC0)\nAsphalt Road Texture — ForKotLow (CC0)\nMateriais Concrete007 e Concrete031 — ambientCG (CC0)\nÁudio: amostras CC0 com proveniência no projeto.\nhttps://github.com/filipecaetano-sp/Colapso"
	add_child(dialog)
	dialog.popup_centered(Vector2i(800,430))
