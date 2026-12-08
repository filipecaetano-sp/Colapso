extends Control
const Profile = preload("res://systems/profile.gd")
const Graphics = preload("res://systems/graphics.gd")
var graphics_button: Button
const Classes = preload("res://systems/classes.gd")
const Weapons = preload("res://systems/weapons.gd")
const Campaign = preload("res://systems/campaign.gd")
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
	Branding.add_backdrop(self,Branding.WALLPAPER,0.70)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,16)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",8)
	margin.add_child(page)
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation",14)
	page.add_child(header)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation",0)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	var logo := Branding.texture(Branding.LOGO)
	if logo!=null:
		var mark := TextureRect.new()
		mark.texture = logo
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.custom_minimum_size = Vector2(220,46)
		mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brand.add_child(mark)
	else:
		_label(brand,"COLAPSO",42,UI.TEXT)
	_label(brand,"COMANDO TÁTICO  /  OPERAÇÕES",15,UI.MUTED)
	_metric(header,"CRÉDITOS","$ %d" % career["cash"],"currency_credit")
	_metric(header,"PEÇAS",str(career["parts"]),"currency_parts")
	_metric(header,"TOKENS",str(career["tokens"]),"currency_token")
	dashboard = HBoxContainer.new()
	dashboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dashboard.add_theme_constant_override("separation",14)
	page.add_child(dashboard)
	_build_operator(dashboard)
	var space := Control.new()
	space.custom_minimum_size.x = 8
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard.add_child(space)
	space.custom_minimum_size.x = 0
	_build_operations(dashboard)
	footer = HBoxContainer.new()
	footer.add_theme_constant_override("separation",10)
	page.add_child(footer)
	var status := _label(footer,"OFFLINE · "+str(ProjectSettings.get_setting("application/config/version")),14,UI.MUTED)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var recovery := _button(footer,"ESTOQUE · %d" % Loot.count(career),_start.bind("recovery"),Vector2(155,42))
	Atlas.icon(recovery,"crate_basic",36)
	if Loot.count(career)>0:
		UI.primary(recovery)
	graphics_button = _button(footer,"GRÁFICOS: "+Graphics.NAMES[Graphics.read(profile_path)].to_upper(),_graphics,Vector2(180,42))
	Atlas.icon(graphics_button,"icon_settings")
	Atlas.icon(_button(footer,"CONTROLES",_controls,Vector2(150,42)),"icon_controls")
	_button(footer,"CRÉDITOS",_credits,Vector2(150,42))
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
	block.custom_minimum_size.x = 116
	_label(block,caption,13,UI.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	block.add_child(row)
	if Atlas.available():
		Atlas.picture(row,id,Vector2(25,25))
	_label(row,value,23,UI.GOLD)
func _build_operator(parent: Control) -> void:
	var col := _panel(parent,Color("#657780"))
	var panel := col.get_parent() as PanelContainer
	panel.custom_minimum_size.x = 300
	var class_id: String = career["class_id"]
	var spec: Dictionary = Classes.DATA[class_id]
	var class_label := _label(col,"OPERADOR  /  "+str(spec["name"]).to_upper(),20,spec["color"])
	class_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var level := Classes.level(int(career["xp"]))
	_label(col,"NÍVEL %d    ·    %d XP" % [level,career["xp"]],17,UI.MUTED)
	var xp := ProgressBar.new()
	xp.max_value = Classes.XP_PER_POINT
	xp.value = int(career["xp"])%Classes.XP_PER_POINT
	xp.show_percentage = false
	xp.custom_minimum_size.y = 9
	col.add_child(xp)
	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel",UI.frame(Color("#101920"),Color("#3f545e"),0.0))
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_panel.custom_minimum_size.y = 96
	col.add_child(preview_panel)
	preview_area = Control.new()
	preview_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_area.clip_contents = true
	preview_panel.add_child(preview_area)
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
		var portrait_rect := TextureRect.new()
		portrait_rect.texture = portrait
		portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_area.add_child(portrait_rect)
		portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_area.resized.connect(_center_preview)
	_center_preview.call_deferred()
	var weapon: int = career["weapon_start"]
	var weapon_texture := Weapons.preview_texture(weapon)
	var weapon_row := HBoxContainer.new()
	col.add_child(weapon_row)
	var icon := TextureRect.new()
	icon.texture = weapon_texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(80,36)
	weapon_row.add_child(icon)
	var w := VBoxContainer.new()
	weapon_row.add_child(w)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var weapon_name := _label(w,str(Weapons.DATA[weapon]["name"]),16,Weapons.COLORS[preview.weapon_tier])
	weapon_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(w,"ARMA INICIAL · +%d" % career["weapon_rank_"+str(weapon)],13,UI.MUTED)
	nav_buttons.append(_button(col,"TREINAMENTO · %d P" % Classes.available(career),_start.bind("training"),Vector2(0,44)))
	nav_buttons.append(_button(col,"ARSENAL / EQUIPAMENTOS",_start.bind("inventory"),Vector2(0,44)))
	nav_buttons.append(_button(col,"OFICINA TÁTICA",_start.bind("workshop"),Vector2(0,44)))
	for i in range(nav_buttons.size()):
		nav_buttons[i].add_theme_font_size_override("font_size",16)
		Atlas.icon(nav_buttons[i],["icon_training","icon_arsenal","icon_workshop"][i],22)
	var dossier_button := _button(col,"DOSSIÊ / CATÁLOGO",_start.bind("dossier"),Vector2(0,44))
	dossier_button.add_theme_font_size_override("font_size",16)
	Atlas.icon(dossier_button,"icon_achievement",22)
func _center_preview() -> void:
	if is_instance_valid(preview_area) and is_instance_valid(preview):
		preview.position = preview_area.size*0.5
func _process(delta: float) -> void:
	if is_instance_valid(preview) and preview.visible:
		preview.update_art(delta,Vector2.ZERO,Vector2.from_angle(-0.65))
func _build_operations(parent: Control) -> void:
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 680
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",8)
	parent.add_child(right)
	var hero := _panel(right,Color("#a25950"))
	var hero_panel := hero.get_parent() as PanelContainer
	hero_panel.size_flags_vertical = Control.SIZE_FILL
	var headline := HBoxContainer.new()
	headline.add_theme_constant_override("separation",12)
	hero.add_child(headline)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headline.add_child(title_box)
	_label(title_box,"CAMPANHA  /  REGIÃO 01",15,Color("#ffab74"))
	_label(title_box,"COLAPSO URBANO",30,UI.TEXT)
	if Atlas.available():
		Atlas.picture(headline,"campaign_city",Vector2(154,60))
	var total := 0
	var next_index := 0
	for i in range(Campaign.STAGES.size()):
		var stars: int = career["campaign_stars_"+str(i)]
		total += stars
		if stars>0 and i<Campaign.STAGES.size()-1:
			next_index = i+1
	var next_stage: Dictionary = Campaign.STAGES[next_index]
	var next_label := _label(hero,"PRÓXIMO CAPÍTULO · "+str(next_stage["name"]).to_upper() if total<15 else "CAMPANHA CONCLUÍDA · REJOGUE",16,UI.MUTED)
	next_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var brief := _label(hero,str(next_stage["brief"]),15,UI.MUTED)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := ProgressBar.new()
	bar.max_value = 15
	bar.value = total
	bar.show_percentage = false
	bar.custom_minimum_size.y = 9
	hero.add_child(bar)
	_label(hero,"%d / 15 ESTRELAS" % total,15,UI.GOLD)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	hero.add_child(actions)
	primary_button = _button(actions,"INICIAR OPERAÇÃO  ›",_start.bind("campaign"),Vector2(0,58))
	multiplayer_button = _button(actions,"MULTIPLAYER · LAN",_start.bind("multiplayer"),Vector2(220,58))
	Atlas.icon(multiplayer_button,"radio",24)
	multiplayer_button.tooltip_text = "Lobby de rede em desenvolvimento; combate cooperativo ainda indisponível."
	Atlas.icon(primary_button,"icon_play")
	UI.primary(primary_button)
	_label(right,"MISSÕES LIVRES",17,UI.MUTED)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",6)
	right.add_child(grid)
	for mode in [["CONTENÇÃO","operation","containment"],["EXTRAÇÃO","mission","extraction"],["RESGATE VIP","rescue","vip"],["REDE ELÉTRICA","power","power"],["RECUPERAR VACINA","vaccine","vaccine"],["SOBREVIVÊNCIA","endless","survival"]]:
		var mission_button := _button(grid,str(mode[0]),_start.bind(str(mode[1])),Vector2(0,52))
		mission_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mission_button.add_theme_font_size_override("font_size",17)
		Atlas.icon(mission_button,str(mode[2]),112)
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
			graphics_button.text = "GRÁFICOS: "+Graphics.NAMES[choices.selected].to_upper()
		else:
			push_warning("Não foi possível salvar qualidade gráfica.")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(640,320))
func _controls() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Controles"
	dialog.dialog_text = "Celular: controle esquerdo para mover, direito para mirar e atirar.\nBotões inferiores: recarregar, trocar arma, faca (campanha), granada, ação e habilidade.\nPC: WASD + mouse, R recarrega, Q troca, G granada, E ação, F habilidade, V faca (campanha)."
	add_child(dialog)
	dialog.popup_centered(Vector2i(820,260))
func _credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Créditos de recursos"
	dialog.dialog_text = "Animated Top Down Survivor Player — Riley Gombart\nCC BY 3.0 · https://creativecommons.org/licenses/by/3.0/\nhttps://opengameart.org/node/38111\nAdaptações: seleção de quadros, escala, composição e cor.\n\nAnimated Top Down Zombie — Riley Gombart (CC0)\nAsphalt Road Texture — ForKotLow (CC0)\nMateriais Concrete007 e Concrete031 — ambientCG (CC0)\nÁudio: amostras CC0 com proveniência no projeto.\nhttps://github.com/filipecaetano-sp/Colapso"
	add_child(dialog)
	dialog.popup_centered(Vector2i(800,430))
