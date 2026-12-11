extends Control
class_name LabTwinStick

const RADIUS := 62.0
const DEADZONE := 0.08
const FIRE_PRESS := 0.34
const FIRE_RELEASE := 0.26
var firing := false
signal interact_requested
signal reload_requested
signal switch_requested
signal grenade_requested
var weapon_caption := "TROCAR"
var grenade_caption := "GRANADA 3"
var reload_caption := "RECARGA"
var interaction_available := false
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

func switch_rect() -> Rect2:
	return Rect2(Vector2(size.x-260.0,size.y-282.0),Vector2(144.0,54.0))

func grenade_rect() -> Rect2:
	return Rect2(Vector2(size.x-260.0,size.y-346.0),Vector2(144.0,54.0))

func set_arsenal_caption(weapon: String,count: int) -> void:
	var next_caption := "TROCAR" if weapon.length()>6 else "TROCAR "+weapon
	var next_grenade := "GRANADA %d" % count
	if weapon_caption!=next_caption or grenade_caption!=next_grenade:
		weapon_caption = next_caption
		grenade_caption = next_grenade
		queue_redraw()

func _draw_action(r: Rect2,caption: String) -> void:
	draw_rect(r,Color(0.035,0.065,0.06,0.9),true)
	draw_rect(r,Color(0.65,0.79,0.72,0.85),false,2.0)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	draw_string(font,r.position+Vector2((r.size.x-width)*0.5,32),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.92,0.95,0.90))

func reload_rect() -> Rect2:
	return Rect2(Vector2(size.x-260.0,size.y-218.0),Vector2(144.0,54.0))

func set_reload_caption(caption: String) -> void:
	if reload_caption!=caption:
		reload_caption = caption
		queue_redraw()

func interaction_rect() -> Rect2:
	return Rect2(Vector2(size.x*0.5-90.0,size.y-92.0),Vector2(180,58))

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
			if switch_rect().has_point(event.position):
				switch_requested.emit()
				return
			if grenade_rect().has_point(event.position):
				grenade_requested.emit()
				return
			if reload_rect().has_point(event.position):
				reload_requested.emit()
				return
			if interaction_available and interaction_rect().has_point(event.position):
				interact_requested.emit()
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
	_draw_action(switch_rect(),weapon_caption if OS.has_feature("mobile") else "Q  "+weapon_caption)
	_draw_action(grenade_rect(),grenade_caption if OS.has_feature("mobile") else "G  "+grenade_caption)
	var reload := reload_rect()
	draw_rect(reload,Color(0.035,0.065,0.06,0.9),true)
	draw_rect(reload,Color(0.65,0.79,0.72,0.85),false,2.0)
	var reload_font := ThemeDB.fallback_font
	var text := reload_caption if OS.has_feature("mobile") else "R  "+reload_caption
	var font_size := 13 if text.length()>10 else 18
	var text_width := reload_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(reload_font,reload.position+Vector2((reload.size.x-text_width)*0.5,32),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0.92,0.95,0.90))
	if interaction_available:
		var r := interaction_rect()
		draw_rect(r,Color(0.035,0.065,0.06,0.9),true)
		draw_rect(r,Color(0.65,0.79,0.72,0.85),false,2.0)
		var font := ThemeDB.fallback_font
		var caption := interaction_text if OS.has_feature("mobile") else "E  "+interaction_text
		var caption_size := 19
		while caption_size>12 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x>r.size.x-16.0:
			caption_size -= 1
		var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x
		draw_string(font,r.position+Vector2((r.size.x-width)*0.5,36),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size,Color(0.92,0.95,0.90))
	if not OS.has_feature("mobile") and left_id<0 and right_id<0:
		return
	var radius := stick_radius()
	var left := left_origin if left_id>=0 else Vector2(110,size.y-110)
	var right := right_origin if right_id>=0 else Vector2(size.x-110,size.y-110)
	draw_circle(left,radius,Color(0.03,0.05,0.05,0.34))
	draw_arc(left,radius,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_circle(left+movement*radius,23,Color(0.67,0.76,0.71,0.60))
	draw_circle(right,radius,Color(0.03,0.05,0.05,0.34))
	draw_arc(right,radius,0,TAU,64,Color(0.73,0.82,0.78,0.55),2,true)
	draw_circle(right+aim*radius,23,Color(0.67,0.76,0.71,0.60))
