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
const FX_KEYS := ["smoke","blood","metal","wood","concrete","casing"]
var graphics_tier := 3
var impact_marks: Array[Dictionary] = []
var smoke_clouds: Array[Dictionary] = []
var casings: Array[Dictionary] = []
var effect_textures: Dictionary = {}

func _ready() -> void:
	for key in FX_KEYS:
		var path := "res://assets/art/generated/combat_fx_%s.png" % key
		if ResourceLoader.exists(path):
			var texture = load(path)
			if texture is Texture2D:
				effect_textures[key] = texture

func _budget(kind: String) -> int:
	var tier := clampi(graphics_tier,0,3)
	match kind:
		"smoke": return [8,16,28,40][tier]
		"marks": return [20,48,80,128][tier]
		_: return [8,20,40,64][tier]

func _smoke(at: Vector2,direction: Vector2,count: int,large: bool=false) -> void:
	for i in range(count):
		if smoke_clouds.size()>=_budget("smoke"):
			smoke_clouds.pop_front()
		var life := randf_range(0.85,1.35) if large else randf_range(0.3,0.55)
		smoke_clouds.append({"at":at+Vector2.from_angle(randf()*TAU)*randf_range(0.0,10.0),"v":direction*randf_range(15.0,35.0)+Vector2.from_angle(randf()*TAU)*randf_range(6.0,20.0),"time":life,"life":life,"size":randf_range(28.0,47.0) if large else randf_range(12.0,19.0),"angle":randf()*TAU})
	queue_redraw()

func impact(at: Vector2,direction: Vector2,material: String) -> void:
	var kind := material if material in ["metal","wood","concrete"] else "concrete"
	if impact_marks.size()>=_budget("marks"):
		impact_marks.pop_front()
	impact_marks.append({"at":at,"kind":kind,"angle":direction.angle(),"size":randf_range(11.0,19.0)})
	match kind:
		"metal": sparks(at,direction)
		"wood": emit(at,direction,7,Color("#967750"),125.0,0.32)
		_: emit(at,direction,6,Color("#a1a79f"),105.0,0.28)
	if kind!="metal":
		_smoke(at,direction,1)
	queue_redraw()

var fragments: Array[Dictionary] = []

func shatter(at: Vector2,material: String,extent: Vector2,force: Vector2=Vector2.ZERO) -> void:
	var tint := Color("#937a55") if material=="wood" else (Color("#9da39b") if material=="concrete" else Color("#7b8b8e"))
	var count := 12 if material=="wood" else 10
	for i in range(count):
		if fragments.size()>=MAX_FRAGMENTS:
			fragments.pop_front()
		var direction := Vector2.from_angle(TAU*float(i)/float(count)+randf_range(-0.18,0.18))
		var start := at+direction*extent*0.18
		var distance := randf_range(18.0,45.0)+minf(18.0,force.length()*0.025)
		var target := start+direction*distance
		# One ray per fragment at creation; no body or per-frame collision.
		var ray := PhysicsRayQueryParameters2D.create(start,target,1)
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			target = hit["position"]-direction*2.0
		var life := randf_range(0.35,0.65)
		fragments.append({"start":start,"end":target,"time":life,"life":life,"spin":randf_range(-4.0,4.0),"size":Vector2(randf_range(6,14),randf_range(3,6)) if material=="wood" else Vector2(randf_range(4,9),randf_range(4,8)),"color":tint})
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
func casing(at: Vector2,direction: Vector2) -> void:
	if casings.size()>=_budget("casings"):
		casings.pop_front()
	casings.append({"at":at,"v":direction.normalized()*randf_range(70.0,120.0),"angle":randf()*TAU,"time":0.42})
	queue_redraw()
func muzzle_smoke(at: Vector2,direction: Vector2,weapon: int) -> void:
	_smoke(at,direction,3 if weapon==2 else 1)

func trace(a: Vector2,b: Vector2,width: float=1.8) -> void:
	if a.distance_squared_to(b)<1.0:
		return
	if traces.size()>=MAX_TRACES:
		traces.pop_front()
	traces.append({"a":a,"b":b,"time":0.075,"width":clampf(width,0.8,3.0)})
	queue_redraw()
func blood(at: Vector2,lethal: bool,force: Vector2=Vector2.ZERO) -> void:
	var direction := force.normalized()
	emit(at,direction,12 if lethal else 5,Color(0.45,0.07,0.045),150.0,0.32)
	for i in range(5 if lethal else 2):
		if stains.size()>=MAX_STAINS:
			stains.pop_front()
		stains.append({"at":at+direction*randf_range(0,18)+Vector2.from_angle(randf()*TAU)*randf_range(3,22),"radius":randf_range(3,12 if lethal else 6)})
	queue_redraw()
func blast(at: Vector2) -> void:
	if blasts.size()>=12:
		blasts.pop_front()
	blasts.append({"at":at,"time":0.55})
	if scorch.size()>=MAX_SCORCH:
		scorch.pop_front()
	scorch.append(at)
	emit(at,Vector2.ZERO,24,Color(0.92,0.46,0.16),260.0,0.40)
	_smoke(at,Vector2.ZERO,5,true)
	queue_redraw()
func advance(delta: float) -> void:
	if particles.is_empty() and traces.is_empty() and blasts.is_empty() and fragments.is_empty() and smoke_clouds.is_empty() and not _casings_moving():
		return
	for i in range(smoke_clouds.size()-1,-1,-1):
		var cloud: Dictionary = smoke_clouds[i]
		cloud["time"] -= delta
		if float(cloud["time"])<=0.0:
			smoke_clouds.remove_at(i)
		else:
			cloud["at"] += cloud["v"]*delta
			cloud["v"] *= maxf(0.0,1.0-delta*1.2)
	for shell in casings:
		if float(shell["time"])>0.0:
			shell["at"] += shell["v"]*minf(delta,float(shell["time"]))
			shell["time"] = maxf(0.0,float(shell["time"])-delta)
			shell["v"] *= maxf(0.0,1.0-delta*5.0)
			shell["angle"] += delta*8.0
	for i in range(fragments.size()-1,-1,-1):
		fragments[i]["time"] -= delta
		if float(fragments[i]["time"])<=0.0:
			fragments.remove_at(i)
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
func _casings_moving() -> bool:
	for shell in casings:
		if float(shell["time"])>0.0:
			return true
	return false

func _draw() -> void:
	for mark in impact_marks:
		if effect_textures.has(mark["kind"]):
			var size := float(mark["size"])
			draw_set_transform(mark["at"],float(mark["angle"]))
			draw_texture_rect(effect_textures[mark["kind"]],Rect2(-size*0.5,-size*0.5,size,size),false,Color(1,1,1,0.8))
	draw_set_transform(Vector2.ZERO)
	for shell in casings:
		if effect_textures.has("casing"):
			draw_set_transform(shell["at"],float(shell["angle"]))
			draw_texture_rect(effect_textures["casing"],Rect2(-5,-5,10,10),false)
	draw_set_transform(Vector2.ZERO)
	for at in scorch:
		draw_texture_rect(SCORCH,Rect2(at-Vector2(65,65),Vector2(130,130)),false)
	for s in stains:
		if effect_textures.has("blood"):
			var radius := float(s["radius"])*1.7
			draw_texture_rect(effect_textures["blood"],Rect2(s["at"]-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false,Color(1,1,1,0.82))
		else:
			draw_circle(s["at"],s["radius"],Color(0.32,0.055,0.045,0.65))
	for t in traces:
		var alpha := clampf(float(t["time"])/0.075,0.0,1.0)
		var width := float(t["width"])
		draw_line(t["a"],t["b"],Color(0.95,0.58,0.22,alpha*0.22),width+2.0,true)
		draw_line(t["a"],t["b"],Color(1,0.89,0.63,alpha*0.8),width,true)
	for b in blasts:
		var phase: float = 1.0-float(b["time"])/0.55
		var at: Vector2 = b["at"]
		var radius := 32.0+phase*120.0
		var core := 26.0+phase*65.0
		draw_texture_rect(BLAST_CORE,Rect2(at-Vector2.ONE*core,Vector2.ONE*core*2.0),false,Color(1,1,1,pow(1.0-phase,2.0)))
		draw_arc(at,radius,0,TAU,48,Color(0.97,0.71,0.27,(1.0-phase)*0.65),2.0,true)
	for fragment in fragments:
		var progress := 1.0-clampf(float(fragment["time"])/float(fragment["life"]),0.0,1.0)
		var at: Vector2 = fragment["start"].lerp(fragment["end"],1.0-pow(1.0-progress,2.0))
		var height := sin(progress*PI)*15.0
		var tint: Color = fragment["color"]
		var dims: Vector2 = fragment["size"]
		draw_ellipse_shadow(at,dims)
		draw_set_transform(at-Vector2(0,height),float(fragment["spin"])*progress)
		draw_rect(Rect2(-dims*0.5,dims),Color(0.12,0.14,0.13,0.9))
		draw_rect(Rect2(-dims*0.5+Vector2.ONE,dims-Vector2.ONE*2.0),tint)
		draw_set_transform(Vector2.ZERO)
	for cloud in smoke_clouds:
		var phase := 1.0-clampf(float(cloud["time"])/float(cloud["life"]),0.0,1.0)
		var size := float(cloud["size"])*(1.0+phase*1.7)
		if effect_textures.has("smoke"):
			draw_set_transform(cloud["at"],float(cloud["angle"])+phase*0.5)
			draw_texture_rect(effect_textures["smoke"],Rect2(-size,-size,size*2.0,size*2.0),false,Color(0.66,0.68,0.65,(1.0-phase)*0.65))
		draw_set_transform(Vector2.ZERO)
	for p in particles:
		var tint: Color = p["color"]
		tint.a *= clampf(float(p["time"])/float(p["life"]),0.0,1.0)
		if p["v"].length_squared()>12000.0 and tint.r>0.85 and tint.g>0.4:
			draw_line(p["at"],p["at"]-p["v"]*0.025,tint,1.6,true)
		else:
			draw_circle(p["at"],p["size"],tint)

func draw_ellipse_shadow(at: Vector2,dims: Vector2) -> void:
	draw_texture_rect(SCORCH,Rect2(at-Vector2(dims.x,5),Vector2(dims.x*2.0,10)),false,Color(1,1,1,0.65))
