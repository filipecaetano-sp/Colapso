extends Button
const Atlas = preload("res://systems/ui_atlas.gd")
var custom_art: Texture2D
var custom_art_symbol := ""
const BUTTON_SKIN = preload("res://assets/art/hud/button.png")
const SUPPLY_SKIN = preload("res://assets/art/hud/supply_button.svg")
const AMMO_ICON = preload("res://assets/art/hud/ammo.svg")
const GRENADE_ICON = preload("res://assets/art/hud/grenade.svg")
const CRATE_ICON = preload("res://assets/art/hud/crate.svg")
const MASK_ICON = preload("res://assets/art/hud/mask.svg")
const KNIFE_ICON = preload("res://assets/art/hud/knife.svg")
const TURRET_ICON = preload("res://assets/art/tactical_turret.svg")
# Independent touch ownership, including a third finger while both sticks are active.
var symbol := "action"
var counter := ""
var touch_id := -1
var held := false
var touch_enabled := true
var visual_press := 0.0
var press_pulse := 0.0
var visual_disabled := 0.0
var progress := 0.0
var selected := false
func _process(delta: float) -> void:
	var previous := visual_press
	var old_disabled := visual_disabled
	press_pulse = maxf(0.0,press_pulse-delta)
	visual_press = move_toward(visual_press,1.0 if held or is_pressed() or press_pulse>0.0 else 0.0,delta*12.0)
	visual_disabled = move_toward(visual_disabled,1.0 if disabled else 0.0,delta*9.0)
	if previous!=visual_press or old_disabled!=visual_disabled:
		queue_redraw()
func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_touch()
func reset_touch() -> void:
	touch_id = -1
	held = false
	press_pulse = 0.0
	visual_press = 0.0
	queue_redraw()
func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	button_down.connect(_pulse)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for key in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	add_theme_color_override("font_color",Color.TRANSPARENT)
	add_theme_color_override("font_hover_color",Color.TRANSPARENT)
	add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
	add_theme_color_override("font_disabled_color",Color.TRANSPARENT)
func _pulse() -> void:
	press_pulse = 0.085
	visual_press = maxf(visual_press,0.35)
	queue_redraw()
func _input(event: InputEvent) -> void:
	if not touch_enabled:
		return
	if event is InputEventScreenTouch:
		if (not event.pressed or event.canceled) and event.index==touch_id:
			touch_id = -1
			held = false
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.pressed and not event.canceled and is_visible_in_tree() and _inside(event.position):
			if touch_id<0 and not disabled:
				touch_id = event.index
				held = true
				_pulse()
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
	tint.a = lerpf(1.0,0.38,visual_disabled)
	var scale_factor := 1.0-visual_press*0.085
	draw_set_transform(c*(1.0-scale_factor),0.0,Vector2.ONE*scale_factor)
	var edge := Color("#ff7777") if held or is_pressed() else Color("#d84b4b")
	if disabled:
		edge.a = 0.4
	var opacity := lerpf(0.80+0.20*visual_press,0.38,visual_disabled)
	var supply := symbol in ["buy_ammo","buy_grenade","buy_premium","crates"]
	if custom_art_symbol!=symbol:
		custom_art_symbol = symbol
		var id: String = str({"reload":"hud_reload","grenade":"hud_grenade","knife":"hud_knife","ability":"hud_ability","class_tactical":"","class_support":"","action":"hud_action","crates":"hud_crates","pause":"hud_pause","previous":"hud_previous","next":"hud_next","buy_grenade":"hud_grenade","buy_ammo":"","buy_premium":""}.get(symbol,""))
		custom_art = Atlas.modern(id) if not id.is_empty() else null
	var box := Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2.0)
	if custom_art!=null:
		var scale_ratio := minf(box.size.x/custom_art.get_width(),box.size.y/custom_art.get_height())
		var drawn_size := custom_art.get_size()*scale_ratio
		draw_texture_rect(custom_art,Rect2(c-drawn_size*0.5,drawn_size),false,Color(1,1,1,opacity))
	else:
		draw_texture_rect(SUPPLY_SKIN if supply else BUTTON_SKIN,box,false,Color(1,1,1,opacity))
	if visual_press>0.01 and not disabled:
		draw_arc(c,r-2,0,TAU,40,Color(edge,visual_press),2,true)
	if selected:
		draw_arc(c,r-4,0,TAU,48,Color("#f6cf5a"),2,true)
	if progress>0.0:
		draw_arc(c,r-3,-PI*0.5,-PI*0.5+TAU*clampf(progress,0.0,1.0),48,Color("#b3e7ff"),3,true)
	var s := r*0.54
	if custom_art==null:
		match symbol:
			"reload":
				draw_arc(c,s,0.1,5.5,30,tint,3,true)
				draw_colored_polygon(PackedVector2Array([c+Vector2(s,-s*0.8),c+Vector2(s*1.05,0),c+Vector2(s*0.4,-s*0.35)]),tint)
				for x in [-5,5]:
					draw_line(c+Vector2(x,-5),c+Vector2(x,8),tint,4,true)
			"grenade","buy_grenade","buy_ammo","buy_premium":
				var art := AMMO_ICON if symbol in ["buy_ammo","buy_premium"] else GRENADE_ICON
				draw_texture_rect(art,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,Color("#f7c94d")*tint if symbol=="buy_premium" else tint)
				if supply:
					draw_string(ThemeDB.fallback_font,c+Vector2(-5,-s-2),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#b5f3ff"))
			"turret":
				draw_texture_rect(TURRET_ICON,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,tint)
			"grenade_type":
				draw_texture_rect(GRENADE_ICON,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,tint)
				draw_arc(c,r-4,0.0,TAU,32,Color("#9bdcf4"),1.5,true)
			"knife":
				draw_texture_rect(KNIFE_ICON,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,tint)
			"class_tactical":
				draw_colored_polygon(PackedVector2Array([c+Vector2(2,-s),c+Vector2(-s,3),c+Vector2(-2,3),c+Vector2(-3,s),c+Vector2(s,-4),c+Vector2(3,-4)]),tint)
			"class_support":
				draw_polyline(PackedVector2Array([c+Vector2(0,-s),c+Vector2(s,-s*0.55),c+Vector2(s*0.8,s*0.3),c+Vector2(0,s),c+Vector2(-s*0.8,s*0.3),c+Vector2(-s,-s*0.55),c+Vector2(0,-s)]),tint,3.0,true)
			"ability":
				draw_polyline(PackedVector2Array([c+Vector2(-s,0),c+Vector2(-s*0.55,0),c+Vector2(-s*0.2,-s),c+Vector2(s*0.15,s),c+Vector2(s*0.5,0),c+Vector2(s,0)]),tint,3,true)
			"action","crates":
				draw_texture_rect(MASK_ICON if symbol=="action" else CRATE_ICON,Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2.0),false,tint)
			"pause":
				for y in [-7,0,7]:
					draw_line(c+Vector2(-s,y),c+Vector2(s,y),tint,3,true)
			"previous","next":
				var sign_x := -1.0 if symbol=="previous" else 1.0
				draw_polyline(PackedVector2Array([c+Vector2(-sign_x*s*0.4,-s*0.7),c+Vector2(sign_x*s*0.45,0),c+Vector2(-sign_x*s*0.4,s*0.7)]),tint,5,true)
	if custom_art!=null and supply and symbol!="crates":
		draw_string(ThemeDB.fallback_font,c+Vector2(-5,-s-2),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#f7cf88"))
	if counter!="":
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(counter,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		var badge_radius := maxf(11.0,width*0.5+4.0)
		var at := Vector2(clampf(c.x+r*0.45,badge_radius,size.x-badge_radius),clampf(c.y+r*0.62,badge_radius,size.y-badge_radius))
		draw_circle(at,badge_radius,Color("#201215"))
		draw_string(font,at+Vector2(-width*0.5,5),counter,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_set_transform(Vector2.ZERO)
