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
var search_text := ""
var tier_filter := 0
var sort_mode := 0
var selected_ids: Dictionary = {}
var batch_button: Button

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
	for i in range(4):
		_button(filters,["TODOS","ARMAS","ARMADURAS","FAVORITOS"][i],_filter.bind(i))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(spacer)
	prev = _button(filters,"‹",_page.bind(-1))
	page_label = _label(filters,"",18,UI.MUTED)
	next = _button(filters,"›",_page.bind(1))
	var tools := HBoxContainer.new()
	page.add_child(tools)
	var search := LineEdit.new()
	search.placeholder_text = "Buscar nome, família ou atributo"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(search)
	search.text_changed.connect(_search)
	var quality := OptionButton.new()
	quality.add_item("Todas as raridades")
	for i in range(1,Weapons.TIERS.size()):
		quality.add_item(Weapons.TIERS[i])
	tools.add_child(quality)
	quality.item_selected.connect(_tier)
	var order := OptionButton.new()
	for option in ["Recentes","Melhor raridade","Maior atributo"]:
		order.add_item(option)
	tools.add_child(order)
	order.item_selected.connect(_sort)
	batch_button = _button(tools,"RECICLAR 0",_confirm_batch)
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

func _search(value: String) -> void:
	search_text = value.strip_edges().to_lower()
	page_index = 0
	_refresh()

func _tier(value: int) -> void:
	tier_filter = value
	page_index = 0
	_refresh()

func _sort(value: int) -> void:
	sort_mode = value
	page_index = 0
	_refresh()

func _item_name(item: Dictionary) -> String:
	return str(Weapons.DATA[int(item["index"])]["name"]) if item["type"]=="weapon" else str(Profile.LABELS[item["slot"]])+" · "+str(ArmorModels.spec(item)["name"])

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
	var valid_selection := {}
	var parts := 0
	for item in data["item_inventory"]:
		var id: int = int(item["id"])
		if selected_ids.has(id) and not Items.protected_item(data,item):
			valid_selection[id] = true
			parts += Items.salvage_value(item)
		var type_match: bool = filter==0 or (filter==1 and item["type"]=="weapon") or (filter==2 and item["type"]=="armor") or (filter==3 and bool(item.get("favorite",false)))
		if not type_match or (tier_filter>0 and int(item["tier"])!=tier_filter):
			continue
		var searchable: String = _item_name(item)+" "+Items.description(item)
		if not search_text.is_empty() and not searchable.to_lower().contains(search_text):
			continue
		list.append(item)
	selected_ids = valid_selection
	batch_button.disabled = selected_ids.is_empty()
	batch_button.text = "RECICLAR %d · +%d" % [selected_ids.size(),parts]
	list.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if sort_mode==1 and int(a["tier"])!=int(b["tier"]):
			return int(a["tier"])>int(b["tier"])
		if sort_mode in [1,2] and int(a["grade"])!=int(b["grade"]):
			return int(a["grade"])>int(b["grade"])
		return int(a["id"])>int(b["id"]))
	var pages := maxi(1,ceili(float(list.size())/PAGE_SIZE))
	page_index = clampi(page_index,0,pages-1)
	page_label.text = "%d / %d" % [page_index+1,pages]
	prev.disabled = page_index<=0
	next.disabled = page_index>=pages-1
	if list.is_empty():
		_label(grid,"Nenhum item corresponde aos filtros.",18,UI.MUTED)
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
		var name_text := _item_name(item)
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
		var origin: String = str(item.get("origin","standard"))
		if origin!="standard":
			_label(col,"ORIGEM · "+str(preload("res://systems/loot.gd").SPECIAL[origin]["name"]),13,UI.MUTED)
		var favorite := CheckButton.new()
		favorite.text = "Favorito · protegido"
		favorite.button_pressed = bool(item.get("favorite",false))
		col.add_child(favorite)
		favorite.toggled.connect(_favorite.bind(id))
		var batch := CheckBox.new()
		batch.text = "Marcar para reciclagem"
		batch.disabled = Items.protected_item(data,item)
		batch.button_pressed = selected_ids.has(id)
		col.add_child(batch)
		batch.toggled.connect(_mark.bind(id))
		var row := HBoxContainer.new()
		col.add_child(row)
		var equip := _button(row,"PADRÃO" if chosen else "SELECIONAR",_select.bind(id))
		equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if chosen:
			UI.primary(equip)
		var recycle := _button(row,"RECICLAR +%d" % Items.salvage_value(item),_confirm_salvage.bind(id))
		recycle.disabled = Items.protected_item(data,item)

func _favorite(enabled: bool,id: int) -> void:
	notice.text = "Proteção atualizada." if Profile.set_favorite(id,enabled,profile_path)==OK else "Falha ao salvar."
	_refresh()

func _mark(enabled: bool,id: int) -> void:
	if enabled:
		selected_ids[id] = true
	else:
		selected_ids.erase(id)
	_refresh()

func _confirm_batch() -> void:
	var ids: Array = selected_ids.keys()
	if ids.is_empty():
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Reciclagem em lote"
	dialog.dialog_text = "Converter definitivamente os %d itens marcados? Favoritos e itens selecionados para uso são protegidos." % ids.size()
	add_child(dialog)
	dialog.confirmed.connect(func():
		var error := Profile.salvage_items(ids,profile_path)
		notice.text = "Itens reciclados." if error==OK else "Operação cancelada: nenhum item foi reciclado."
		if error==OK:
			selected_ids.clear()
		_refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(600,190))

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
