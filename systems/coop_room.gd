extends Control
const State = preload("res://systems/coop_state.gd")
const Controls = preload("res://systems/controls.gd")
const Soldier = preload("res://assets/art/soldier.svg")
const MonsterArt = preload("res://systems/actor_art.gd")
const Combat = preload("res://systems/coop_combat.gd")
var combat_data: Dictionary = {}
var enemy_art: Dictionary = {}
var shot_seen: Dictionary = {}
var traces: Dictionary = {}
var reload_queued := false
var interact_button: Button
var objective_label: Label
var arena_origin := Vector2.ZERO
var arena_scale := 1.0
signal leave_requested
var controls: Control
var targets: Dictionary = {}
var displayed: Dictionary = {}
var local_id := 1
var status: Label
var leave: Button
var snapshot_age := 0.0
var network_ping := -1.0
var network_gaps := 0.0
var network_payload := 0
var network_label: Label
var hud_clock := 0.0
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
	status.text = "COMBATE LAN · Aguardando estado"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_font_size_override("font_size",22)
	header.add_child(status)
	var reload_button := Button.new()
	reload_button.text = "RECARREGAR"
	reload_button.custom_minimum_size = Vector2(155,48)
	header.add_child(reload_button)
	reload_button.pressed.connect(func(): reload_queued = true)
	interact_button = Button.new()
	interact_button.text = "REANIMAR"
	interact_button.custom_minimum_size = Vector2(145,48)
	header.add_child(interact_button)
	leave = Button.new()
	leave.text = "ENCERRAR SALA" if local_id==1 else "SAIR"
	leave.custom_minimum_size = Vector2(170,48)
	header.add_child(leave)
	leave.pressed.connect(func(): leave_requested.emit())
	objective_label = Label.new()
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size",18)
	add_child(objective_label)
	objective_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	objective_label.offset_top = 67
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	network_label = Label.new()
	network_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	network_label.add_theme_font_size_override("font_size",14)
	add_child(network_label)
	network_label.position = Vector2(24,91)
func interacting() -> bool:
	return is_instance_valid(interact_button) and (interact_button.button_pressed or Input.is_physical_key_pressed(KEY_E))
func movement() -> Vector2:
	if not is_instance_valid(controls):
		return Vector2.ZERO
	if controls.left_id>=0:
		return controls.movement
	return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
func aim_direction() -> Vector2:
	if controls.right_id>=0:
		return controls.aim
	if OS.has_feature("mobile") or not displayed.has(local_id):
		return Vector2.ZERO
	var point: Vector2 = arena_origin+Vector2(displayed[local_id])*arena_scale
	return point.direction_to(get_local_mouse_position())
func firing() -> bool:
	return controls.aiming if controls.right_id>=0 else (not OS.has_feature("mobile") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control()==null)
func take_reload() -> bool:
	var value := reload_queued or Input.is_physical_key_pressed(KEY_R)
	reload_queued = false
	return value
func apply_combat(data: Dictionary) -> void:
	if not Combat.valid_snapshot(data):
		return
	combat_data = data.duplicate(true)
	for id in enemy_art.keys():
		if not data["enemies"].has(id):
			enemy_art[id].queue_free()
			enemy_art.erase(id)
	for id in data["enemies"]:
		if not enemy_art.has(id):
			var art := MonsterArt.new()
			art.kind = "brute"
			art.predator_visual = int(data["enemies"][id][2])==1
			art.z_index = 1
			add_child(art)
			enemy_art[id] = art
			art.position = arena_origin+Vector2(data["enemies"][id][0])*arena_scale
	for id in data["stats"]:
		var count := int(data["stats"][id][5])
		if shot_seen.has(id) and count>int(shot_seen[id]):
			traces[id] = 0.09
		shot_seen[id] = count
func apply_snapshot(data: Dictionary) -> void:
	if not State.valid_snapshot(data):
		return
	snapshot_age = 0.0
	targets = data.duplicate(true)
	for id in displayed.keys():
		if not targets.has(id):
			displayed.erase(id)
			shot_seen.erase(id)
			traces.erase(id)
	for id in targets:
		if not displayed.has(id):
			displayed[id] = targets[id][0]
func _process(delta: float) -> void:
	snapshot_age += delta
	for id in targets:
		var current: Vector2 = displayed[id]
		var next: Vector2 = targets[id][0]
		displayed[id] = next if current.distance_squared_to(next)>150.0*150.0 else current.lerp(next,1.0-exp(-delta*20.0))
	_update_combat_view(delta)
	hud_clock += delta
	if hud_clock>=0.2:
		hud_clock = fmod(hud_clock,0.2)
		network_label.text = ("HOST · %d bytes/estado" % network_payload) if local_id==1 else ("PING %s · LACUNAS %.1f%%" % [str(roundi(network_ping))+" ms" if network_ping>=0.0 else "—",network_gaps])
		if snapshot_age>0.8:
			network_label.text += " · conexão instável"
	queue_redraw()
func _update_combat_view(delta: float) -> void:
	arena_scale = maxf(0.05,minf((size.x-60.0)/State.WORLD.size.x,(size.y-180.0)/State.WORLD.size.y))
	arena_origin = (size-State.WORLD.size*arena_scale)*0.5
	for id in traces.keys():
		traces[id] = float(traces[id])-delta
		if float(traces[id])<=0.0:
			traces.erase(id)
	if combat_data.is_empty():
		return
	for id in enemy_art:
		var art = enemy_art[id]
		var next: Vector2 = arena_origin+Vector2(combat_data["enemies"][id][0])*arena_scale
		var direction: Vector2 = art.position.direction_to(next)
		if art.position.distance_to(next)>0.5:
			art.facing = direction.angle()
			art.motion = direction
		else:
			art.motion = Vector2.ZERO
		art.position = art.position.lerp(next,1.0-exp(-delta*20.0))
		art.scale = Vector2.ONE*arena_scale*0.50
		art.time += delta
		art.queue_redraw()
	var stats: Array = combat_data["stats"].get(local_id,[0,0,0,0.0,Vector2.ZERO,0])
	status.text = "ONDA %d/3 · VIDA %d · MUNIÇÃO %d/%d · ABATES %d" % [combat_data["wave"],stats[0],stats[1],stats[2],combat_data["kills"]]
	if float(stats[3])>0.0:
		status.text += " · RECARREGANDO"
	if int(combat_data["result"])!=0:
		status.text = "MISSÃO CONCLUÍDA" if int(combat_data["result"])==1 else "ESQUADRÃO ABATIDO"
	elif int(stats[0])<=0:
		status.text += " · ABATIDO"
	if snapshot_age>0.8:
		status.text += " · REDE"
	objective_label.text = "ABATES DA ONDA · %d restantes para gerar" % maxi(0,int(combat_data["quota"])-int(combat_data["spawned"]))
	if combat_data["mode"]=="relay":
		objective_label.text = ("EXTRAÇÃO · TODOS OS SOBREVIVENTES NA ÁREA · %.1f/5s" % float(combat_data["extracted"])) if bool(combat_data["extracting"]) else ("DEFENDA O SINALIZADOR · %.1f/8s · elimine a horda" % float(combat_data["held"]))
	if int(combat_data["result"])!=0:
		objective_label.text = "Retorne ao lobby para iniciar outra partida."
	interact_button.disabled = int(stats[0])<=0 or int(combat_data["result"])!=0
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
	if not combat_data.is_empty() and combat_data["mode"]=="relay" and int(combat_data["result"])==0:
		var point: Vector2 = Combat.EXIT if bool(combat_data["extracting"]) else Combat.RELAYS[int(combat_data["wave"])-1]
		var center := origin+point*scale_value
		var radius := Combat.HOLD_RADIUS*scale_value
		var tint := Color("#82ce99") if bool(combat_data["extracting"]) else Color("#e5bd72")
		draw_circle(center,radius,Color(tint,0.12))
		draw_arc(center,radius,0,TAU,48,tint,2.0,true)
		var progress := float(combat_data["extracted"])/Combat.EXTRACT_SECONDS if bool(combat_data["extracting"]) else float(combat_data["held"])/Combat.HOLD_SECONDS
		draw_arc(center,radius+5,-PI*0.5,-PI*0.5+TAU*progress,48,tint,4.0,true)
		draw_string(ThemeDB.fallback_font,center+Vector2(-35,-radius-8),"EXTRAÇÃO" if bool(combat_data["extracting"]) else "SINAL "+str(combat_data["wave"]),HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
	for id in displayed:
		var at: Vector2 = origin+Vector2(displayed[id])*scale_value
		var stats: Array = combat_data.get("stats",{}).get(id,[100,12,96,0.0,targets[id][1],0,0,0.0])
		var facing: Vector2 = stats[4]
		var tint := Color("#a7e3bb") if id==local_id else Color("#8fc5ef")
		if int(stats[0])<=0:
			tint = Color("#d98a77") if int(stats[6])<Combat.REVIVE_LIMIT else Color("#777777")
			if int(stats[6])<Combat.REVIVE_LIMIT:
				draw_arc(at,Combat.REVIVE_RADIUS*scale_value,0,TAU,32,Color(tint,0.5),1.5,true)
				draw_arc(at,27*scale_value,-PI*0.5,-PI*0.5+TAU*float(stats[7])/Combat.REVIVE_SECONDS,32,tint,3.0,true)
		draw_circle(at,22.0*scale_value,Color(tint,0.35))
		draw_rect(Rect2(at+Vector2(-20,-27)*scale_value,Vector2(40*scale_value,4)),Color("#222222"))
		draw_rect(Rect2(at+Vector2(-20,-27)*scale_value,Vector2(40*scale_value*float(stats[0])/100.0,4)),tint)
		if traces.has(id):
			var end: Vector2 = (Vector2(displayed[id])+facing*Combat.RANGE).clamp(State.WORLD.position,State.WORLD.end)
			draw_line(at,origin+end*scale_value,Color("#ffdc91"),2.0,true)
		draw_set_transform(at,facing.angle()+PI*0.5,Vector2.ONE*scale_value)
		draw_texture_rect(Soldier,Rect2(-23,-23,46,46),false,tint)
		draw_set_transform(Vector2.ZERO)
		draw_string(ThemeDB.fallback_font,at+Vector2(-20,-30*scale_value),"VOCÊ" if id==local_id else ("HOST" if id==1 else "ALIADO"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
