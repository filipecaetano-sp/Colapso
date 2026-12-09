extends Control
class_name LabTwinStick

const RADIUS := 62.0
const DEADZONE := 0.13
var left_id := -1
var right_id := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var movement := Vector2.ZERO
var aim := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func reset() -> void:
	left_id = -1
	right_id = -1
	movement = Vector2.ZERO
	aim = Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()

func stick_value(delta: Vector2) -> Vector2:
	var value := delta/RADIUS
	var strength := value.length()
	if strength <= DEADZONE:
		return Vector2.ZERO
	return value.normalized()*clampf((strength-DEADZONE)/(1.0-DEADZONE),0.0,1.0)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# Upper HUD is excluded from stick acquisition.
			if event.position.y < 90.0:
				return
			if event.position.x < size.x*0.5 and left_id < 0:
				left_id = event.index
				left_origin = event.position
				movement = Vector2.ZERO
			elif event.position.x >= size.x*0.5 and right_id < 0:
				right_id = event.index
				right_origin = event.position
				aim = Vector2.ZERO
		else:
			if event.index == left_id:
				left_id = -1
				movement = Vector2.ZERO
			if event.index == right_id:
				right_id = -1
				aim = Vector2.ZERO
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == left_id:
			movement = stick_value(event.position-left_origin)
		elif event.index == right_id:
			aim = stick_value(event.position-right_origin)
		queue_redraw()

func _draw() -> void:
	if not OS.has_feature("mobile") and left_id<0 and right_id<0:
		return
	var left := left_origin if left_id>=0 else Vector2(110,size.y-110)
	var right := right_origin if right_id>=0 else Vector2(size.x-110,size.y-110)
	draw_circle(left,RADIUS,Color(0.03,0.05,0.05,0.34))
	draw_arc(left,RADIUS,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_circle(left+movement*RADIUS,23,Color(0.67,0.76,0.71,0.60))
	draw_circle(right,RADIUS,Color(0.03,0.05,0.05,0.34))
	draw_arc(right,RADIUS,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_circle(right+aim*RADIUS,23,Color(0.67,0.76,0.71,0.60))
