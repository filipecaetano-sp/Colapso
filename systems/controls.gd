extends Control
const RADIUS := 66.0
const VISUAL_RADIUS := 95.0
const DEADZONE := 0.10
const FIRE_ON := 0.20
const FIRE_OFF := 0.13

static func response(raw: Vector2) -> Vector2:
	var magnitude := minf(raw.length(),1.0)
	if magnitude<=DEADZONE:
		return Vector2.ZERO
	return raw.normalized()*((magnitude-DEADZONE)/(1.0-DEADZONE))
var left_id := -1
var right_id := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var movement := Vector2.ZERO
var aim := Vector2.ZERO
var aiming := false
var enabled := true
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func reset() -> void:
	left_id = -1
	right_id = -1
	movement = Vector2.ZERO
	aim = Vector2.ZERO
	aiming = false
	queue_redraw()
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		if event.index == left_id:
			left_id = -1
			movement = Vector2.ZERO
		if event.index == right_id:
			right_id = -1
			aim = Vector2.ZERO
			aiming = false
		queue_redraw()
	elif event is InputEventScreenDrag and (event.index == left_id or event.index == right_id):
		_drag(event)
		get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch and event.pressed:
		if event.position.y < size.y*0.40:
			return
		if event.position.x < size.x*0.32 and left_id == -1:
			left_id = event.index
			left_origin = event.position
		elif event.position.x > size.x*0.68 and right_id == -1:
			right_id = event.index
			right_origin = event.position
		queue_redraw()
	elif event is InputEventScreenDrag:
		_drag(event)
func _drag(event: InputEventScreenDrag) -> void:
	if event.index == left_id:
		movement = response((event.position-left_origin)/RADIUS)
	elif event.index == right_id:
		var raw := ((event.position-right_origin)/RADIUS).limit_length()
		aim = response(raw)
		aiming = raw.length()>(FIRE_OFF if aiming else FIRE_ON)
	queue_redraw()
func stick_center(side: int) -> Vector2:
	return Vector2(112 if side==0 else size.x-112,size.y-120)
func _draw() -> void:
	for side in [0,1]:
		var active: bool = left_id >= 0 if side == 0 else right_id >= 0
		var origin: Vector2 = (left_origin if side == 0 else right_origin) if active else stick_center(side)
		var offset: Vector2 = (movement if side == 0 else aim)*RADIUS
		var accent := Color(0.95,0.32,0.33,0.86)
		accent.a *= 1.0 if active else 0.72
		draw_circle(origin,VISUAL_RADIUS,Color(0.13,0.015,0.025,0.53 if active else 0.42),true,-1,true)
		for ring in range(12,90,5):
			draw_arc(origin,float(ring),0,TAU,64,Color(0.78,0.18,0.20,0.10),1,true)
		draw_arc(origin,VISUAL_RADIUS,0,TAU,64,Color(0.78,0.8,0.82,0.19),1.5,true)
		draw_arc(origin,VISUAL_RADIUS-5,0,TAU,64,accent,2.0,true)
		for i in range(4):
			var dir := Vector2.from_angle(i*PI/2.0)
			draw_line(origin+dir*(VISUAL_RADIUS-13),origin+dir*(VISUAL_RADIUS-5),accent,2.0,true)
		draw_circle(origin+offset,31,Color(0.02,0.02,0.025,0.87),true,-1,true)
		draw_circle(origin+offset,23,Color(0.32,0.33,0.34,0.86),true,-1,true)
		draw_line(origin+offset-Vector2(10,0),origin+offset+Vector2(10,0),Color.WHITE,1,true)
		draw_line(origin+offset-Vector2(0,10),origin+offset+Vector2(0,10),Color.WHITE,1,true)
		draw_arc(origin+offset,24,0,TAU,32,accent,2.0,true)
