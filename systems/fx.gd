extends Node2D
const MAX_TRACES := 96
const MAX_STAINS := 180
const MAX_SCORCH := 24
const BLAST_CORE = preload("res://assets/art/blast_core.svg")
const SCORCH = preload("res://assets/art/scorch.svg")
var scorch: Array[Vector2] = []
var traces: Array[Dictionary] = []
var stains: Array[Dictionary] = []
var blasts: Array[Dictionary] = []
var particles: Array[Dictionary] = []
const MAX_PARTICLES := 220
const MAX_FRAGMENTS := 64
const DEBRIS_GRAVITY := 280.0
const MAX_SETTLED := 80
const MAX_SMOKE := 24
const MAX_CASINGS := 48
const MAX_FIRES := 8
const FIRE_ART = preload("res://assets/art/environment_fire.svg")
var fires: Array[Dictionary] = []
var outdoor_rain := 0.0
var cover: Node2D
var render_bounds := Rect2()
var render_bounds_active := false
# Retain stable ground decals as canvas commands. The child is behind the
# original dynamic draw list, at the same effective z and lighting mask.
var ground_decals: Node2D
var decal_draw_rebuilds := 0
var dynamic_draw_rebuilds := 0
var decal_reference := false
var smoke_ray := PhysicsRayQueryParameters2D.new()

func _ready() -> void:
	ground_decals = Node2D.new()
	ground_decals.name = "PersistentGroundDecals"
	ground_decals.show_behind_parent = true
	ground_decals.light_mask = light_mask
	ground_decals.texture_filter = texture_filter
	ground_decals.use_parent_material = true
	ground_decals.draw.connect(_draw_cached_decals)
	add_child(ground_decals)
	smoke_ray.collision_mask = 1

func _invalidate_decals() -> void:
	if is_instance_valid(ground_decals):
		ground_decals.queue_redraw()

func set_decal_reference(enabled: bool) -> void:
	if decal_reference==enabled:
		return
	decal_reference = enabled
	if is_instance_valid(ground_decals):
		ground_decals.visible = not enabled
		ground_decals.queue_redraw()
	queue_redraw()

func _draw_cached_decals() -> void:
	decal_draw_rebuilds += 1
	_draw_ground_decals(ground_decals)

func _draw_ground_decals(target: CanvasItem) -> void:
	for at in scorch:
		if not effect_visible(at,65.0):
			continue
		target.draw_texture_rect(SCORCH,Rect2(at-Vector2(65,65),Vector2(130,130)),false)
	for s in stains:
		if not effect_visible(s["at"],float(s["radius"])):
			continue
		target.draw_circle(s["at"],s["radius"],Color(0.32,0.055,0.045,0.65))
func set_render_window(view: Rect2) -> void:
	if view.size.x<=0.0 or view.size.y<=0.0:
		return
	if not render_bounds_active or not render_bounds.grow(-70.0).encloses(view):
		render_bounds = view.grow(220.0)
		render_bounds_active = true
		_invalidate_decals()
		queue_redraw()

func effect_visible(at: Vector2,radius: float=0.0) -> bool:
	return not render_bounds_active or render_bounds.grow(maxf(0.0,radius)).has_point(at)

func trace_visible(from: Vector2,to: Vector2) -> bool:
	return not render_bounds_active or render_bounds.intersects(Rect2(from,Vector2.ZERO).expand(to).grow(12.0),true)
const MAX_ARCS := 12
const MAX_IMPACT_MARKS := 96
var arcs: Array[Dictionary] = []
var impact_marks: Array[Dictionary] = []

func air_at(at: Vector2) -> Vector2:
	return Vector2.ZERO if is_instance_valid(cover) and cover.covered(at) else airflow

func electrical_arc(at: Vector2) -> void:
	if arcs.size()>=MAX_ARCS:
		arcs.pop_front()
	arcs.append({"at":at,"time":0.20,"phase":float(arcs.size())*1.73})
	emit(at,Vector2.ZERO,8,Color(0.67,0.86,1.0),135.0,0.22)
	queue_redraw()

func material_impact(at: Vector2,direction: Vector2,material: String) -> void:
	var tint := Color("#b8a07b") if material=="wood" else (Color("#b4d4df") if material=="glass" else Color("#a6a7a0"))
	if material=="metal":
		sparks(at,direction)
	elif material=="glass":
		emit(at,direction,8,tint,115.0,0.23)
	else:
		emit(at,direction,5,tint,105.0,0.28)
		smoke(at,direction,0.38,10.0)
	if impact_marks.size()>=MAX_IMPACT_MARKS:
		impact_marks.pop_front()
	impact_marks.append({"at":at,"direction":direction.normalized(),"material":material,"time":24.0})
	queue_redraw()

func ignite(at: Vector2,indoors: bool) -> void:
	for fire in fires:
		var point: Vector2 = fire["at"]
		if point.distance_squared_to(at)<48.0*48.0:
			fire["time"] = maxf(float(fire["time"]),8.0)
			return
	if fires.size()>=MAX_FIRES:
		fires.pop_front()
	fires.append({"at":at,"time":8.0,"age":0.0,"smoke_left":0.0,"indoors":indoors})
	queue_redraw()

static func fire_energy(remaining: float,age: float) -> float:
	return clampf(remaining/1.5,0.0,1.0)*(0.58+sin(age*11.0)*0.10+sin(age*19.0)*0.055)
var casings: Array[Dictionary] = []
const MIST_TEXTURE = preload("res://assets/art/environment_mist.svg")
var settled_fragments: Array[Dictionary] = []
var smoke_clouds: Array[Dictionary] = []
var airflow := Vector2.ZERO

func smoke(at: Vector2,heading: Vector2,life: float,radius: float) -> void:
	if smoke_clouds.size()>=MAX_SMOKE:
		smoke_clouds.pop_front()
	smoke_clouds.append({"at":at,"velocity":heading*20.0,"time":life,"life":life,"radius":radius})
	queue_redraw()

static func fragment_height(progress: float,peak: float,bounce: float) -> float:
	var p := clampf(progress,0.0,1.0)
	if p<=0.0 or p>=1.0:
		return 0.0
	var safe_peak := maxf(0.0,peak)
	if p<0.70:
		var flight := clampf(p/0.70,0.0,1.0)
		return maxf(0.0,4.0*safe_peak*flight*(1.0-flight))
	var rebound := clampf((p-0.70)/0.30,0.0,1.0)
	return maxf(0.0,4.0*safe_peak*clampf(bounce,0.0,1.0)*rebound*(1.0-rebound))
var fragments: Array[Dictionary] = []

func shatter(at: Vector2,material: String,extent: Vector2,force: Vector2=Vector2.ZERO) -> void:
	var tint := Color("#a3cbd1") if material=="glass" else (Color("#937a55") if material=="wood" else (Color("#9da39b") if material=="concrete" else Color("#7b8b8e")))
	var count := 16 if material=="glass" else (12 if material=="wood" else 10)
	for i in range(count):
		if fragments.size()>=MAX_FRAGMENTS:
			fragments.pop_front()
		var direction := Vector2.from_angle(TAU*float(i)/float(count)+randf_range(-0.18,0.18))
		var wanted_start := at+direction*extent*0.18
		var distance := randf_range(18.0,45.0)+minf(18.0,force.length()*0.025)
		# One bounded ray from the destruction center also covers the
		# initial offset, so shards cannot start beyond a neighboring wall.
		var target := clipped_endpoint(at,wanted_start+direction*distance,2.0)
		var start := at.lerp(wanted_start,clampf(at.distance_to(target)/maxf(0.001,at.distance_to(wanted_start)),0.0,1.0))
		var life := randf_range(0.35,0.65)
		var restitution := 0.30 if material=="metal" else (0.20 if material=="wood" else (0.12 if material=="glass" else 0.10))
		var peak := DEBRIS_GRAVITY*pow(life*0.70,2.0)/8.0+randf_range(4.0,10.0)
		fragments.append({"start":start,"end":target,"time":life,"life":life,"peak":peak,"bounce":restitution,"spin":randf_range(-5.0,5.0),"size":Vector2(randf_range(6,14),randf_range(3,6)) if material=="wood" else Vector2(randf_range(4,9),randf_range(4,8)),"color":tint,"material":material})
	queue_redraw()
func emit(at: Vector2,direction: Vector2,count: int,tint: Color,velocity: float,life: float) -> void:
	for i in range(count):
		if particles.size()>=MAX_PARTICLES:
			particles.pop_front()
		var dir := direction.rotated(randf_range(-0.8,0.8)) if direction.length_squared()>0.01 else Vector2.from_angle(randf()*TAU)
		particles.append({"at":at,"v":dir*randf_range(velocity*0.3,velocity),"time":life,"life":life,"color":tint,"size":randf_range(1.5,4.0)})
	queue_redraw()
func sparks(at: Vector2,direction: Vector2) -> void:
	emit(at,direction,5,Color(0.96,0.74,0.42),210,0.18)
# The returned endpoint cannot lie behind the ray origin, including
# point-blank contact and a ray starting inside geometry.
func clipped_endpoint(from: Vector2,to: Vector2,margin: float=1.5) -> Vector2:
	var motion := to-from
	if motion.length_squared()<0.0001:
		return from
	var ray := PhysicsRayQueryParameters2D.create(from,to,1)
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return to
	var point: Vector2 = hit["position"]
	var along := clampf((point-from).dot(motion.normalized())-maxf(0.0,margin),0.0,motion.length())
	return from+motion.normalized()*along

func casing(at: Vector2,direction: Vector2) -> void:
	if casings.size()>=MAX_CASINGS:
		casings.pop_front()
	var dir := direction.normalized().rotated(randf_range(-0.35,0.35))
	var end := at+dir*randf_range(15.0,32.0)
	end = clipped_endpoint(at,end)
	casings.append({"start":at,"end":end,"age":0.0,"spin":randf_range(-PI,PI)})
	queue_redraw()
func muzzle_smoke(at: Vector2,direction: Vector2,weapon: int) -> void:
	var count := 5 if weapon==2 else 2
	emit(at,direction,count,Color(0.55,0.56,0.53,0.35),42.0,0.23)
	smoke(at,direction,0.65,15.0)

func trace(a: Vector2,b: Vector2,width: float=1.8,tint: Color=Color(1,0.89,0.63)) -> void:
	if a.distance_squared_to(b)<1.0:
		return
	if traces.size()>=MAX_TRACES:
		traces.pop_front()
	traces.append({"a":a,"b":b,"time":0.075,"width":clampf(width,0.8,3.0),"tint":tint})
	queue_redraw()
func blood(at: Vector2,lethal: bool,force: Vector2=Vector2.ZERO) -> void:
	var direction := force.normalized()
	emit(at,direction,12 if lethal else 5,Color(0.45,0.07,0.045),150.0,0.32)
	for i in range(5 if lethal else 2):
		if stains.size()>=MAX_STAINS:
			stains.pop_front()
		stains.append({"at":at+direction*randf_range(0,18)+Vector2.from_angle(randf()*TAU)*randf_range(3,22),"radius":randf_range(3,12 if lethal else 6)})
	_invalidate_decals()
	queue_redraw()
func blast(at: Vector2) -> void:
	if blasts.size()>=12:
		blasts.pop_front()
	blasts.append({"at":at,"time":0.55})
	if scorch.size()>=MAX_SCORCH:
		scorch.pop_front()
	scorch.append(at)
	_invalidate_decals()
	emit(at,Vector2.ZERO,24,Color(0.92,0.46,0.16),260.0,0.40)
	emit(at,Vector2.ZERO,16,Color(0.30,0.32,0.29,0.7),90.0,0.8)
	smoke(at,Vector2.ZERO,2.6,56.0)
	queue_redraw()
func advance(delta: float) -> void:
	if delta<=0.0:
		return
	if particles.is_empty() and traces.is_empty() and blasts.is_empty() and fragments.is_empty() and smoke_clouds.is_empty() and settled_fragments.is_empty() and casings.is_empty() and fires.is_empty() and arcs.is_empty() and impact_marks.is_empty():
		return
	for i in range(impact_marks.size()-1,-1,-1):
		impact_marks[i]["time"] -= delta
		if float(impact_marks[i]["time"])<=0.0:
			impact_marks.remove_at(i)
	for i in range(arcs.size()-1,-1,-1):
		arcs[i]["time"] -= delta
		if float(arcs[i]["time"])<=0.0:
			arcs.remove_at(i)
	for i in range(fires.size()-1,-1,-1):
		var fire: Dictionary = fires[i]
		fire["age"] += delta
		fire["time"] -= delta*(1.0 if bool(fire["indoors"]) else 1.0+clampf(outdoor_rain,0.0,1.0)*1.6)
		fire["smoke_left"] -= delta
		if float(fire["time"])<=0.0:
			fires.remove_at(i)
		elif float(fire["smoke_left"])<=0.0:
			fire["smoke_left"] = 0.55
			smoke(fire["at"],Vector2.UP,1.8,32.0)
	for i in range(casings.size()-1,-1,-1):
		casings[i]["age"] += delta
		if float(casings[i]["age"])>=12.0:
			casings.remove_at(i)
	for i in range(fragments.size()-1,-1,-1):
		fragments[i]["time"] -= delta
		if float(fragments[i]["time"])<=0.0:
			var fragment: Dictionary = fragments[i]
			if settled_fragments.size()>=MAX_SETTLED:
				settled_fragments.pop_front()
			settled_fragments.append({"at":fragment["end"],"size":fragment["size"],"color":fragment["color"],"angle":fragment["spin"],"material":fragment.get("material",""),"time":12.0})
			fragments.remove_at(i)
	for i in range(settled_fragments.size()-1,-1,-1):
		settled_fragments[i]["time"] -= delta
		if float(settled_fragments[i]["time"])<=0.0:
			settled_fragments.remove_at(i)
	for i in range(smoke_clouds.size()-1,-1,-1):
		var cloud: Dictionary = smoke_clouds[i]
		cloud["time"] -= delta
		if float(cloud["time"])<=0.0:
			smoke_clouds.remove_at(i)
		else:
			var at: Vector2 = cloud["at"]
			var movement: Vector2 = (cloud["velocity"]+air_at(at))*delta
			if movement.length_squared()>0.01:
				smoke_ray.from = at
				smoke_ray.to = at+movement
				if get_world_2d().direct_space_state.intersect_ray(smoke_ray).is_empty():
					cloud["at"] = at+movement
	for i in range(particles.size()-1,-1,-1):
		var p: Dictionary = particles[i]
		p["time"] -= delta
		if float(p["time"])<=0.0:
			particles.remove_at(i)
		else:
			p["at"] += p["v"]*delta
			p["v"] *= maxf(0.0,1.0-delta*4.0)
	for array in [traces,blasts]:
		for i in range(array.size()-1,-1,-1):
			array[i]["time"] -= delta
			if float(array[i]["time"])<=0:
				array.remove_at(i)
	queue_redraw()
func _draw() -> void:
	dynamic_draw_rebuilds += 1
	if decal_reference or not is_instance_valid(ground_decals):
		_draw_ground_decals(self)
	for t in traces:
		if not trace_visible(t["a"],t["b"]):
			continue
		var alpha := clampf(float(t["time"])/0.075,0.0,1.0)
		var width := float(t["width"])
		var tint: Color = t.get("tint",Color(1,0.89,0.63))
		var halo := Color(0.95,0.58,0.22) if tint==Color(1,0.89,0.63) else tint.darkened(0.20)
		draw_line(t["a"],t["b"],Color(halo,alpha*0.22),width+2.0,true)
		draw_line(t["a"],t["b"],Color(tint,alpha*0.8),width,true)
	for b in blasts:
		var phase: float = 1.0-float(b["time"])/0.55
		var at: Vector2 = b["at"]
		var radius := 32.0+phase*120.0
		if not effect_visible(at,155.0):
			continue
		var core := 26.0+phase*65.0
		draw_texture_rect(BLAST_CORE,Rect2(at-Vector2.ONE*core,Vector2.ONE*core*2.0),false,Color(1,1,1,pow(1.0-phase,2.0)))
		draw_arc(at,radius,0,TAU,48,Color(0.97,0.71,0.27,(1.0-phase)*0.65),2.0,true)
	for mark in impact_marks:
		var at: Vector2 = mark["at"]
		if not effect_visible(at,8.0):
			continue
		var side: Vector2 = mark["direction"]
		var material := str(mark["material"])
		if material=="glass":
			continue
		var fade := clampf(float(mark["time"])/3.0,0.0,1.0)
		draw_circle(at,2.1,Color(0.06,0.07,0.07,0.60*fade))
		var tint := Color(0.65,0.67,0.65,0.50) if material=="metal" else Color(0.58,0.52,0.41,0.42)
		tint.a *= fade
		draw_line(at+side.orthogonal()*2.4,at-side.orthogonal()*2.4,tint,0.8,true)
	for arc in arcs:
		var at: Vector2 = arc["at"]
		if not effect_visible(at,22.0):
			continue
		var phase := float(arc["phase"])+float(arc["time"])*30.0
		var points := PackedVector2Array([at-Vector2(13,4),at+Vector2(-5,sin(phase)*8.0),at+Vector2(3,cos(phase)*6.0),at+Vector2(15,-3)])
		var alpha := clampf(float(arc["time"])/0.20,0.0,1.0)
		draw_polyline(points,Color(0.35,0.65,1.0,alpha*0.35),4.0,true)
		draw_polyline(points,Color(0.84,0.94,1.0,alpha),1.2,true)
	for fire in fires:
		var at: Vector2 = fire["at"]
		if not effect_visible(at,45.0):
			continue
		var alpha := clampf(fire_energy(float(fire["time"]),float(fire["age"])),0.0,1.0)
		var size_value := 62.0+sin(float(fire["age"])*8.0)*7.0
		draw_texture_rect(FIRE_ART,Rect2(at-Vector2.ONE*size_value*0.5,Vector2.ONE*size_value),false,Color(1.0,0.86,0.70,alpha))
	for casing_item in casings:
		var age := float(casing_item["age"])
		var progress := clampf(age/0.34,0.0,1.0)
		var at: Vector2 = casing_item["end"] if progress>=1.0 else casing_item["start"].lerp(casing_item["end"],progress*(2.0-progress))
		if not effect_visible(at,15.0):
			continue
		var rise := 0.0 if progress>=1.0 else fragment_height(progress,6.0,0.25)
		var fade := clampf((12.0-age)/2.0,0.0,1.0)
		draw_set_transform(at-Vector2(0,rise),float(casing_item["spin"])+progress*2.0)
		draw_rect(Rect2(-2.5,-1.0,5.0,2.0),Color(0.66,0.48,0.22,fade))
		draw_line(Vector2(-1.8,-0.6),Vector2(1.8,-0.6),Color(0.95,0.77,0.40,fade),0.7)
		draw_set_transform(Vector2.ZERO)
	for piece in settled_fragments:
		if not effect_visible(piece["at"],20.0):
			continue
		var tint: Color = piece["color"]
		tint.a = minf(0.65,float(piece["time"])*0.4)
		var dims: Vector2 = piece["size"]
		draw_set_transform(piece["at"],float(piece["angle"]))
		if str(piece.get("material",""))=="glass":
			draw_colored_polygon(PackedVector2Array([-dims*0.5,Vector2(dims.x*0.5,-dims.y*0.2),Vector2(0,dims.y*0.5)]),tint)
		else:
			draw_rect(Rect2(-dims*0.5,dims),tint)
		draw_set_transform(Vector2.ZERO)
	for cloud in smoke_clouds:
		var ratio := clampf(float(cloud["time"])/float(cloud["life"]),0.0,1.0)
		var radius := float(cloud["radius"])*(1.0+(1.0-ratio)*1.4)
		var at: Vector2 = cloud["at"]
		if not effect_visible(at,radius):
			continue
		draw_texture_rect(MIST_TEXTURE,Rect2(at-Vector2(radius,radius*0.62),Vector2(radius*2.0,radius*1.24)),false,Color(0.55,0.59,0.58,ratio*0.42))
	for fragment in fragments:
		var progress := 1.0-clampf(float(fragment["time"])/float(fragment["life"]),0.0,1.0)
		var at: Vector2 = fragment["start"].lerp(fragment["end"],1.0-pow(1.0-progress,2.0))
		if not effect_visible(at,64.0):
			continue
		var height := fragment_height(progress,float(fragment["peak"]),float(fragment["bounce"]))
		var tint: Color = fragment["color"]
		var dims: Vector2 = fragment["size"]
		draw_ellipse_shadow(at,dims)
		draw_set_transform(at-Vector2(0,height),float(fragment["spin"])*progress)
		if str(fragment.get("material",""))=="glass":
			draw_colored_polygon(PackedVector2Array([-dims*0.5,Vector2(dims.x*0.5,-dims.y*0.2),Vector2(0,dims.y*0.5)]),tint)
		else:
			draw_rect(Rect2(-dims*0.5,dims),Color(0.12,0.14,0.13,0.9))
			draw_rect(Rect2(-dims*0.5+Vector2.ONE,dims-Vector2.ONE*2.0),tint)
		draw_set_transform(Vector2.ZERO)
	for p in particles:
		if not effect_visible(p["at"],float(p["size"])):
			continue
		var tint: Color = p["color"]
		tint.a *= clampf(float(p["time"])/float(p["life"]),0.0,1.0)
		draw_circle(p["at"],p["size"],tint)

func draw_ellipse_shadow(at: Vector2,dims: Vector2) -> void:
	draw_texture_rect(SCORCH,Rect2(at-Vector2(dims.x,5),Vector2(dims.x*2.0,10)),false,Color(1,1,1,0.65))
