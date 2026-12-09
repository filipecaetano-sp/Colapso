extends Control
const Loot = preload("res://systems/loot.gd")
const Items = preload("res://systems/items.gd")
const Profile = preload("res://systems/profile.gd")
const Weapons = preload("res://systems/weapons.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const BOX = preload("res://assets/art/recovery_box.svg")
const SEALED_BOX = preload("res://assets/art/recovery_sealed.svg")
var profile_path := Profile.PATH
var grid: GridContainer
var result: Label
var balance: Label
var reveal: TextureRect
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
	page.add_theme_constant_override("separation",10)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	var back := Button.new()
	back.text = "‹ MENU"
	back.custom_minimum_size = Vector2(125,46)
	top.add_child(back)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	var collection := Button.new()
	collection.text = "COLEÇÃO"
	collection.custom_minimum_size = Vector2(135,46)
	top.add_child(collection)
	collection.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/collection.tscn"))
	var title := _label(top,"DEPÓSITO DE RECUPERAÇÃO",28,UI.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance = _label(top,"",20,UI.GOLD)
	_label(page,"Caixas extraídas · Itens individuais. Equipe ou recicle na coleção.",17,UI.MUTED)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	scroll.add_child(grid)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.frame(Color("#202a32"),Color("#61747c"),8))
	page.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	reveal = TextureRect.new()
	reveal.custom_minimum_size = Vector2(130,64)
	reveal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reveal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reveal.texture = Atlas.modern_or("crate_basic",BOX)
	row.add_child(reveal)
	result = _label(row,"Selecione uma caixa disponível.",22,UI.TEXT)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh()
func _label(parent: Control,value: String,font_size: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _refresh() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var data := Profile.read(profile_path)
	balance.text = "%d CAIXAS · %d CHAVES · %d/%d ITENS" % [Loot.count(data),Loot.keys(data),data["item_inventory"].size(),Items.LIMIT]
	for grade in range(Loot.GRADES.size()):
		var quantity: int = data["box_grade_"+str(grade)]
		var panel := PanelContainer.new()
		panel.name = "Grade_"+str(grade)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel",UI.frame(Color("#222b32"),Loot.COLORS[grade] if quantity>0 else UI.EDGE,8))
		grid.add_child(panel)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation",5)
		panel.add_child(column)
		_label(column,Loot.GRADES[grade].to_upper()+" · "+str(quantity),20,Loot.COLORS[grade])
		var box := TextureRect.new()
		var grade_art := Atlas.crate_art(grade,BOX)
		box.texture = grade_art
		box.modulate = (Color.WHITE if grade_art!=BOX else Loot.COLORS[grade]) if quantity>0 else Color(0.48,0.48,0.48)
		box.custom_minimum_size = Vector2(160,72)
		box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		column.add_child(box)
		_label(column,"Qualidade mínima: "+Weapons.TIERS[1+floori(float(grade)/2.0)],15,UI.MUTED)
		var button := Button.new()
		button.name = "OpenSingle"
		button.text = "ABRIR" if quantity>0 else "SEM CAIXAS"
		button.disabled = quantity<=0 or data["item_inventory"].size()>=Items.LIMIT
		if quantity>0 and data["item_inventory"].size()>=Items.LIMIT:
			button.text = "COLEÇÃO CHEIA"
		button.custom_minimum_size.y = 44
		column.add_child(button)
		button.pressed.connect(_open.bind(grade))
		var batch := Button.new()
		batch.name = "OpenBatch"
		var possible := mini(5,mini(quantity,Items.LIMIT-data["item_inventory"].size()))
		batch.text = "ABRIR %d" % possible if possible>=2 else "ABRIR EM LOTE"
		batch.disabled = possible<2
		batch.custom_minimum_size.y = 40
		column.add_child(batch)
		batch.pressed.connect(_open_batch.bind(grade,possible))
	for id in Loot.SPECIAL_IDS:
		var spec: Dictionary = Loot.SPECIAL[id]
		var panel := PanelContainer.new()
		panel.name = "Special_"+str(id)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel",UI.frame(Color("#222b32"),UI.GOLD,8))
		grid.add_child(panel)
		var col := VBoxContainer.new()
		panel.add_child(col)
		_label(col,str(spec["name"]).to_upper(),18,UI.GOLD)
		var art := TextureRect.new()
		art.texture = SEALED_BOX
		art.custom_minimum_size = Vector2(160,72)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.modulate = Color("#9fc3e5") if id=="arsenal" else (Color("#a8c99a") if id=="armor" else Color("#e5b96f"))
		col.add_child(art)
		var detail := _label(col,str(spec["description"]),15,UI.MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var unlock := Button.new()
		unlock.name = "OpenSealed"
		unlock.text = "ABRIR · %d CHAVES" % int(spec["cost"])
		unlock.disabled = not Loot.can_open_special(data,id)
		unlock.custom_minimum_size.y = 44
		col.add_child(unlock)
		unlock.pressed.connect(_special.bind(id))

func _open_batch(grade: int,count: int) -> void:
	var rewards := Profile.open_boxes(grade,count,profile_path)
	if rewards.is_empty():
		result.text = "Nenhuma caixa aberta. Verifique o espaço."
		return
	_show_reward(rewards.back(),rewards.size())

func _special(id: String) -> void:
	_show_reward(Profile.open_special(id,profile_path))

func _open(grade: int) -> void:
	_show_reward(Profile.open_box(grade,profile_path))

func _show_reward(reward: Dictionary,count: int=1) -> void:
	if reward.is_empty():
		result.text = "Não foi possível abrir a caixa."
		return
	var tier := int(reward["tier"])
	reveal.texture = Weapons.preview_texture(int(reward["index"])) if reward["type"]=="weapon" else Atlas.modern_or("armor_"+str(reward["item"].get("slot","vest")),BOX)
	reveal.modulate = Color.WHITE
	result.add_theme_color_override("font_color",Weapons.COLORS[tier])
	result.text = ("%d ITENS RECEBIDOS · ÚLTIMO: " % count if count>1 else "")+str(reward["name"])+" · "+Weapons.TIERS[tier]+" · "+Items.description(reward["item"])+" · NA COLEÇÃO"
	_refresh()
