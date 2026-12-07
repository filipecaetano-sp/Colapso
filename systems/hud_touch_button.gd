extends Button
const BUTTON_SKIN = preload("res://assets/art/hud/button.png")
const SUPPLY_SKIN = preload("res://assets/art/hud/supply_button.svg")
const AMMO_ICON = preload("res://assets/art/hud/ammo.svg")
const GRENADE_ICON = preload("res://assets/art/hud/grenade.svg")
# Independent touch ownership, including a third finger while both sticks are active.
var symbol := "action"
var counter := ""
var touch_id := -1
var held := false
var touch_enabled := true
func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_touch()
func reset_touch() -> void:
	touch_id = -1
	held = false
	queue_redraw()
func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	for key in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	add_theme_color_override("font_color",Color.TRANSPARENT)
	add_theme_color_override("font_hover_color",Color.TRANSPARENT)
	add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
	add_theme_color_override("font_disabled_color",Color.TRANSPARENT)
func _input(event: InputEvent) -> void:
	if not touch_enabled:
		return
	if event is InputEventScreenTouch:
		if not event.pressed and event.index==touch_id:
			touch_id = -1
			held = false
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.pressed and is_visible_in_tree() and _inside(event.position):
			if touch_id<0 and not disabled:
				touch_id = event.index
				held = true
				pressed.emit()
				queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index==touch_id:
		get_viewport().set_input_as_handled()
func _inside(point: Vector2) -> bool:
	return (get_global_transform_with_canvas().affine_inverse()*point-size*0.5).length()<=minf(size.x,size.y)*0.5
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device==-1:
		accept_event()
func _draw() -> void:
	var c := size*0.5
	var r := minf(size.x,size.y)*0.5-2
	var tint := Color("#ffdddd")
	if disabled:
		tint.a = 0.38
	var edge := Color("#ff7777") if held or is_pressed() else Color("#d84b4b")
	if disabled:
		edge.a = 0.4
	var opacity := 0.38 if disabled else (1.0 if held or is_pressed() else 0.80)
	var supply := symbol in ["buy_ammo","buy_grenade"]
	draw_texture_rect(SUPPLY_SKIN if supply else BUTTON_SKIN,Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2.0),false,Color(1,1,1,opacity))
	if held and not disabled:
		draw_arc(c,r-2,0,TAU,40,edge,2,true)
	var s := r*0.54
	match symbol:
		"reload":
			draw_arc(c,s,0.1,5.5,30,tint,3,true)
			draw_colored_polygon(PackedVector2Array([c+Vector2(s,-s*0.8),c+Vector2(s*1.05,0),c+Vector2(s*0.4,-s*0.35)]),tint)
			for x in [-5,5]:
				draw_line(c+Vector2(x,-5),c+Vector2(x,8),tint,4,true)
		"grenade","buy_grenade","buy_ammo":
			var art := AMMO_ICON if symbol=="buy_ammo" else GRENADE_ICON
			draw_texture_rect(art,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,tint)
			if supply:
				draw_string(ThemeDB.fallback_font,c+Vector2(-5,-s-2),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#b5f3ff"))
		"knife":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-s, s),c+Vector2(-s*0.4,-s*0.1),c+Vector2(s,-s),c+Vector2(s*0.45,s*0.05)]),tint)
			draw_line(c+Vector2(-s*0.9,s*0.35),c+Vector2(-s*0.3,s*0.9),tint,3,true)
		"ability":
			draw_polyline(PackedVector2Array([c+Vector2(-s,0),c+Vector2(-s*0.55,0),c+Vector2(-s*0.2,-s),c+Vector2(s*0.15,s),c+Vector2(s*0.5,0),c+Vector2(s,0)]),tint,3,true)
		"action":
			draw_arc(c,s,0,TAU,28,tint,2,true)
			draw_line(c-Vector2(s,0),c+Vector2(s,0),tint,2,true)
			draw_line(c-Vector2(0,s),c+Vector2(0,s),tint,2,true)
		"pause":
			for y in [-7,0,7]:
				draw_line(c+Vector2(-s,y),c+Vector2(s,y),tint,3,true)
		"previous","next":
			var sign_x := -1.0 if symbol=="previous" else 1.0
			draw_polyline(PackedVector2Array([c+Vector2(-sign_x*s*0.4,-s*0.7),c+Vector2(sign_x*s*0.45,0),c+Vector2(-sign_x*s*0.4,s*0.7)]),tint,5,true)
	if counter!="":
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(counter,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		var at := c+Vector2(r*0.45,r*0.62)
		draw_circle(at,maxf(11,width*0.5+4),Color("#201215"))
		draw_string(font,at+Vector2(-width*0.5,5),counter,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
