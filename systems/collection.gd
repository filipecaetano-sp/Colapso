extends Control
const Profile = preload("res://systems/profile.gd")
const Items = preload("res://systems/items.gd")
const ArmorModels = preload("res://systems/armor_models.gd")
const Weapons = preload("res://systems/weapons.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const ARMOR_ART = {"helmet":preload("res://assets/art/helmet_armor.svg"),"vest":preload("res://assets/art/vest_armor.svg"),"boots":preload("res://assets/art/boot_armor.svg"),"gloves":preload("res://assets/art/gloves_armor.svg"),"pants":preload("res://assets/art/pants_armor.svg")}
var profile_path := Profile.PATH
var grid: GridContainer
var balance: Label
var notice: Label
var filter := 0
var page_index := 0
const PAGE_SIZE := 12
var prev: Button
var next: Button
var page_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.build()
	var background := ColorRect.new()
	background.color = UI.INK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",10)
	margin.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	_button(header,"‹ ARSENAL",func(): get_tree().change_scene_to_file("res://scenes/inventory.tscn"))
	_button(header,"CAIXAS",func(): get_tree().change_scene_to_file("res://scenes/recovery.tscn"))
	var title := _label(header,"COLEÇÃO / EQUIPAMENTOS",25,UI.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance = _label(header,"",18,UI.GOLD)
	var filters := HBoxContainer.new()
	page.add_child(filters)
	for i in range(3):
		_button(filters,["TODOS","ARMAS","ARMADURAS"][i],_filter.bind(i))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(spacer)
	prev = _button(filters,"‹",_page.bind(-1))
	page_label = _label(filters,"",18,UI.MUTED)
	next = _button(filters,"›",_page.bind(1))
	notice = _label(page,"Selecione uma variante por modelo. Ranks e módulos continuam na plataforma.",17,UI.MUTED)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	scroll.add_child(grid)
	_refresh()

func _label(parent: Control,value: String,font_size: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color",tint)
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _button(parent: Control,value: String,callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 44
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _filter(value: int) -> void:
	filter = value
	page_index = 0
	_refresh()

func _page(direction: int) -> void:
	page_index += direction
	_refresh()

func _refresh() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var data := Profile.read(profile_path)
	balance.text = "%d/%d ITENS · %d PEÇAS" % [data["item_inventory"].size(),Items.LIMIT,data["parts"]]
	var list: Array[Dictionary] = []
	for item in data["item_inventory"]:
		if filter==0 or (filter==1 and item["type"]=="weapon") or (filter==2 and item["type"]=="armor"):
			list.append(item)
	list.reverse()
	var pages := maxi(1,ceili(float(list.size())/PAGE_SIZE))
	page_index = clampi(page_index,0,pages-1)
	page_label.text = "%d / %d" % [page_index+1,pages]
	prev.disabled = page_index<=0
	next.disabled = page_index>=pages-1
	if list.is_empty():
		_label(grid,"Nenhum item. Abra caixas recuperadas.",18,UI.MUTED)
		return
	for item in list.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE):
		var id := int(item["id"])
		var tier := int(item["tier"])
		var chosen := int(data["item_selected"].get(Items.category(item),0))==id
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel",UI.frame(UI.SURFACE,Weapons.COLORS[tier],9))
		grid.add_child(panel)
		var col := VBoxContainer.new()
		panel.add_child(col)
		var name_text := str(Weapons.DATA[int(item["index"])]["name"]) if item["type"]=="weapon" else str(Profile.LABELS[item["slot"]])+" · "+str(ArmorModels.spec(item)["name"])
		var heading := _label(col,name_text,18,Weapons.COLORS[tier])
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var art := TextureRect.new()
		art.texture = Weapons.preview_texture(int(item["index"])) if item["type"]=="weapon" else Atlas.modern_or("armor_"+str(item["slot"]),ARMOR_ART[item["slot"]])
		if item["type"]=="armor":
			art.modulate = ArmorModels.spec(item)["color"]
		art.custom_minimum_size = Vector2(120,76)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col.add_child(art)
		_label(col,Weapons.TIERS[tier]+" · #"+str(id),15,UI.MUTED)
		_label(col,Items.description(item),16,UI.GOLD)
		var row := HBoxContainer.new()
		col.add_child(row)
		var equip := _button(row,"PADRÃO" if chosen else "SELECIONAR",_select.bind(id))
		equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if chosen:
			UI.primary(equip)
		var recycle := _button(row,"RECICLAR +%d" % Items.salvage_value(item),_confirm_salvage.bind(id))
		recycle.disabled = chosen

func _select(id: int) -> void:
	notice.text = "Configuração atualizada." if Profile.select_item(id,profile_path)==OK else "Não foi possível salvar."
	_refresh()

func _confirm_salvage(id: int) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Reciclar item"
	dialog.dialog_text = "Converter definitivamente esta variante em peças? As melhorias permanentes da plataforma permanecem."
	add_child(dialog)
	dialog.confirmed.connect(func():
		notice.text = "Item reciclado." if Profile.salvage_item(id,profile_path)==OK else "Não foi possível reciclar."
		_refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(550,180))
