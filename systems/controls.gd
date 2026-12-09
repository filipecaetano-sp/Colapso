extends Control
const RADIUS := 66.0
const VISUAL_RADIUS := 95.0
const STICK_SKIN = preload("res://assets/art/hud/stick.png")
const THUMB_SKIN = preload("res://assets/art/hud/thumb.png")
const Atlas = preload("res://systems/ui_atlas.gd")
var stick_art: Texture2D
var thumb_art: Texture2D
const DEADZONE := 0.075
const FIRE_ON := 0.72
const FIRE_OFF := 0.60
const CAPTURE_RADIUS := 154.0
const ORIGIN_SHIFT := 24.0

static func fire_gate(magnitude: float,was_firing: bool) -> bool:
	return magnitude >= (FIRE_OFF if was_firing else FIRE_ON)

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
var right_displacement := Vector2.ZERO
var enabled := true
var display_movement := Vector2.ZERO
var display_aim := Vector2.ZERO
func _process(delta: float) -> void:
	var old_move := display_movement
	var old_aim := display_aim
	display_movement = display_movement.move_toward(movement,delta*24.0)
	display_aim = display_aim.move_toward(right_displacement,delta*24.0)
	if old_move!=display_movement or old_aim!=display_aim:
		queue_redraw()
func _ready() -> void:
	stick_art = Atlas.modern_or("hud_stick",STICK_SKIN)
	thumb_art = Atlas.modern_or("hud_thumb",THUMB_SKIN)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()
func reset() -> void:
	left_id = -1
	right_id = -1
	movement = Vector2.ZERO
	aim = Vector2.ZERO
	aiming = false
	right_displacement = Vector2.ZERO
	display_movement = Vector2.ZERO
	display_aim = Vector2.ZERO
	queue_redraw()
func _input(event: InputEvent) -> void:
	# Release captured touches even if input was disabled mid-gesture.
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		var owned: bool = event.index==left_id or event.index==right_id
		if event.index == left_id:
			left_id = -1
			movement = Vector2.ZERO
		if event.index == right_id:
			right_id = -1
			aim = Vector2.ZERO
			aiming = false
			right_displacement = Vector2.ZERO
		queue_redraw()
		if owned:
			get_viewport().set_input_as_handled()
	elif enabled and event is InputEventScreenDrag and (event.index == left_id or event.index == right_id):
		_drag(event)
		get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*Vector2(event.position)
		# HUD buttons retain priority for new touches; captured fingers
		# continue to own their stick outside the capture circle.
		if point.distance_to(stick_center(0))<=CAPTURE_RADIUS and left_id == -1 and event.index!=right_id:
			left_id = event.index
			left_origin = stick_center(0)+(point-stick_center(0)).limit_length(ORIGIN_SHIFT)
			_apply_point(0,point)
			get_viewport().set_input_as_handled()
		elif point.distance_to(stick_center(1))<=CAPTURE_RADIUS and right_id == -1 and event.index!=left_id:
			right_id = event.index
			right_origin = stick_center(1)+(point-stick_center(1)).limit_length(ORIGIN_SHIFT)
			_apply_point(1,point)
			get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag:
		_drag(event)

func _apply_point(side: int,point: Vector2) -> void:
	if side==0:
		movement = response((point-left_origin)/RADIUS)
	else:
		var raw := ((point-right_origin)/RADIUS).limit_length()
		right_displacement = raw
		# Aim at full directional precision even within the inner ring.
		# Movement remains exclusively on the left stick.
		aim = raw.normalized() if raw.length()>DEADZONE else Vector2.ZERO
		aiming = fire_gate(raw.length(),aiming)

func _drag(event: InputEventScreenDrag) -> void:
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*Vector2(event.position)
	if event.index == left_id:
		_apply_point(0,point)
	elif event.index == right_id:
		_apply_point(1,point)
	queue_redraw()
func stick_center(side: int) -> Vector2:
	return Vector2(112 if side==0 else size.x-112,size.y-120)
func _draw() -> void:
	for side in [0,1]:
		var active: bool = left_id>=0 if side==0 else right_id>=0
		var origin: Vector2 = (left_origin if side==0 else right_origin) if active else stick_center(side)
		var offset: Vector2 = (display_movement if side==0 else display_aim)*RADIUS
		var radius := VISUAL_RADIUS
		draw_texture_rect(stick_art if stick_art!=null else STICK_SKIN,Rect2(origin-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false,Color(1,1,1,0.86 if active else 0.66))
		var thumb := origin+offset
		draw_texture_rect(thumb_art if thumb_art!=null else THUMB_SKIN,Rect2(thumb-Vector2.ONE*35,Vector2.ONE*70),false,Color(1,1,1,0.98 if active else 0.85))
		if side==1:
			draw_arc(origin,RADIUS*FIRE_ON,0,TAU,48,Color(1.0,0.40,0.30,0.85) if aiming else Color(0.78,0.83,0.85,0.44),2.0,true)
			draw_arc(thumb,15.0,0,TAU,32,Color(0.9,0.92,0.92,0.8),1.5,true)
			draw_line(thumb-Vector2(24,0),thumb+Vector2(24,0),Color(0.9,0.92,0.92,0.8),1.4,true)
			draw_line(thumb-Vector2(0,24),thumb+Vector2(0,24),Color(0.9,0.92,0.92,0.8),1.4,true)
		else:
			for i in range(4):
				var dir := Vector2.from_angle(i*PI*0.5)
				var tip := thumb+dir*19
				draw_colored_polygon(PackedVector2Array([tip,tip-dir*7+dir.orthogonal()*4,tip-dir*7-dir.orthogonal()*4]),Color(0.9,0.92,0.92,0.88))
