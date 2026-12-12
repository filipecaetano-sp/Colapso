extends Control
class_name LabTwinStick

const RADIUS := 62.0
const DEADZONE := 0.08
const FIRE_PRESS := 0.34
const FIRE_RELEASE := 0.26
var firing := false
var sprint_requested := false
var stamina_fraction := 1.0
var sprint_active := false
var sprint_exhausted := false
signal interact_requested
signal reload_requested
signal switch_requested
signal grenade_requested
var weapon_caption := "TROCAR"
var grenade_caption := "GRANADA 3"
var reload_caption := "RECARGA"
var interaction_available := false
var pressed_actions: Dictionary = {}
var action_style_cache: Dictionary = {}
var interaction_text := "ABRIR"
var left_id := -1
var right_id := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var movement := Vector2.ZERO
var aim := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(reset)

func reset() -> void:
	left_id = -1
	right_id = -1
	movement = Vector2.ZERO
	aim = Vector2.ZERO
	firing = false
	sprint_requested = false
	sprint_active = false
	pressed_actions.clear()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		reset()

func stick_value(delta: Vector2) -> Vector2:
	var value := delta/stick_radius()
	var strength := value.length()
	if strength <= DEADZONE:
		return Vector2.ZERO
	return value.normalized()*clampf((strength-DEADZONE)/(1.0-DEADZONE),0.0,1.0)

func stick_radius() -> float:
	return clampf(size.y*0.102,56.0,90.0)

# Follow the finger only after it exceeds the full radius. This avoids
# a long dead travel when reversing after dragging far beyond the stick.
func follow_origin(origin: Vector2, finger: Vector2) -> Vector2:
	var displacement := finger-origin
	return finger-displacement.limit_length(stick_radius())

func update_aim(value: Vector2) -> void:
	aim = value
	firing = aim.length() >= (FIRE_RELEASE if firing else FIRE_PRESS)

func sprint_rect() -> Rect2:
	return Rect2(Vector2(26.0,size.y-252.0),Vector2(192.0,58.0))

func set_stamina(value: float,active: bool,exhausted: bool) -> void:
	var fraction := clampf(value/100.0,0.0,1.0)
	if exhausted:
		sprint_requested = false
	if absf(fraction-stamina_fraction)>0.007 or active!=sprint_active or exhausted!=sprint_exhausted:
		stamina_fraction = fraction
		sprint_active = active
		sprint_exhausted = exhausted
		queue_redraw()

func switch_rect() -> Rect2:
	return Rect2(Vector2(size.x-218.0,size.y-320.0),Vector2(192.0,58.0))

func grenade_rect() -> Rect2:
	return Rect2(Vector2(size.x-218.0,size.y-388.0),Vector2(192.0,58.0))

func set_arsenal_caption(weapon: String,count: int) -> void:
	var next_caption := "TROCAR" if weapon.length()>6 else "TROCAR "+weapon
	var next_grenade := "GRANADA %d" % count
	if weapon_caption!=next_caption or grenade_caption!=next_grenade:
		weapon_caption = next_caption
		grenade_caption = next_grenade
		queue_redraw()

func _action_style(active: bool,primary: bool) -> StyleBoxFlat:
	var key := "%s:%s" % [active,primary]
	if not action_style_cache.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.19,0.27,0.21,0.94) if active else Color(0.035,0.055,0.06,0.86)
		style.border_color = Color(0.83,0.90,0.66) if active else Color(0.60,0.72,0.63,0.85)
		if primary and not active:
			style.border_color = Color(0.85,0.75,0.44,0.94)
		style.set_corner_radius_all(12)
		style.set_border_width_all(1)
		style.border_width_bottom = 3
		action_style_cache[key] = style
	return action_style_cache[key] as StyleBoxFlat

func _draw_action(r: Rect2,caption: String,kind: String) -> void:
	var active := pressed_actions.values().has(kind) or (kind=="sprint" and sprint_requested)
	draw_style_box(_action_style(active,kind=="interact"),r)
	var c := r.position+Vector2(25,r.size.y*0.5)
	var ink := Color(0.86,0.91,0.78)
	match kind:
		"sprint":
			draw_polyline(PackedVector2Array([c+Vector2(-9,8),c+Vector2(1,0),c+Vector2(-5,-7)]),ink,3,true)
			draw_line(c+Vector2(1,0),c+Vector2(10,8),ink,2,true)
			draw_circle(c+Vector2(4,-10),4,ink)
		"switch":
			draw_line(c+Vector2(-10,-5),c+Vector2(10,-5),ink,2,true)
			draw_polyline(PackedVector2Array([c+Vector2(5,-10),c+Vector2(10,-5),c+Vector2(5,0)]),ink,2,true)
			draw_line(c+Vector2(-10,6),c+Vector2(10,6),ink,2,true)
			draw_polyline(PackedVector2Array([c+Vector2(-5,1),c+Vector2(-10,6),c+Vector2(-5,11)]),ink,2,true)
		"grenade":
			draw_circle(c+Vector2(0,4),8,ink,false,2,true)
			draw_line(c+Vector2(0,-4),c+Vector2(0,-11),ink,2,true)
			draw_arc(c+Vector2(5,-9),4,0,TAU,12,ink,2,true)
		"reload":
			draw_arc(c,9,0.3,5.6,22,ink,2,true)
			draw_polyline(PackedVector2Array([c+Vector2(4,-11),c+Vector2(10,-5),c+Vector2(2,-3)]),ink,2,true)
		"interact":
			draw_polyline(PackedVector2Array([c+Vector2(-7,-10),c+Vector2(4,0),c+Vector2(-7,10)]),ink,3,true)
	var font := ThemeDB.fallback_font
	var font_size := 18
	while font_size>12 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>r.size.x-53.0:
		font_size -= 1
	draw_string(font,r.position+Vector2(43,r.size.y*0.5+font_size*0.35),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0.93,0.96,0.91))

func reload_rect() -> Rect2:
	return Rect2(Vector2(size.x-218.0,size.y-252.0),Vector2(192.0,58.0))

func set_reload_caption(caption: String) -> void:
	if reload_caption!=caption:
		reload_caption = caption
		queue_redraw()

func interaction_rect() -> Rect2:
	return Rect2(Vector2(size.x*0.5-116.0,size.y-92.0),Vector2(232,64))

func set_interaction(available: bool,caption: String) -> void:
	if interaction_available!=available or interaction_text!=caption:
		interaction_available = available
		interaction_text = caption
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			if event.index==left_id or event.index==right_id:
				return
			if sprint_rect().has_point(event.position):
				if not sprint_exhausted:
					sprint_requested = not sprint_requested
				pressed_actions[event.index] = "sprint"
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if switch_rect().has_point(event.position):
				pressed_actions[event.index] = "switch"
				switch_requested.emit()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if grenade_rect().has_point(event.position):
				pressed_actions[event.index] = "grenade"
				grenade_requested.emit()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if reload_rect().has_point(event.position):
				pressed_actions[event.index] = "reload"
				reload_requested.emit()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if interaction_available and interaction_rect().has_point(event.position):
				pressed_actions[event.index] = "interact"
				interact_requested.emit()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			# Upper HUD is excluded from stick acquisition.
			if event.position.y < 145.0:
				return
			if event.position.x < size.x*0.5 and left_id < 0:
				left_id = event.index
				left_origin = event.position
				movement = Vector2.ZERO
			elif event.position.x >= size.x*0.5 and right_id < 0:
				right_id = event.index
				right_origin = event.position
				update_aim(Vector2.ZERO)
		else:
			pressed_actions.erase(event.index)
			if event.index == left_id:
				left_id = -1
				movement = Vector2.ZERO
			if event.index == right_id:
				right_id = -1
				update_aim(Vector2.ZERO)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == left_id:
			left_origin = follow_origin(left_origin,event.position)
			movement = stick_value(event.position-left_origin)
			queue_redraw()
		elif event.index == right_id:
			right_origin = follow_origin(right_origin,event.position)
			update_aim(stick_value(event.position-right_origin))
			queue_redraw()

func _draw() -> void:
	var sr := sprint_rect()
	var caption := "CANSADO" if sprint_exhausted else ("CORRENDO" if sprint_active else ("CORRER" if OS.has_feature("mobile") else "SHIFT CORRER"))
	_draw_action(sr,caption,"sprint")
	var bar := Rect2(sr.position+Vector2(9,47),Vector2(sr.size.x-18,5))
	draw_rect(bar,Color(0.12,0.17,0.16,0.9))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*stamina_fraction,bar.size.y)),Color(0.89,0.56,0.23) if sprint_exhausted else Color(0.53,0.83,0.58))
	_draw_action(switch_rect(),weapon_caption if OS.has_feature("mobile") else "Q "+weapon_caption,"switch")
	_draw_action(grenade_rect(),grenade_caption if OS.has_feature("mobile") else "G "+grenade_caption,"grenade")
	_draw_action(reload_rect(),reload_caption if OS.has_feature("mobile") else "R "+reload_caption,"reload")
	if interaction_available:
		_draw_action(interaction_rect(),interaction_text if OS.has_feature("mobile") else "E "+interaction_text,"interact")
	if not OS.has_feature("mobile") and left_id<0 and right_id<0:
		return
	var radius := stick_radius()
	var left := left_origin if left_id>=0 else Vector2(110,size.y-110)
	var right := right_origin if right_id>=0 else Vector2(size.x-110,size.y-110)
	draw_circle(left,radius,Color(0.03,0.05,0.05,0.34))
	draw_arc(left,radius,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_arc(left,radius-8.0,0,TAU,64,Color(0.49,0.62,0.54,0.35),1.5,true)
	draw_circle(left+movement*radius,25,Color(0.67,0.76,0.71,0.65))
	draw_arc(left+movement*radius,25,0,TAU,32,Color(0.91,0.94,0.86,0.8),2,true)
	draw_circle(right,radius,Color(0.03,0.05,0.05,0.34))
	draw_arc(right,radius,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_arc(right,radius-8.0,0,TAU,64,Color(0.49,0.62,0.54,0.35),1.5,true)
	draw_circle(right+aim*radius,25,Color(0.87,0.63,0.34,0.85) if firing else Color(0.67,0.76,0.71,0.65))
	var reticle := right+aim*radius
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(reticle+axis*8.0,reticle+axis*17.0,Color(0.96,0.97,0.91,0.85),2,true)
