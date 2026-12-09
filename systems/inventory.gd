extends Control
const Profile = preload("res://systems/profile.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Weapons = preload("res://systems/weapons.gd")
const Items = preload("res://systems/items.gd")
const ArmorModels = preload("res://systems/armor_models.gd")
const Masteries = preload("res://systems/masteries.gd")
const ICONS = [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]
const ARMOR_ICONS = [preload("res://assets/art/helmet_armor.svg"),preload("res://assets/art/vest_armor.svg"),preload("res://assets/art/boot_armor.svg"),preload("res://assets/art/gloves_armor.svg"),preload("res://assets/art/pants_armor.svg")]
var profile_path := Profile.PATH
var body: HBoxContainer
var balance: Label
var feedback: Label
var selected := 0
var category_filter := ""
var owned_filter := false
var category_picker: OptionButton
var category_names: Array[String] = [""]
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.build()
	Branding.add_backdrop(self,Branding.WALLPAPER,0.82)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	var back := _button(top,"‹ MENU",Vector2(130,48))
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	var variants := _button(top,"COLEÇÃO",Vector2(125,48))
	variants.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/collection.tscn"))
	if Atlas.available():
		Atlas.picture(top,"icon_arsenal",Vector2(40,32))
	var title := _label(top,"ARSENAL / EQUIPAMENTOS",27,Color("#d7ddcd"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance = _label(top,"",20,Color("#d6be82"))
	feedback = _label(page,"Recupere armas e peças nas missões.",17,Color("#b8c1b1"))
	var filters := HBoxContainer.new()
	page.add_child(filters)
	_label(filters,"CATEGORIA",16,UI.MUTED)
	category_picker = OptionButton.new()
	category_picker.custom_minimum_size = Vector2(210,40)
	category_picker.add_item("Todas")
	for i in range(Weapons.DATA.size()):
		var category := Weapons.category(i)
		if category not in category_names:
			category_names.append(category)
			category_picker.add_item(category)
	filters.add_child(category_picker)
	category_picker.item_selected.connect(_select_category)
	var owned_toggle := CheckButton.new()
	owned_toggle.text = "Só adquiridas"
	filters.add_child(owned_toggle)
	owned_toggle.toggled.connect(_filter_owned)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	body = HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	scroll.add_child(body)
	_refresh()
func _panel(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = UI.SURFACE
	style.border_color = UI.EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side,12.0)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	panel.add_child(list)
	return list
func _label(parent: Control,value: String,font_size: int=18,tint: Color=Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _button(parent: Control,value: String,min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size",17)
	parent.add_child(button)
	return button
func _icon(parent: Control,texture: Texture2D,dimensions: Vector2) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = dimensions
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(icon)
func _refresh() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var data := Profile.read(profile_path)
	balance.text = "$ %d  |  Peças %d" % [data["cash"],data["parts"]]
	var arsenal := VBoxContainer.new()
	arsenal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arsenal.size_flags_stretch_ratio = 2.0
	arsenal.add_theme_constant_override("separation",10)
	body.add_child(arsenal)
	_label(arsenal,"ARMAS · CAIXAS RARAS LIBERAM EQUIPAMENTO PERMANENTE",19,Color("#aabca4"))
	var primary: int = data["weapon_start"]
	var secondary: int = data["weapon_secondary"]
	var loadout_label := _label(arsenal,"PISTOLA FIXA · PRINCIPAL 1: %s · PRINCIPAL 2: %s" % [str(Weapons.DATA[primary]["name"]) if primary>0 else "Vazia",str(Weapons.DATA[secondary]["name"]) if secondary>0 else "Vazia"],16,UI.GOLD)
	loadout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var visible_count := 0
	for i in range(Weapons.DATA.size()):
		var tier: int = Items.weapon_tier(data,i)
		if (not category_filter.is_empty() and Weapons.category(i)!=category_filter) or (owned_filter and i>0 and tier<=0):
			continue
		visible_count += 1
		var platform_tier: int = data["weapon_tier_"+str(i)]
		var rank: int = data["weapon_rank_"+str(i)]
		var spec := Weapons.effective(i,tier,rank)
		var selected_mods := Weapons.mod_selection(data,i)
		Weapons.apply_loadout(spec,data,i)
		var item := Items.selected(data,"weapon_"+str(i))
		Items.apply_weapon(spec,item)
		Masteries.apply_weapon(spec,data,i)
		var card := _panel(arsenal)
		var row := HBoxContainer.new()
		card.add_child(row)
		_icon(row,_weapon_preview(i),Vector2(135,78))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_label(info,str(spec["name"])+"  +"+str(rank),22,Weapons.COLORS[tier])
		_label(info,Weapons.category(i)+" · "+Weapons.TIERS[tier]+"  •  Aprimoramento %d/%d" % [rank,Weapons.MAX_UPGRADE],16,Color("#c2cbb9"))
		_label(info,"Dano %.1f × %d  |  %.1f tiros/s  |  Recarga %.2fs" % [spec["damage"],spec["pellets"],1.0/float(spec["interval"]),spec["reload"]],16)
		_label(info,"DPS sustentado ideal: %.1f · 250 px: %.1f" % [Weapons.sustained_dps(spec),Weapons.sustained_dps(spec,Weapons.centered_hit_fraction(spec,250.0))],15,UI.MUTED)
		var mastery_track := Masteries.weapon_track(i)
		var mastery_rank := Masteries.rank(data,mastery_track)
		_label(info,"MAESTRIA %d/5 · %s" % [mastery_rank,Masteries.bonus_text(mastery_track,mastery_rank)],14,UI.GOLD)
		var role := Weapons.role_text(spec)
		if role!="":
			_label(info,role,14,UI.GOLD)
		_label(info,"MODIFICAÇÕES %d/%d" % [selected_mods.size(),Weapons.slot_limit(platform_tier)],14,UI.GOLD)
		if not item.is_empty():
			_label(info,Items.description(item),15,UI.GOLD)
		for mod in selected_mods:
			_label(info,str(Weapons.MOD_DATA[mod]["name"])+" · Nível %d" % Weapons.mod_rank(data,i,mod),15,UI.GOLD)
		var actions := HBoxContainer.new()
		card.add_child(actions)
		var chosen: bool = data["weapon_start"]==i
		var owned := i==0 or tier>0
		var equip := _button(actions,"NÃO ADQUIRIDA" if not owned else ("PRINCIPAL 1" if chosen else ("LIBERAR SLOT 1" if i==0 else "EQUIPAR 1")),Vector2(205,40))
		equip.disabled = chosen or not owned
		equip.pressed.connect(_equip_weapon.bind(i))
		var cost := Weapons.upgrade_cost(rank)
		var upgrade := _button(actions,"MÁXIMO" if rank>=Weapons.MAX_UPGRADE else "+1  ·  $%d / %d peças" % [cost["cash"],cost["parts"]],Vector2(205,40))
		upgrade.disabled = not owned or rank>=Weapons.MAX_UPGRADE or data["cash"]<cost["cash"] or data["parts"]<cost["parts"]
		upgrade.pressed.connect(_upgrade.bind(i))
		if i>0 and owned:
			var second := _button(card,"REMOVER DO SLOT 2" if secondary==i else "EQUIPAR NO SLOT 2",Vector2(205,40))
			second.disabled = chosen
			second.pressed.connect(_equip_secondary.bind(0 if secondary==i else i))
	if visible_count==0:
		_label(arsenal,"Nenhuma arma corresponde aos filtros.",18,UI.MUTED)
	var equipment := VBoxContainer.new()
	equipment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment.add_theme_constant_override("separation",10)
	body.add_child(equipment)
	_label(equipment,"ARMADURAS",19,Color("#aabca4"))
	for i in range(Profile.SLOTS.size()):
		var slot: String = Profile.SLOTS[i]
		var card := _panel(equipment)
		var row := HBoxContainer.new()
		card.add_child(row)
		_icon(row,Atlas.modern_or(["armor_helmet","armor_vest","armor_boots","armor_gloves","armor_pants"][i],ARMOR_ICONS[i]),Vector2(72,70))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var armor_tier := Items.armor_tier(data,slot)
		var armor_item := Items.selected(data,"armor_"+slot)
		var model_spec: Dictionary = ArmorModels.spec(armor_item)
		var heading := _label(info,str(Profile.LABELS[slot])+" · "+str(model_spec["name"]),18,Weapons.COLORS[armor_tier])
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var armor_rank: int = data["armor_rank_"+slot]
		_label(info,"%s · Reforço +%d" % [Weapons.TIERS[armor_tier],armor_rank],16,Color("#b2c3a5"))
		for kind in ArmorModels.DAMAGE_TYPES:
			var calibration: int = int(data.get(ArmorModels.calibration_key(slot,kind),0))
			var protection: float = Profile.armor_slot_resistance(slot,armor_rank,armor_tier,armor_item,kind,calibration)*Masteries.armor_factor(data) if data["owned_"+slot] else 0.0
			_label(info,"%s %.1f%%" % [ArmorModels.LABELS[kind],protection*100.0],14,UI.MUTED)
		if ArmorModels.model(armor_item)!="standard":
			_label(info,"Mobilidade %+.1f%% · Manuseio %+.1f%%" % [float(model_spec["mobility"])*100.0,float(model_spec["handling"])*100.0],14,UI.GOLD)
		if not armor_item.is_empty():
			_label(info,Items.description(armor_item),14,UI.GOLD)
		var toggle := CheckButton.new()
		toggle.text = "Equipar" if data["owned_"+slot] else "Não encontrado"
		toggle.disabled = not data["owned_"+slot]
		toggle.button_pressed = data["equip_"+slot]
		card.add_child(toggle)
		toggle.toggled.connect(_equip_armor.bind(slot))
		var armor_cost := Profile.armor_cost(armor_rank)
		var enhance := _button(card,"MÁXIMO" if armor_rank>=Profile.ARMOR_MAX_RANK else "+1 · $%d / %d peças" % [armor_cost["cash"],armor_cost["parts"]],Vector2(205,42))
		enhance.disabled = not data["owned_"+slot] or armor_rank>=Profile.ARMOR_MAX_RANK or data["cash"]<armor_cost["cash"] or data["parts"]<armor_cost["parts"]
		enhance.pressed.connect(_upgrade_armor.bind(slot))
		if data["owned_"+slot]:
			for kind in ArmorModels.SPECIALIZATIONS:
				var calibration: int = int(data.get(ArmorModels.calibration_key(slot,kind),0))
				var price: Dictionary = ArmorModels.cost(calibration)
				var tune := _button(card,"%s %d/3 · %s" % [ArmorModels.LABELS[kind],calibration,"MÁXIMO" if calibration>=ArmorModels.MAX_CALIBRATION else "$%d / %d peças" % [price["cash"],price["parts"]]],Vector2(205,40))
				tune.disabled = calibration>=ArmorModels.MAX_CALIBRATION or data["cash"]<price["cash"] or data["parts"]<price["parts"]
				tune.pressed.connect(_calibrate.bind(slot,kind))
func _calibrate(slot: String,kind: String) -> void:
	feedback.text = "Calibração especializada salva." if Profile.calibrate_armor(slot,kind,profile_path)==OK else "Recursos insuficientes ou melhoria indisponível."
	_refresh()
func _upgrade_armor(slot: String) -> void:
	feedback.text = "Armadura reforçada." if Profile.upgrade_armor(slot,profile_path)==OK else "Melhoria indisponível."
	_refresh()
func _select_category(index: int) -> void:
	category_filter = category_names[index]
	_refresh()
func _filter_owned(enabled: bool) -> void:
	owned_filter = enabled
	_refresh()
func _equip_secondary(index: int) -> void:
	feedback.text = "Segundo espaço atualizado." if Profile.set_secondary_weapon(index,profile_path)==OK else "Equipamento indisponível."
	_refresh()
func _equip_weapon(index: int) -> void:
	feedback.text = "Primeiro espaço atualizado." if Profile.set_start_weapon(index,profile_path)==OK else "Não foi possível salvar."
	_refresh()
func _upgrade(index: int) -> void:
	feedback.text = "Aprimoramento permanente concluído." if Profile.upgrade_weapon(index,profile_path)==OK else "Recursos insuficientes ou falha ao salvar."
	_refresh()
func _equip_armor(enabled: bool,slot: String) -> void:
	feedback.text = "Equipamento atualizado." if Profile.set_equipped(slot,enabled,profile_path)==OK else "Equipamento indisponível."
	_refresh()

func _weapon_preview(index: int) -> Texture2D:
	return Weapons.preview_texture(index)
