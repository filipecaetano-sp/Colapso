extends Control
const Profile = preload("res://systems/profile.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Weapons = preload("res://systems/weapons.gd")
const Items = preload("res://systems/items.gd")
var profile_path := Profile.PATH
var selected := 0
var cards: GridContainer
var balance: Label
var info: Label
var feedback: Label
var picker: OptionButton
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
	page.add_theme_constant_override("separation",14)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	_button(top,"‹ MENU",func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	if Atlas.available():
		Atlas.picture(top,"icon_workshop",Vector2(36,36))
	var title := _label(top,"OFICINA TÁTICA",28,Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance = _label(top,"",21,Color("#e5c28a"))
	picker = OptionButton.new()
	picker.custom_minimum_size.y = 50
	for i in range(Weapons.DATA.size()):
		picker.add_item(str(Weapons.DATA[i]["name"]),i)
	page.add_child(picker)
	picker.item_selected.connect(_choose)
	info = _label(page,"",20,Color("#d8e0e5"))
	feedback = _label(page,"Até três módulos conforme raridade. Fogo e gelo são incompatíveis.",17,Color("#a2b4c3"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	cards = GridContainer.new()
	cards.columns = 3
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation",12)
	cards.add_theme_constant_override("v_separation",12)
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
	button.custom_minimum_size = Vector2(130,48)
	button.add_theme_font_size_override("font_size",18)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
func _choose(index: int) -> void:
	selected = picker.get_item_id(index)
	_refresh()
func _refresh() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	var data := Profile.read(profile_path)
	balance.text = "$ %d   |   %d PEÇAS" % [data["cash"],data["parts"]]
	var owned := Weapons.unlocked(selected,data)
	var choices := Weapons.mod_selection(data,selected)
	var limit := Weapons.slot_limit(int(data["weapon_tier_"+str(selected)]))
	var spec := Weapons.effective(selected,Items.weapon_tier(data,selected),int(data["weapon_rank_"+str(selected)]))
	Weapons.apply_loadout(spec,data,selected)
	Items.apply_weapon(spec,Items.selected(data,"weapon_"+str(selected)))
	info.text = "Dano %.1f × %d · Recarga %.2fs · DPS ideal %.1f / a 250 px %.1f" % [spec["damage"],spec["pellets"],spec["reload"],Weapons.sustained_dps(spec),Weapons.sustained_dps(spec,Weapons.centered_hit_fraction(spec,250.0))] if owned else "Arma bloqueada: extraia-a antes de modificar."
	info.text += " · MÓDULOS %d/%d" % [choices.size(),limit] if owned else ""
	for id in Weapons.MOD_IDS:
		if not Weapons.mod_compatible(selected,id):
			continue
		var mod: Dictionary = Weapons.MOD_DATA[id]
		var rank := Weapons.mod_rank(data,selected,id)
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#202832")
		style.border_color = Color("#85b8b1") if id in choices else Color("#4b5661")
		style.set_border_width_all(2)
		style.set_corner_radius_all(4)
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			style.set_content_margin(side,16.0)
		panel.add_theme_stylebox_override("panel",style)
		cards.add_child(panel)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 290
		col.add_theme_constant_override("separation",13)
		panel.add_child(col)
		var mod_row := HBoxContainer.new()
		col.add_child(mod_row)
		if Atlas.modern("mod_chip")!=null:
			var mod_icon: String = str({"stability":"skill_aim","loader":"skill_ammo","power":"mod_chip","fire":"skill_fire","frost":"skill_frost"}.get(id,"mod_chip"))
			Atlas.picture(mod_row,mod_icon,Vector2(52,52))
		var mod_title := _label(mod_row,str(mod["name"]),20,Color("#d6e1e9"))
		mod_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mod_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var desc := _label(col,str(mod["description"]),18,Color("#aebcc8"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(col,"NÍVEL %d/%d" % [rank,Weapons.MOD_MAX],19,Color("#cbbd92"))
		var meter := ProgressBar.new()
		meter.max_value = Weapons.MOD_MAX
		meter.value = rank
		meter.show_percentage = false
		col.add_child(meter)
		var cost := Weapons.mod_cost(rank)
		var upgrade := _button(col,"MÁXIMO" if rank>=Weapons.MOD_MAX else "+1 · $%d / %d peças" % [cost["cash"],cost["parts"]],_upgrade.bind(id))
		upgrade.disabled = not owned or rank>=Weapons.MOD_MAX or data["cash"]<cost["cash"] or data["parts"]<cost["parts"]
		var equip := _button(col,"REMOVER" if id in choices else "INSTALAR",_equip.bind(id))
		equip.disabled = not owned or rank<=0 or (id not in choices and (choices.size()>=limit or (id in ["fire","frost"] and ("fire" in choices or "frost" in choices))))
		if id in choices:
			UI.primary(equip)
func _upgrade(id: String) -> void:
	feedback.text = "Módulo aprimorado." if Profile.upgrade_mod(selected,id,profile_path)==OK else "Recursos insuficientes."
	_refresh()
func _equip(id: String) -> void:
	feedback.text = "Configuração salva." if Profile.toggle_mod(selected,id,profile_path)==OK else "Módulo indisponível."
	_refresh()
