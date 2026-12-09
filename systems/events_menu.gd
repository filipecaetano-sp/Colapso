extends Control
const Events = preload("res://systems/events.gd")
const Daily = preload("res://systems/daily_challenge.gd")
const Profile = preload("res://systems/profile.gd")
const UI = preload("res://systems/ui_theme.gd")
const Branding = preload("res://systems/branding.gd")
const Loader = preload("res://systems/scene_loader.gd")
var profile_path := Profile.PATH
var list: VBoxContainer
var status: Label
var visible_week := -1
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
	page.add_theme_constant_override("separation",10)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	var back := Button.new()
	back.text = "‹ DESAFIOS"
	back.custom_minimum_size = Vector2(155,48)
	top.add_child(back)
	back.pressed.connect(func(): Loader.go(get_tree(),"res://scenes/challenges.tscn"))
	var title := _label(top,"CENTRAL DE EVENTOS",28,Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status = _label(page,"",17,Color("#dfba79"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	refresh()
func refresh(message: String="") -> void:
	for node in list.get_children():
		list.remove_child(node)
		node.queue_free()
	var data := Profile.read(profile_path)
	visible_week = Events.week(Daily.today())
	var valid_week := Events.sync(data,visible_week)
	status.text = message if not message.is_empty() else "Semanas completas: %d · Recompensas resgatadas manualmente" % int(data["event_weeks_completed"])
	_label(list,"OPERAÇÃO SEMANAL",23,Color("#dfba79"))
	_label(list,"Renova em "+Daily.day_label(Events.start_day(visible_week+1))+" às 00:00 UTC. Resgate antes da virada.",16,Color("#a9b7c5"))
	if not valid_week:
		_label(list,"Relógio anterior à última semana registrada. Eventos semanais indisponíveis.",17,Color("#dfba79"))
	else:
		for id in Events.active(visible_week):
			_card(id,Events.TASKS[id],int(data[Events.progress_key(id)]),bool(data[Events.claim_key(id)]),false)
	_label(list,"CONQUISTAS PERMANENTES",23,Color("#dfba79"))
	_label(list,"Progresso histórico preservado. Sem prazo de expiração.",16,Color("#a9b7c5"))
	for id in Events.MILESTONES:
		_card(id,Events.MILESTONES[id],Events.milestone_value(data,id),bool(data[Events.milestone_key(id)]),true)
func _label(parent: Control,value: String,points: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label
func _card(id: String,spec: Dictionary,progress: int,claimed: bool,permanent: bool) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.frame(Color("#202932"),Color("#46545e"),12.0))
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var goal := int(spec["goal"])
	_label(info,str(spec["title"]).to_upper(),21,Color.WHITE)
	var detail := _label(info,str(spec.get("detail",""))+" · %d/%d · $%d / %d XP / %d peças" % [mini(progress,goal),goal,spec["cash"],spec["xp"],spec["parts"]],16,Color("#b5c0ca"))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := ProgressBar.new()
	bar.max_value = goal
	bar.value = mini(progress,goal)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	info.add_child(bar)
	var button := Button.new()
	button.name = ("Milestone_" if permanent else "Weekly_")+id
	button.text = "RESGATADO" if claimed else ("RESGATAR" if progress>=goal else "EM PROGRESSO")
	button.disabled = claimed or progress<goal
	button.custom_minimum_size = Vector2(175,48)
	row.add_child(button)
	if not button.disabled:
		UI.primary(button)
	button.pressed.connect(_claim.bind(id,permanent))
func _claim(id: String,permanent: bool) -> void:
	if not permanent and visible_week!=Events.week(Daily.today()):
		refresh("A semana mudou. Confira as novas operações.")
		return
	var result: Error = Profile.claim_milestone(id,profile_path) if permanent else Profile.claim_event(id,profile_path)
	refresh("Recompensa recebida." if result==OK else "Recompensa indisponível ou falha ao salvar.")
