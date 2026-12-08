extends Node2D
const MIST = preload("res://assets/art/environment_mist.svg")
const PUDDLE = preload("res://assets/art/environment_puddle.svg")
const MAX_PUDDLES := 96
const MAX_BANKS := 36
const MAX_DETAILS := 80
const PUDDLE_BUDGET := [10,18,26,36]
const FOG_BUDGET := [2,4,6,9]
var puddles: Array[Dictionary] = []
var banks: Array[Dictionary] = []
var details: Array[Dictionary] = []
var nearby_puddles: Array[Dictionary] = []
var nearby_banks: Array[Dictionary] = []
var nearby_details: Array[Dictionary] = []
var reflection_sources: Array[Dictionary] = []
var wetness := 0.0
var fog := 0.0
var clock := 0.0
var refresh_left := 0.0
var quality := 3
var viewer := Vector2.ZERO
var drift := Vector2.ZERO

static func update_wetness(current: float,rain: float,delta: float) -> float:
	return move_toward(clampf(current,0.0,1.0),clampf(rain*1.4,0.0,1.0),maxf(delta,0.0)*(0.055 if rain>current else 0.008))

func _outdoor_patch(level,at: Vector2,extent: Vector2) -> bool:
	for corner in [Vector2.ZERO,extent*Vector2(-0.5,-0.5),extent*Vector2(0.5,-0.5),extent*Vector2(-0.5,0.5),extent*0.5]:
		var point: Vector2 = at+corner
		if not level.spawn_cell_clear(point) or level.is_inside(point):
			return false
	return true

func configure(level,seed_value: int,initial_rain: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+17080
	wetness = clampf(initial_rain*0.8,0.0,1.0)
	for y in range(145,level.HEIGHT-120,180):
		for xx in range(135,level.WIDTH-120,200):
			var at := Vector2(xx,y)+Vector2(rng.randf_range(-55,55),rng.randf_range(-50,50))
			var dims := Vector2(rng.randf_range(58,110),rng.randf_range(24,45))
			if puddles.size()<MAX_PUDDLES and rng.randf()<0.48 and _outdoor_patch(level,at,dims):
				puddles.append({"at":at,"dims":dims,"phase":rng.randf()*TAU})
			if banks.size()<MAX_BANKS and rng.randf()<0.15 and _outdoor_patch(level,at,Vector2(110,65)):
				banks.append({"at":at,"dims":Vector2(rng.randf_range(180,310),rng.randf_range(90,150)),"phase":rng.randf()*TAU})
			if details.size()<MAX_DETAILS and rng.randf()<0.34 and _outdoor_patch(level,at,Vector2(42,24)):
				details.append({"at":at,"kind":rng.randi_range(0,2),"phase":rng.randf()*TAU})
	queue_redraw()

func _nearby(items: Array[Dictionary],at: Vector2,limit: int) -> Array[Dictionary]:
	var ranked: Array[Dictionary] = []
	for item in items:
		var point: Vector2 = item["at"]
		if point.distance_squared_to(at)<1000.0*1000.0:
			ranked.append(item)
	ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return at.distance_squared_to(a["at"])<at.distance_squared_to(b["at"]))
	var result: Array[Dictionary] = []
	result.assign(ranked.slice(0,mini(limit,ranked.size())))
	return result

func advance(delta: float,at: Vector2,inside: bool,rain: float,wind: Vector2,period: int,quality_value: int,sources: Array[Dictionary]) -> void:
	viewer = at
	quality = clampi(quality_value,0,3)
	wetness = update_wetness(wetness,rain,delta)
	var wanted_fog := clampf(0.10+rain*0.48+(0.18 if period==2 else 0.0),0.0,0.72)
	fog = move_toward(fog,wanted_fog,maxf(delta,0.0)*0.25)
	clock = fposmod(clock+delta,240.0)
	drift += wind*delta*5.0
	drift = drift.limit_length(48.0)
	refresh_left -= delta
	if refresh_left<=0.0:
		refresh_left = 0.20
		nearby_puddles = _nearby(puddles,at,PUDDLE_BUDGET[quality])
		nearby_banks = _nearby(banks,at,FOG_BUDGET[quality])
		nearby_details = _nearby(details,at,36)
		reflection_sources = sources.duplicate()
	# Wet surfaces remain outdoors even when the viewer enters a room.
	if inside:
		fog = minf(fog,0.35)
	queue_redraw()

func _draw() -> void:
	for item in nearby_details:
		var at: Vector2 = item["at"]
		match int(item["kind"]):
			0:
				draw_rect(Rect2(at-Vector2(18,8),Vector2(36,16)),Color(0.10,0.13,0.14,0.72))
				for i in range(6):
					draw_line(at+Vector2(-15+i*6,-6),at+Vector2(-15+i*6,6),Color(0.38,0.43,0.42,0.60),2.0)
			1:
				draw_polyline(PackedVector2Array([at-Vector2(18,6),at-Vector2(4,2),at+Vector2(2,7),at+Vector2(18,3)]),Color(0.11,0.13,0.14,0.42),1.4,true)
			_:
				draw_circle(at,7.0,Color(0.12,0.17,0.15,0.25))
	if wetness>0.02:
		for item in nearby_puddles:
			var at: Vector2 = item["at"]
			var dims: Vector2 = item["dims"]
			draw_texture_rect(PUDDLE,Rect2(at-dims*0.5,dims),false,Color(0.82,0.94,1.0,wetness*0.80))
			# Approximate specular reflections from nearby fixed sources.
			var strongest := 0.0
			var tint := Color(0.68,0.79,0.88)
			for source in reflection_sources:
				var point: Vector2 = source["at"]
				var strength := 1.0-clampf(point.distance_to(at)/280.0,0.0,1.0)
				if strength>strongest:
					strongest = strength
					tint = Color("#ffd5a0") if str(source["kind"])!="room" else Color("#c0dce5")
			if strongest>0.04:
				tint.a = wetness*strongest*0.36
				for j in range(3):
					var shimmer := sin(clock*3.0+float(item["phase"])+j)*3.0
					draw_line(at+Vector2(-dims.x*0.22+shimmer,-5+j*5),at+Vector2(dims.x*0.22,-5+j*5),tint,1.8,true)
			if quality>=1:
				var ripple := fposmod(clock*0.85+float(item["phase"]),1.0)
				draw_arc(at,2.0+ripple*10.0,0.0,TAU,14,Color(0.72,0.85,0.89,wetness*(1.0-ripple)*0.25),1.0,true)
	for item in nearby_banks:
		var at: Vector2 = item["at"]
		var dims: Vector2 = item["dims"]
		var sway := Vector2(sin(clock*0.17+float(item["phase"]))*20.0,cos(clock*0.12+float(item["phase"]))*9.0)
		draw_texture_rect(MIST,Rect2(at+sway+drift*0.4-dims*0.5,dims),false,Color(0.74,0.83,0.88,fog*0.35))
