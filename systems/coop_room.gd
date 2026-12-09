extends Control
const State = preload("res://systems/coop_state.gd")
const Controls = preload("res://systems/controls.gd")
const Soldier = preload("res://assets/art/soldier.svg")
signal leave_requested
var controls: Control
var targets: Dictionary = {}
var displayed: Dictionary = {}
var local_id := 1
var status: Label
var leave: Button
var snapshot_age := 0.0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls = Controls.new()
	add_child(controls)
	var header := HBoxContainer.new()
	add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 24
	header.offset_right = -24
	header.offset_top = 16
	status = Label.new()
	status.text = "TREINAMENTO LAN · Sincronização de movimento"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_font_size_override("font_size",22)
	header.add_child(status)
	leave = Button.new()
	leave.text = "ENCERRAR SALA" if local_id==1 else "SAIR"
	leave.custom_minimum_size = Vector2(170,48)
	header.add_child(leave)
	leave.pressed.connect(func(): leave_requested.emit())
func movement() -> Vector2:
	if not is_instance_valid(controls):
		return Vector2.ZERO
	if controls.left_id>=0:
		return controls.movement
	return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
func apply_snapshot(data: Dictionary) -> void:
	if not State.valid_snapshot(data):
		return
	snapshot_age = 0.0
	targets = data.duplicate(true)
	for id in displayed.keys():
		if not targets.has(id):
			displayed.erase(id)
	for id in targets:
		if not displayed.has(id):
			displayed[id] = targets[id][0]
func _process(delta: float) -> void:
	snapshot_age += delta
	for id in targets:
		var current: Vector2 = displayed[id]
		var next: Vector2 = targets[id][0]
		displayed[id] = current.lerp(next,1.0-exp(-delta*20.0))
	status.text = "TREINAMENTO LAN · %d/4 operadores%s" % [targets.size()," · aguardando rede" if snapshot_age>0.8 else ""]
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#141d23"))
	var scale_value := maxf(0.05,minf((size.x-60.0)/State.WORLD.size.x,(size.y-180.0)/State.WORLD.size.y))
	var extent := State.WORLD.size*scale_value
	var origin := (size-extent)*0.5
	draw_rect(Rect2(origin,extent),Color("#29383d"))
	draw_rect(Rect2(origin,extent),Color("#657d86"),false,2.0)
	for x in range(0,901,100):
		draw_line(origin+Vector2(x*scale_value,0),origin+Vector2(x*scale_value,extent.y),Color("#35464c"),1.0)
	for y in range(0,451,75):
		draw_line(origin+Vector2(0,y*scale_value),origin+Vector2(extent.x,y*scale_value),Color("#35464c"),1.0)
	for id in displayed:
		var at: Vector2 = origin+Vector2(displayed[id])*scale_value
		var facing: Vector2 = targets[id][1]
		var tint := Color("#a7e3bb") if id==local_id else Color("#8fc5ef")
		draw_circle(at,22.0*scale_value,Color(tint,0.35))
		draw_set_transform(at,facing.angle()+PI*0.5,Vector2.ONE*scale_value)
		draw_texture_rect(Soldier,Rect2(-23,-23,46,46),false,tint)
		draw_set_transform(Vector2.ZERO)
		draw_string(ThemeDB.fallback_font,at+Vector2(-20,-30*scale_value),"VOCÊ" if id==local_id else ("HOST" if id==1 else "ALIADO"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
