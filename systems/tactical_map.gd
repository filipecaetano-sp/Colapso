extends Control
const Atlas = preload("res://systems/ui_atlas.gd")
var frame_art: Texture2D
const RADAR_SKIN = preload("res://assets/art/hud/stick.png")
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
var mission
var tick := 0.0
const WORLD_RADIUS := 760.0
func _ready() -> void:
	frame_art = Atlas.modern_or("hud_stick",RADAR_SKIN)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(174,174)
func update_map(delta: float,sector: int,complete: bool) -> void:
	active_sector = sector
	cleared = complete
	tick += delta
	if tick>=0.12:
		tick = 0.0
		queue_redraw()
func _project(at: Vector2,r: float) -> Vector2:
	return (at-player.position)*(r/WORLD_RADIUS)
func _line(a: Vector2,b: Vector2,r: float,tint: Color) -> void:
	# Clip segments to the circle before drawing, including walls crossing radar.
	var d := b-a
	var aa := d.length_squared()
	if aa<0.0001:
		return
	var bb := 2.0*a.dot(d)
	var cc := a.length_squared()-r*r
	var discriminant := bb*bb-4.0*aa*cc
	if discriminant<0.0:
		return
	var t0 := maxf(0.0,(-bb-sqrt(discriminant))/(2.0*aa))
	var t1 := minf(1.0,(-bb+sqrt(discriminant))/(2.0*aa))
	if t0<=t1:
		draw_line(size*0.5+a+d*t0,size*0.5+a+d*t1,tint,1.0,true)
func _marker(at: Vector2,r: float,tint: Color,diameter: float=3.0,edge: bool=false) -> void:
	var offset := _project(at,r)
	if edge:
		offset = offset.limit_length(r-6)
	if offset.length()<=r-5:
		draw_circle(size*0.5+offset,diameter,tint,true,-1,true)
func _draw() -> void:
	if not is_instance_valid(level) or not is_instance_valid(player):
		return
	var c := size*0.5
	var r := minf(size.x,size.y)*0.5-8
	draw_texture_rect(frame_art if frame_art!=null else RADAR_SKIN,Rect2(c-Vector2.ONE*(r+5),Vector2.ONE*(r+5)*2.0),false,Color(1,1,1,0.79))
	draw_circle(c,r-5,Color(0.025,0.035,0.04,0.86),true,-1,true)
	for fraction in [0.33,0.66,1.0]:
		draw_arc(c,r*fraction,0,TAU,64,Color(0.88,0.61,0.32,0.24),1,true)
	# Broad phase only: the exact circle clipping below remains authoritative.
	var radar_bounds := Rect2(player.position-Vector2.ONE*WORLD_RADIUS,Vector2.ONE*WORLD_RADIUS*2.0)
	for wall in level.walls:
		var rect: Rect2 = wall
		if not radar_bounds.intersects(rect,true):
			continue
		var corners := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
		for i in range(4):
			_line(_project(corners[i],r),_project(corners[(i+1)%4],r),r-3,Color("#69747b"))
	for wall in level.angled_walls:
		var a: Vector2 = wall["a"]
		var b: Vector2 = wall["b"]
		var bounds := Rect2(a.min(b),(b-a).abs())
		if not radar_bounds.intersects(bounds,true):
			continue
		_line(_project(a,r),_project(b,r),r-3,Color("#85373c"))
	for site in level.exterior_sites:
		_marker(site["at"],r,Color("#b7b69a"),2.5)
	if is_instance_valid(mission):
		for enemy in mission.enemies:
			if is_instance_valid(enemy) and not enemy.dead:
				var elite: bool = not enemy.elite_trait.is_empty()
				_marker(enemy.position,r,Color("#ffc46b") if elite else Color("#ff343c"),4.0 if elite else 3.0)
		if is_instance_valid(mission.field_contracts):
			for contract in mission.field_contracts.entries:
				if not contract["done"]:
					_marker(contract["at"],r,Color("#75cde5"),4.0)
		var goal: Vector2 = mission._feedback_goal()
		if goal.is_finite():
			_marker(goal,r,Color("#79ee88"),4.0,true)
	if is_instance_valid(vip):
		_marker(vip.position,r,Color("#e6ce71"),3.0)
	if is_instance_valid(boss) and not boss.dead:
		_marker(boss.position,r,Color("#ff985e"),5.0,true)
	draw_colored_polygon(PackedVector2Array([c+player.facing*9,c+player.facing.rotated(2.45)*6,c+player.facing.rotated(-2.45)*6]),Color("#f5f5e8"))
	draw_arc(c,r,0,TAU,64,Color("#d69355"),2,true)
	var life := clampf(player.health/100.0,0.0,1.0)
	for i in range(20):
		var start := PI*0.66+float(i)*PI*1.08/20.0
		var end := start+PI*1.08/20.0*0.70
		draw_arc(c,r+5,start,end,4,Color("#52b6ff") if float(i)/20.0<life else Color(0.18,0.22,0.27,0.65),3,true)
	var protection := clampf(player.damage_reduction(),0.0,0.85)/0.85
	if protection>0.0:
		draw_arc(c,r-7,-PI*0.35,-PI*0.35+PI*0.7*protection,24,Color("#a2ddf8"),2,true)
