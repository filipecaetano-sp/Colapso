extends Control
const Loot = preload("res://systems/loot_catalog.gd")
const Campaign = preload("res://systems/campaign.gd")
signal resume_requested
signal retry_requested
signal menu_requested

var heading: Label
var detail: Label
var resume_button: Button
var retry_button: Button
var menu_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025,0.035,0.025,0.91)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		margin.add_theme_constant_override("margin_"+side,52)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",24)
	heading = _label(column,"PAUSADO",46)
	detail = _label(column,"",25)
	resume_button = _button(column,"CONTINUAR")
	retry_button = _button(column,"TENTAR NOVAMENTE")
	menu_button = _button(column,"MENU PRINCIPAL")
	resume_button.pressed.connect(func(): resume_requested.emit())
	retry_button.pressed.connect(func(): retry_requested.emit())
	menu_button.pressed.connect(func(): menu_requested.emit())
	hide()

func _label(parent: Control, value: String, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color(0.89,0.90,0.82))
	parent.add_child(label)
	return label

func _button(parent: Control, value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 78
	button.add_theme_font_size_override("font_size",25)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18,0.24,0.16)
	style.border_color = Color(0.53,0.60,0.39)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal",style)
	parent.add_child(button)
	return button

func show_pause() -> void:
	heading.text = "PAUSADO"
	detail.text = "A partida foi interrompida.\nContinue de onde parou."
	resume_button.show()
	retry_button.hide()
	show()

func show_results(won: bool, kills: int, plates: int, seconds: float, hp: float, result: Dictionary) -> void:
	heading.text = "EXTRAÇÃO CONCLUÍDA" if won else "VOCÊ FOI INFECTADO"
	heading.add_theme_font_size_override("font_size",36)
	detail.text = "Tempo: %ds\nAbates: %d\nPlacas: %d\nVida restante: %d%%\n\n+%d SUPRIMENTOS\nTotal: %d" % [floori(seconds),kills,plates,ceili(hp),result["earned"],result["career"]["supplies"]]
	detail.text += "\n+$ %d  •  SALDO $ %d" % [result.get("cash_earned",0),result["career"].get("cash",0)]
	var bag: Dictionary = result.get("loot_earned",{})
	if Loot.total(bag) > 0:
		detail.text += "\n+%d MATERIAIS GUARDADOS" % Loot.total(bag)
		if not won:
			detail.text += "\nComuns: metade • Raros: integral"
	var xp: Dictionary = result.get("mastery_earned",{})
	var levels: Dictionary = result.get("mastery_levels",{})
	var total_xp := 0
	for kind in xp:
		total_xp += int(xp[kind])
	if total_xp > 0:
		detail.text += "\n+%d XP DE MAESTRIA" % total_xp
	if not levels.is_empty():
		detail.text += "\nMAESTRIA: %d ARMA(S) SUBIRAM DE NÍVEL" % levels.size()
	if result.get("project_bonus",false):
		detail.text += "\nPROJETO GARANTIDO: +1 FRAGMENTO"
	if result.get("unlocked",false):
		detail.text += "\nDESBLOQUEADA: "+Campaign.title(int(result["career"]["unlocked_stage"]))
	if result.get("region_completed",false):
		detail.text += "\n"+str(result.get("region_name","REGIÃO"))+" CONCLUÍDA!"
	if not result["saved"]:
		detail.text += "\nNão foi possível salvar."
	resume_button.hide()
	retry_button.show()
	show()
