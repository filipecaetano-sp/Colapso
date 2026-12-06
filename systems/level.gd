extends Node2D
const FLOOR = preload("res://assets/art/asphalt.svg")
const CRATE = preload("res://assets/art/crate.svg")
const CAR = preload("res://assets/art/car.svg")
const CELL := 40
const WIDTH := 3600
const HEIGHT := 1280
var nav := AStarGrid2D.new()
var walls: Array[Rect2] = []
var props: Array[Dictionary] = []
var doors: Dictionary = {}
var door_rects: Dictionary = {}
func _ready() -> void:
	nav.region = Rect2i(0,0,90,32)
	nav.cell_size = Vector2(CELL,CELL)
	nav.offset = Vector2(CELL/2.0,CELL/2.0)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	_wall(Rect2(0,0,WIDTH,40))
	_wall(Rect2(0,HEIGHT-40,WIDTH,40))
	_wall(Rect2(0,0,40,HEIGHT))
	_wall(Rect2(WIDTH-40,0,40,HEIGHT))
	for sector in range(3):
		var x: float = 1200.0*sector
		var shift: float = 0.0 if sector==0 else (70.0 if sector==1 else -60.0)
		_wall(Rect2(x+190+shift,70,370,330))
		_wall(Rect2(x+650,70,380,280))
		_wall(Rect2(x+130,900,370,310))
		_wall(Rect2(x+720+shift,880,330,330))
		_prop(Rect2(x+440+shift,455,110,55),"car")
		_prop(Rect2(x+760,755,88,66),"crate")
		_prop(Rect2(x+920,420,65,65),"crate")
		if sector < 2:
			var boundary: float = x+1200.0
			_wall(Rect2(boundary-20,40,40,460))
			_wall(Rect2(boundary-20,780,40,460))
			var rect := Rect2(boundary-20,500,40,280)
			door_rects[sector] = rect
			doors[sector] = _body(rect)
			_mark(rect,true)
	queue_redraw()
func _body(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body
func _mark(rect: Rect2,solid: bool) -> void:
	var expanded := rect.grow(22.0)
	for y in range(maxi(0,floori(expanded.position.y/CELL)),mini(32,ceili(expanded.end.y/CELL))):
		for x in range(maxi(0,floori(expanded.position.x/CELL)),mini(90,ceili(expanded.end.x/CELL))):
			var p := Vector2i(x,y)
			if expanded.has_point(Vector2(x*CELL+CELL/2.0,y*CELL+CELL/2.0)):
				nav.set_point_solid(p,solid)
func _wall(rect: Rect2) -> void:
	walls.append(rect)
	_body(rect)
	_mark(rect,true)
func _prop(rect: Rect2,kind: String) -> void:
	props.append({"rect":rect,"kind":kind})
	_body(rect)
	_mark(rect,true)
func open_door(sector: int) -> void:
	if not doors.has(sector):
		return
	var body: StaticBody2D = doors[sector]
	body.collision_layer = 0
	body.queue_free()
	doors.erase(sector)
	_mark(door_rects[sector],false)
	for rect in walls:
		_mark(rect,true)
	for p in props:
		_mark(p["rect"],true)
	queue_redraw()
func _nearest_free(p: Vector2i) -> Vector2i:
	if nav.is_in_boundsv(p) and not nav.is_point_solid(p):
		return p
	for radius in range(1,4):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var candidate := p+Vector2i(x,y)
				if nav.is_in_boundsv(candidate) and not nav.is_point_solid(candidate):
					return candidate
	return Vector2i(-1,-1)
func path_between(from: Vector2,to: Vector2) -> PackedVector2Array:
	var a := _nearest_free(Vector2i(floori(from.x/CELL),floori(from.y/CELL)))
	var b := _nearest_free(Vector2i(floori(to.x/CELL),floori(to.y/CELL)))
	if not nav.is_in_boundsv(a) or not nav.is_in_boundsv(b):
		return PackedVector2Array()
	return nav.get_point_path(a,b)
func _draw() -> void:
	draw_texture_rect(FLOOR,Rect2(0,0,WIDTH,HEIGHT),true)
	for sector in range(3):
		var x: float = 1200.0*sector
		for j in range(12):
			draw_rect(Rect2(x+45+j*95,634,45,5),Color(0.63,0.59,0.43,0.44))
		for y in [420,852]:
			draw_line(Vector2(x+40,y),Vector2(x+1160,y),Color(0.55,0.54,0.45,0.5),3)
	for rect in walls:
		draw_rect(Rect2(rect.position+Vector2(1,5),rect.size+Vector2(14,14)),Color(0,0,0,0.35))
		draw_rect(rect,Color(0.30,0.32,0.29))
		draw_rect(rect.grow(-9),Color(0.20,0.23,0.21))
		draw_rect(rect,Color(0.48,0.48,0.42),false,4)
		if rect.size.x>100 and rect.size.y>100:
			for i in range(1,4):
				draw_line(rect.position+Vector2(14,rect.size.y*i/4),rect.position+Vector2(rect.size.x-14,rect.size.y*i/4),Color(0.32,0.34,0.30),2)
	for p in props:
		draw_texture_rect(CAR if p["kind"]=="car" else CRATE,p["rect"],false)
	for sector in doors:
		var rect: Rect2 = door_rects[sector]
		draw_rect(rect,Color(0.36,0.32,0.23))
		draw_rect(rect,Color(0.72,0.57,0.26),false,3)
		for j in range(8):
			draw_line(rect.position+Vector2(0,j*35),rect.position+Vector2(40,j*35+25),Color(0.20,0.21,0.18),5)
	draw_rect(Rect2(3430,555,100,170),Color(0.26,0.54,0.38,0.28))
	draw_rect(Rect2(3430,555,100,170),Color(0.50,0.77,0.54),false,3)
