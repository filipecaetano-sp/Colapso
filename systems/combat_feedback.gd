extends Control
const Atlas = preload("res://systems/ui_atlas.gd")
var waypoint_art: Texture2D
var player
var camera: Camera2D
var damage_left := 0.0
var hit_left := 0.0
var confirmed_kill := false
var aim_visible := false
var waypoint := Vector2.INF
var active := true
func _ready() -> void:
	waypoint_art = Atlas.modern("marker_flag")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func notify_damage(amount: float) -> void:
	if amount>0.0:
		damage_left = maxf(damage_left,clampf(0.18+amount*0.008,0.18,0.42))
func notify_hit(lethal: bool) -> void:
	confirmed_kill = lethal or (hit_left>0.0 and confirmed_kill)
	hit_left = 0.17 if confirmed_kill else 0.12
func advance(delta: float,aiming: bool,goal: Vector2) -> void:
	damage_left = maxf(0.0,damage_left-delta)
	hit_left = maxf(0.0,hit_left-delta)
	aim_visible = aiming
	waypoint = goal
	queue_redraw()
func _draw() -> void:
	if not active or not is_instance_valid(player) or not is_instance_valid(camera):
		return
	var transform := camera.get_canvas_transform()
	if damage_left>0.0:
		for i in range(5):
			var tint := Color(0.75,0.12,0.10,minf(0.55,damage_left*1.4)*(1.0-float(i)/5.0)*0.46)
			draw_rect(Rect2(i*9.0,0,9,size.y),tint)
			draw_rect(Rect2(size.x-(i+1)*9.0,0,9,size.y),tint)
			draw_rect(Rect2(0,i*5.0,size.x,5),tint)
			draw_rect(Rect2(0,size.y-(i+1)*5.0,size.x,5),tint)
	if aim_visible or hit_left>0.0:
		var center: Vector2 = transform*(player.global_position+player.facing*105.0)
		var tint := Color("#ff806d") if hit_left>0.0 and confirmed_kill else (Color("#f5d099") if hit_left>0.0 else Color("#e0e3d7"))
		tint.a = 0.82 if aim_visible else clampf(hit_left/0.12,0.0,1.0)
		for i in range(4):
			var direction := Vector2.from_angle(float(i)*PI/2.0)
			draw_line(center+direction*7.0,center+direction*14.0,tint,1.8,true)
			if hit_left>0.0:
				direction = direction.rotated(PI/4.0)
				draw_line(center+direction*9.0,center+direction*17.0,tint,2.0,true)
	if not waypoint.is_finite():
		return
	var goal: Vector2 = transform*waypoint
	var safe := Rect2(Vector2(28,185),size-Vector2(56,305))
	if safe.size.x<=0.0 or safe.size.y<=0.0:
		return
	var tint := Color("#e0c083")
	if safe.has_point(goal):
		draw_arc(goal,25,0.0,TAU,36,Color(tint,0.7),2.0,true)
		if waypoint_art!=null:
			draw_texture_rect(waypoint_art,Rect2(goal-Vector2(14,54),Vector2(28,28)),false)
	else:
		var direction: Vector2 = (goal-transform*player.global_position).normalized()
		var edge := Vector2(clampf(goal.x,safe.position.x+12,safe.end.x-12),clampf(goal.y,safe.position.y+12,safe.end.y-12))
		var side: Vector2 = direction.orthogonal()
		draw_colored_polygon(PackedVector2Array([edge+direction*10.0,edge-direction*8.0+side*7.0,edge-direction*8.0-side*7.0]),tint)
		var label := "OBJETIVO · %d" % roundi(player.global_position.distance_to(waypoint))
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		var pos := Vector2(clampf(edge.x-width/2.0,24.0,size.x-width-24.0),edge.y+26.0)
		draw_rect(Rect2(pos-Vector2(5,16),Vector2(width+10,21)),Color(0.025,0.035,0.04,0.82))
		draw_string(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
