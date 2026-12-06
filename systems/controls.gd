extends Control
const RADIUS := 66.0
var left_id := -1
var right_id := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var movement := Vector2.ZERO
var aim := Vector2.ZERO
var aiming := false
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
	if event is InputEventScreenTouch and event.pressed:
		if event.position.y < size.y*0.47:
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
		movement = ((event.position-left_origin)/RADIUS).limit_length()
	elif event.index == right_id:
		aim = ((event.position-right_origin)/RADIUS).limit_length()
		aiming = aim.length()>0.18
	queue_redraw()
func _draw() -> void:
	for side in [0,1]:
		var active: bool = left_id >= 0 if side == 0 else right_id >= 0
		var origin: Vector2 = (left_origin if side == 0 else right_origin) if active else Vector2(112 if side == 0 else size.x-112,size.y-104)
		var offset: Vector2 = (movement if side == 0 else aim)*RADIUS
		draw_circle(origin,RADIUS,Color(0.07,0.09,0.09,0.38))
		draw_arc(origin,RADIUS,0,TAU,64,Color(0.67,0.72,0.65,0.55),2.0,true)
		draw_circle(origin+offset,26,Color(0.52,0.58,0.50,0.43))
		draw_arc(origin+offset,26,0,TAU,32,Color(0.76,0.8,0.72,0.55),1.5,true)
