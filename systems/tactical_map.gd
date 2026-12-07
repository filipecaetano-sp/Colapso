extends Control
var level
var player
var active_sector := 0
var cleared := false
var mission_mode := "extraction"
var vip
var devices
var operation
var field_objectives
var boss
var tick := 0.0
const MAP_SIZE := Vector2(3600,2640)
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240,90)
func update_map(delta: float,sector: int,complete: bool) -> void:
	active_sector = sector
	cleared = complete
	tick += delta
	if tick>=0.12:
		tick = 0.0
		queue_redraw()
func _draw() -> void:
	if not is_instance_valid(level) or not is_instance_valid(player):
		return
	var area := Rect2(Vector2(7,7),size-Vector2(14,14))
	var uniform_scale := minf(area.size.x/MAP_SIZE.x,area.size.y/MAP_SIZE.y)
	var actual := MAP_SIZE*uniform_scale
	area = Rect2(area.get_center()-actual*0.5,actual)
	var factor := Vector2.ONE*uniform_scale
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.027,0.033,0.85))
	draw_rect(area,Color(0.20,0.21,0.23))
	if not is_instance_valid(field_objectives):
		draw_rect(Rect2(area.position+Vector2(active_sector*1200.0,0)*factor,Vector2(1200,MAP_SIZE.y)*factor),Color(0.42,0.20,0.22,0.32))
	if not level.interiors.is_empty():
		for room in level.interiors:
			var rect: Rect2 = room
			draw_rect(Rect2(area.position+rect.position*factor,rect.size*factor),Color(0.32,0.37,0.38))
		for prop in level.props:
			var rect: Rect2 = prop["rect"]
			draw_rect(Rect2(area.position+rect.position*factor,rect.size*factor),Color(0.10,0.14,0.15))
	for facility in level.polygon_facilities:
		var points := PackedVector2Array()
		for point in facility["polygon"]:
			points.append(area.position+Vector2(point)*factor)
		draw_colored_polygon(points,Color(0.34,0.40,0.41))
	for wall in level.angled_walls:
		draw_line(area.position+Vector2(wall["a"])*factor,area.position+Vector2(wall["b"])*factor,Color("#101619"),1.3,true)
	for wall in level.walls:
		var rect: Rect2 = wall
		draw_rect(Rect2(area.position+rect.position*factor,rect.size*factor),Color(0.055,0.06,0.075))
	for id in level.doors:
		var rect: Rect2 = level.door_rects[id]
		draw_rect(Rect2(area.position+rect.position*factor,Vector2(maxf(2.0,rect.size.x*factor.x),rect.size.y*factor.y)),Color(0.76,0.51,0.25))
	for id in level.secondary_gate_rects:
		var gate: Rect2 = level.secondary_gate_rects[id]
		draw_rect(Rect2(area.position+gate.position*factor,Vector2(maxf(2.0,gate.size.x*factor.x),gate.size.y*factor.y)),Color("#bb9258") if level.secondary_gates.has(id) else Color("#8abf91"))
	var goal: Vector2 = level.gate_route(active_sector,player.position) if active_sector<2 and cleared else Vector2(3480,640)
	if is_instance_valid(field_objectives):
		for i in range(field_objectives.sites.size()):
			var site: Vector2 = area.position+Vector2(field_objectives.sites[i])*factor
			var tint := Color("#91ca99") if field_objectives.done[i] else (Color("#e7b36d") if field_objectives.active==i else (Color("#86c9d5") if field_objectives.available(i) else Color("#6b7d7d")))
			draw_circle(site,3.4,tint)
		if field_objectives.can_extract():
			draw_arc(area.position+Vector2(field_objectives.extraction)*factor,5.0,0.0,TAU,20,Color("#91ca99"),2.0,true)
	elif cleared and mission_mode!="endless":
		draw_circle(area.position+goal*factor,3.5,Color(0.61,0.91,0.49))
	if is_instance_valid(operation) and not operation.armed[active_sector]:
		var beacon: Vector2 = operation.BEACONS[active_sector]
		draw_circle(area.position+beacon*factor,3.2,Color("#e2bd78"))
	if is_instance_valid(devices):
		var point_of_interest: Vector2 = devices.target(active_sector)
		if point_of_interest.is_finite():
			draw_circle(area.position+point_of_interest*factor,3.2,Color("#8dd0dd"))
	if is_instance_valid(vip):
		draw_circle(area.position+vip.position*factor,3.0,Color("#d7b85e"))
	if is_instance_valid(boss) and not boss.dead:
		var marker: Vector2 = area.position+boss.position*factor
		draw_circle(marker,5.0,Color("#d95b4d"))
		draw_arc(marker,7.0,0.0,TAU,18,Color("#ffab8c"),1.5,true)
	var point: Vector2 = area.position+player.position*factor
	draw_circle(point,4.0,Color(0.91,0.96,0.84))
	draw_line(point,point+player.facing*9.0,Color(0.85,0.93,0.74),2.0,true)
	draw_rect(area,Color(0.55,0.57,0.60,0.7),false,1.0)
