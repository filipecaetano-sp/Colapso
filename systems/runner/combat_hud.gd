extends Control
const Campaign = preload("res://systems/campaign.gd")
# Compact portrait overlay. Input passes through everything except the dodge button.
signal dodge_requested
signal pause_requested
signal focus_requested
signal reload_requested

const INK := Color(0.91,0.91,0.85)
const MUTED := Color(0.68,0.72,0.66)
const GREEN := Color(0.38,0.68,0.42)
const RED := Color(0.83,0.30,0.22)
var health_bar: ProgressBar
var progress_bar: ProgressBar
var ammo_bar: ProgressBar
var health_label: Label
var timer_label: Label
var weapon_label: Label
var ammo_label: Label
var stats_label: Label
var cash_label: Label
var loot_label: Label
var loot_notice: Label
var loot_time := 0.0
var notice: Label
var dodge: Button
var pause_button: Button
var focus_button: Button
var reload_button: Button
var boss_panel: VBoxContainer
var boss_bar: ProgressBar
var stage := 1
var last_notice := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := Panel.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = 18
	panel.offset_bottom = 164
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_style(Color(0.075,0.09,0.075,0.88),Color(0.37,0.43,0.33,0.75),14))
	var top := HBoxContainer.new()
	panel.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.offset_left = 17
	top.offset_right = -17
	top.offset_top = 11
	top.offset_bottom = -12
	top.add_theme_constant_override("separation",18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for column in [left,right]:
		top.add_child(column)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation",4)
	_label(left,("PRAÇA" if Campaign.map_index(stage) == 2 else "RESIDENCIAL")+" / %02d" % Campaign.phase(stage),20,MUTED)
	health_label = _label(left,"VIDA 100%",24,INK)
	health_bar = _bar(left,GREEN,10)
	stats_label = _label(left,"0 ABATES   •   0 PLACAS",18,MUTED)
	var resources := HBoxContainer.new()
	left.add_child(resources)
	resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resources.add_theme_constant_override("separation",14)
	cash_label = _label(resources,"$ 0",19,Color(0.73,0.82,0.51))
	loot_label = _label(resources,"MAT 0",18,MUTED)
	timer_label = _label(right,"01:15",29,INK)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_bar = _bar(right,Color(0.64,0.59,0.39),7)
	weapon_label = _label(right,"PISTOLA",18,MUTED)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label = _label(right,"12 / 12",24,INK)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_bar = _bar(right,Color(0.66,0.59,0.36),6)
	notice = Label.new()
	add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	notice.offset_left = 30
	notice.offset_right = -30
	notice.offset_top = 174
	notice.offset_bottom = 238
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_theme_font_size_override("font_size",25)
	notice.add_theme_constant_override("outline_size",7)
	notice.add_theme_color_override("font_outline_color",Color(0.06,0.07,0.06,0.95))
	loot_notice = Label.new()
	add_child(loot_notice)
	loot_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	loot_notice.offset_left = 180
	loot_notice.offset_right = -180
	loot_notice.offset_top = -112
	loot_notice.offset_bottom = -58
	loot_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loot_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loot_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot_notice.add_theme_font_size_override("font_size",19)
	loot_notice.add_theme_constant_override("outline_size",5)
	loot_notice.add_theme_color_override("font_color",Color(0.82,0.88,0.66))
	loot_notice.hide()
	dodge = Button.new()
	add_child(dodge)
	dodge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dodge.offset_left = -166
	dodge.offset_top = -132
	dodge.offset_right = -26
	dodge.offset_bottom = -28
	dodge.focus_mode = Control.FOCUS_NONE
	dodge.add_theme_font_size_override("font_size",22)
	dodge.add_theme_stylebox_override("normal",_style(Color(0.11,0.15,0.11,0.90),Color(0.61,0.67,0.46),22))
	dodge.add_theme_stylebox_override("pressed",_style(Color(0.30,0.38,0.20,0.95),GREEN,22))
	dodge.add_theme_stylebox_override("disabled",_style(Color(0.13,0.14,0.12,0.83),Color(0.30,0.32,0.28),22))
	dodge.pressed.connect(func(): dodge_requested.emit())
	dodge.text = "ESQUIVA"
	pause_button = Button.new()
	add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pause_button.offset_left = 26
	pause_button.offset_right = 126
	pause_button.offset_top = -132
	pause_button.offset_bottom = -28
	pause_button.text = "II"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_font_size_override("font_size",30)
	pause_button.add_theme_stylebox_override("normal",_style(Color(0.11,0.15,0.11,0.90),Color(0.61,0.67,0.46),22))
	pause_button.pressed.connect(func(): pause_requested.emit())
	focus_button = Button.new()
	add_child(focus_button)
	focus_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	focus_button.offset_left = -166
	focus_button.offset_right = -26
	focus_button.offset_top = -246
	focus_button.offset_bottom = -144
	focus_button.focus_mode = Control.FOCUS_NONE
	focus_button.add_theme_font_size_override("font_size",22)
	focus_button.add_theme_stylebox_override("normal",_style(Color(0.22,0.25,0.13,0.94),Color(0.82,0.72,0.34),22))
	focus_button.add_theme_stylebox_override("disabled",_style(Color(0.13,0.14,0.12,0.83),Color(0.30,0.32,0.28),22))
	focus_button.text = "FOCO"
	focus_button.pressed.connect(func(): focus_requested.emit())
	reload_button = Button.new()
	add_child(reload_button)
	reload_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	reload_button.offset_left = 26
	reload_button.offset_right = 176
	reload_button.offset_top = -214
	reload_button.offset_bottom = -144
	reload_button.focus_mode = Control.FOCUS_NONE
	reload_button.add_theme_font_size_override("font_size",20)
	reload_button.add_theme_stylebox_override("normal",_style(Color(0.11,0.15,0.11,0.90),Color(0.61,0.67,0.46),16))
	reload_button.add_theme_stylebox_override("disabled",_style(Color(0.13,0.14,0.12,0.72),Color(0.30,0.32,0.28),16))
	reload_button.text = "RECARREGAR"
	reload_button.pressed.connect(func(): reload_requested.emit())
	boss_panel = VBoxContainer.new()
	add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_panel.offset_left = 90
	boss_panel.offset_right = -90
	boss_panel.offset_top = 244
	boss_panel.offset_bottom = 296
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boss_label := _label(boss_panel,"COLOSSO",22,INK)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_constant_override("outline_size",6)
	boss_bar = _bar(boss_panel,RED,12)
	boss_bar.max_value = 240.0
	boss_panel.hide()

func _style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style

func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _bar(parent: Control, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	parent.add_child(bar)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background",_style(Color(0.19,0.22,0.18),Color.TRANSPARENT,4))
	bar.add_theme_stylebox_override("fill",_style(color,Color.TRANSPARENT,4))
	return bar

func update_state(hp: float, elapsed: float, duration: float, weapon: String, ammo: int, capacity: int, reload_left: float, reload_total: float, kills: int, collected: int, cooldown: float, finished: bool) -> void:
	health_bar.value = hp
	health_label.text = "VIDA %d%%" % ceili(hp)
	health_label.add_theme_color_override("font_color",RED if hp <= 25.0 else INK)
	var left: int = maxi(0,ceili(duration-elapsed))
	timer_label.text = "%02d:%02d" % [floori(float(left)/60.0),left%60]
	progress_bar.value = 100.0*clampf(elapsed/maxf(duration,0.1),0,1)
	weapon_label.text = weapon
	ammo_label.text = "RECARREGANDO" if reload_left > 0.0 else "%d / %d" % [ammo,capacity]
	ammo_bar.value = 100.0*(1.0-clampf(reload_left/maxf(reload_total,0.1),0,1)) if reload_left > 0.0 else 100.0*float(ammo)/maxf(float(capacity),1.0)
	stats_label.text = "%d ABATES  •  %d PLACAS" % [kills,collected]
	dodge.disabled = cooldown > 0.0 or finished
	pause_button.disabled = finished
	dodge.text = "%.1fs" % cooldown if cooldown > 0.0 else "ESQUIVA"

func update_boss(active: bool, health: float) -> void:
	boss_panel.visible = active
	boss_bar.value = clampf(health,0.0,boss_bar.max_value)

func update_actions(focus_left: float, focus_cooldown: float, reload_available: bool, finished: bool) -> void:
	focus_button.disabled = finished or focus_cooldown > 0.0
	focus_button.text = "FOCO\n%.1fs" % focus_left if focus_left > 0 else ("%.1fs" % focus_cooldown if focus_cooldown > 0 else "FOCO")
	reload_button.disabled = finished or not reload_available

func update_cash(value: int) -> void:
	cash_label.text = "$ %d" % value

func update_loot(value: int) -> void:
	loot_label.text = "MAT %d" % value

func show_loot(message: String) -> void:
	loot_notice.text = message
	loot_time = 1.4
	loot_notice.show()

func advance_loot(delta: float) -> void:
	loot_time = maxf(0.0,loot_time-delta)
	loot_notice.visible = loot_time > 0.0

func update_mastery(rank: int,owned: bool) -> void:
	if owned and rank > 1:
		weapon_label.text += "  •  NV %d" % rank
