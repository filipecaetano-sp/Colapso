extends Control
const Preferences = preload("res://systems/preferences.gd")
const Career = preload("res://systems/career.gd")
const Campaign = preload("res://systems/campaign.gd")
const RUNNER := "res://scenes/runner.tscn"
var volume: HSlider
var shadows: CheckButton
var status: Label
var play_button: Button
var settings: VBoxContainer
var options_button: Button
var stage_picker: OptionButton

func _ready() -> void:
	var preferences := Preferences.read()
	Preferences.apply_audio(float(preferences["volume"]))
	var bg := ColorRect.new()
	bg.color = Color(0.075,0.09,0.075)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		margin.add_theme_constant_override("margin_"+side,42)
	for side in ["top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,36)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	scroll.add_child(column)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",12)
	_label(column,"OPERAÇÃO DE SOBREVIVÊNCIA",20,Color(0.68,0.72,0.56))
	_label(column,"COLAPSO",76,Color(0.90,0.90,0.81))
	_label(column,"O mundo acabou. Sua luta não.",24,Color(0.76,0.78,0.68))
	var line := HSeparator.new()
	column.add_child(line)
	var career := Career.read()
	var region_label := _label(column,str(Campaign.map_spec(int(career["unlocked_stage"]))["region"]),23,Color(0.68,0.72,0.56))
	_label(column,"%d / %d MISSÕES CONCLUÍDAS" % [career["completed_stage"],Career.MAX_STAGE],19,Color(0.73,0.76,0.67))
	stage_picker = OptionButton.new()
	stage_picker.custom_minimum_size.y = 68
	stage_picker.add_theme_font_size_override("font_size",20)
	for n in range(1, Career.MAX_STAGE+1):
		stage_picker.add_item(Campaign.title(n) if n <= int(career["unlocked_stage"]) else Campaign.title(n)+" — BLOQUEADA",n)
		stage_picker.set_item_disabled(n-1,n > int(career["unlocked_stage"]))
	column.add_child(stage_picker)
	stage_picker.select(int(career["unlocked_stage"])-1)
	stage_picker.item_selected.connect(func(index: int): region_label.text = str(Campaign.map_spec(stage_picker.get_item_id(index))["region"]))
	_label(column,"%d SUPRIMENTOS  •  %d EXTRAÇÕES" % [career["supplies"],career["wins"]],20,Color(0.76,0.78,0.68))
	_label(column,"$ %d  •  DINHEIRO" % career["cash"],20,Color(0.73,0.82,0.51))
	_label(column,"ARMA INICIAL: "+str(career["selected_weapon"]),20,Color(0.73,0.76,0.67))
	play_button = _button(column,"JOGAR")
	play_button.pressed.connect(_play)
	var upgrade_button := _button(column,"MELHORIAS PERMANENTES")
	upgrade_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/upgrades.tscn"))
	var arsenal_button := _button(column,"BANCADA DE ARMAS")
	arsenal_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/arsenal.tscn"))
	var inventory_button := _button(column,"DEPÓSITO DE MATERIAIS")
	inventory_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/inventory.tscn"))
	options_button = _button(column,"CONFIGURAÇÕES")
	options_button.pressed.connect(func(): settings.visible = not settings.visible)
	settings = VBoxContainer.new()
	column.add_child(settings)
	settings.add_theme_constant_override("separation",12)
	_label(settings,"VOLUME GERAL",20,Color(0.78,0.80,0.72))
	volume = HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = float(preferences["volume"])
	volume.custom_minimum_size.y = 42
	settings.add_child(volume)
	shadows = CheckButton.new()
	shadows.text = "Sombras do cenário"
	shadows.button_pressed = bool(preferences["shadows"])
	shadows.custom_minimum_size.y = 52
	shadows.add_theme_font_size_override("font_size",22)
	settings.add_child(shadows)
	status = _label(settings,"",18,Color(0.68,0.72,0.56))
	volume.value_changed.connect(func(_value: float): _save())
	shadows.toggled.connect(func(_value: bool): _save())
	settings.hide()
	_label(column,"OFFLINE  •  PROTÓTIPO "+str(ProjectSettings.get_setting("application/config/version")),17,Color(0.48,0.53,0.44))

func _label(parent: Control, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _button(parent: Control, value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size",26)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.19,0.25,0.17)
	style.border_color = Color(0.54,0.61,0.40)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal",style)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.31,0.38,0.23)
	button.add_theme_stylebox_override("pressed",pressed)
	parent.add_child(button)
	return button

func _save() -> void:
	Preferences.apply_audio(volume.value)
	status.text = "Configurações salvas" if Preferences.save(volume.value,shadows.button_pressed) == OK else "Não foi possível salvar"

func _play() -> void:
	get_tree().set_meta("colapso_stage",stage_picker.get_selected_id())
	get_tree().change_scene_to_file(RUNNER)
