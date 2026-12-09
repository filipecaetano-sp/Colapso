extends Node2D
# Independent visual RNG: weather and lighting never consume loot/combat rolls.
const DAY := 0
const DUSK := 1
const NIGHT := 2
const MAX_FIXTURES := 140
const MAX_LOCAL_LIGHTS := 8
var rng := RandomNumberGenerator.new()
var period := DAY
var fixtures: Array[Dictionary] = []
var rain_base := 0.0
var rain_goal := 0.0
var rain_now := 0.0
var weather_left := 0.0
var lightning_left := 0.0
var lightning := 0.0
var visual_darkness := 0.0
var street_glow: Node2D
var decoration_view := Rect2()
var decoration_view_active := false
const ROOM_LIGHT_SCALE := 1.85
const ROOM_EDGE_INSET := 10.0
const ROOM_EDGE_OUTSET := 18.0
# Light appearance only: original radial source, native 256x256 pixels.
# Each rectangular room has a fixed light footprint, independent of observer.
var room_light_textures: Dictionary = {}
var room_light_source: Texture2D
var room_light_build_usec := 0
var room_light_unique_textures := 0
var room_light_shared_hits := 0
var fixture_decoration_layer: Node2D
var fixture_decoration_rebuilds := 0
var electrical_rebuilds := 0
var fixed_decoration_reference := false

static func room_light_edge_gain(at: Vector2,room: Rect2) -> float:
	var distance := minf(minf(at.x-room.position.x,room.end.x-at.x),minf(at.y-room.position.y,room.end.y-at.y))
	return smoothstep(-ROOM_EDGE_OUTSET,ROOM_EDGE_INSET,distance)

func prepare_room_light_textures(level,source: Texture2D) -> void:
	room_light_textures.clear()
	room_light_unique_textures = 0
	room_light_shared_hits = 0
	var masks: Dictionary = {}
	room_light_source = source
	var start := Time.get_ticks_usec()
	var original := source.get_image()
	if original==null or original.is_empty():
		return
	if original.is_compressed() and original.decompress()!=OK:
		return
	original.convert(Image.FORMAT_RGBA8)
	var size := original.get_size()
	var raw := original.get_data()
	for item in fixtures:
		if str(item["kind"])!="room" or not level.interiors.has(item["room"]):
			continue
		var room: Rect2 = item["room"]
		var center: Vector2 = item["at"]
		var half := Vector2(size)*ROOM_LIGHT_SCALE*0.5
		var extent := Rect2(center-half,half*2.0)
		if room.grow(-ROOM_EDGE_INSET).encloses(extent):
			continue
		# Edge attenuation is separable for rectangular rooms. Compute
		# each axis only once, and keep every unmasked source byte intact.
		var x_gain := PackedFloat32Array()
		var y_gain := PackedFloat32Array()
		x_gain.resize(size.x)
		y_gain.resize(size.y)
		for x in range(size.x):
			var wx := extent.position.x+(float(x)+0.5)*ROOM_LIGHT_SCALE
			x_gain[x] = smoothstep(-ROOM_EDGE_OUTSET,ROOM_EDGE_INSET,minf(wx-room.position.x,room.end.x-wx))
		for y in range(size.y):
			var wy := extent.position.y+(float(y)+0.5)*ROOM_LIGHT_SCALE
			y_gain[y] = smoothstep(-ROOM_EDGE_OUTSET,ROOM_EDGE_INSET,minf(wy-room.position.y,room.end.y-wy))
		# Exact float bytes, not quantized room dimensions. Identical axis
		# gain arrays imply identical output RGBA for the same source.
		var key := x_gain.to_byte_array().hex_encode()+":"+y_gain.to_byte_array().hex_encode()
		if masks.has(key):
			room_light_textures[item["id"]] = masks[key]
			room_light_shared_hits += 1
			continue
		var data := raw.duplicate()
		for y in range(size.y):
			if y_gain[y]>=1.0:
				for x in range(size.x):
					if x_gain[x]<1.0:
						var i := (y*size.x+x)*4+3
						data[i] = roundi(float(raw[i])*x_gain[x])
			else:
				for x in range(size.x):
					var i := (y*size.x+x)*4+3
					data[i] = roundi(float(raw[i])*minf(x_gain[x],y_gain[y]))
		var image := Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,data)
		var texture := ImageTexture.create_from_image(image)
		masks[key] = texture
		room_light_textures[item["id"]] = texture
		room_light_unique_textures += 1
	room_light_build_usec = Time.get_ticks_usec()-start

func fixture_texture(item: Dictionary,reference: bool) -> Texture2D:
	return room_light_source if reference else room_light_textures.get(item["id"],room_light_source)

func _ready() -> void:
	fixture_decoration_layer = Node2D.new()
	fixture_decoration_layer.name = "FixedFixtureCommands"
	# Electrical indicators were drawn before fixture housings; retain order.
	fixture_decoration_layer.light_mask = light_mask
	fixture_decoration_layer.use_parent_material = true
	fixture_decoration_layer.draw.connect(_draw_fixed_fixtures)
	add_child(fixture_decoration_layer)
	# StreetGlow was added before ready; retain original ordering relative to it.
	if is_instance_valid(street_glow):
		move_child(fixture_decoration_layer,street_glow.get_index())

func _invalidate_fixed_fixtures() -> void:
	if is_instance_valid(fixture_decoration_layer):
		fixture_decoration_layer.queue_redraw()

func set_fixed_decoration_reference(enabled: bool) -> void:
	fixed_decoration_reference = enabled
	if is_instance_valid(fixture_decoration_layer):
		fixture_decoration_layer.visible = not enabled
		fixture_decoration_layer.queue_redraw()
	queue_redraw()

func _draw_fixed_fixtures() -> void:
	fixture_decoration_rebuilds += 1
	_draw_fixture_housings(fixture_decoration_layer)


# The largest decorative footprint is the 96x96 street glow. Keep a
# 320-unit working margin and rebuild only near its inner edge.
func set_render_window(view: Rect2) -> bool:
	if view.size.x<=0.0 or view.size.y<=0.0:
		return false
	if decoration_view_active and decoration_view.grow(-100.0).encloses(view):
		return false
	decoration_view = view.grow(320.0)
	decoration_view_active = true
	_invalidate_fixed_fixtures()
	if is_instance_valid(street_glow):
		street_glow.render_bounds = decoration_view
		street_glow.bounds_active = true
		street_glow.queue_redraw()
	queue_redraw()
	return true

static func decoration_visible(at: Vector2,bounds: Rect2,active: bool) -> bool:
	return not active or bounds.intersects(Rect2(at-Vector2.ONE*48.0,Vector2.ONE*96.0),true)

class StreetGlow extends Node2D:
	const SOFT = preload("res://assets/art/neutral_light.svg")
	var sources: Array[Dictionary] = []
	var darkness := 0.0
	var render_bounds := Rect2()
	var bounds_active := false
	func _ready() -> void:
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = additive
	func _draw() -> void:
		for item in sources:
			if str(item["kind"])=="room":
				continue
			var at: Vector2 = item["at"]
			if bounds_active and not render_bounds.intersects(Rect2(at-Vector2.ONE*48.0,Vector2.ONE*96.0),true):
				continue
			var tint := Color("#ffc37e") if str(item["kind"])=="street" else Color("#ff875f")
			tint.a = 0.10+darkness*0.18
			draw_texture_rect(SOFT,Rect2(at-Vector2.ONE*48.0,Vector2.ONE*96.0),false,tint)
			tint.a = 0.48+darkness*0.42
			draw_circle(at,4.0,tint)

func sync_street_glow() -> void:
	if not is_instance_valid(street_glow):
		street_glow = StreetGlow.new()
		add_child(street_glow)
	street_glow.sources = fixtures
	street_glow.darkness = visual_darkness
	street_glow.render_bounds = decoration_view
	street_glow.bounds_active = decoration_view_active
	street_glow.queue_redraw()
var thunder_delay := -1.0
var thunder_pending := false
var cloud_cover := 0.0
var sun_heading := Vector2(0.62,0.78)
const MAX_ELECTRICAL := 18
var electrical_units: Array[Dictionary] = []
var electrical_events: Array[Vector2] = []
var fixture_circuits := {}
var electrical_clock := 0.0
var electrical_redraw := 0.0

func build_electrical(level) -> void:
	electrical_units.clear()
	electrical_events.clear()
	fixture_circuits.clear()
	for prop in level.props:
		if str(prop["kind"]) not in ["transformer","server","machine"]:
			continue
		if electrical_units.size()>=MAX_ELECTRICAL:
			break
		var rect: Rect2 = prop["rect"]
		electrical_units.append({"at":rect.get_center(),"body":prop["body"],"kind":prop["kind"],"fault":0.0,"cooldown":0.0,"phase":float(electrical_units.size())*2.39})
	for item in fixtures:
		var at: Vector2 = item["at"]
		var best := -1
		var best_distance := 320.0*320.0
		for i in range(electrical_units.size()):
			var unit: Dictionary = electrical_units[i]
			var point: Vector2 = unit["at"]
			var room: Rect2 = item["room"]
			if str(item["kind"])=="room" and not room.has_point(point):
				continue
			if str(item["kind"])!="room" and level.is_inside(point):
				continue
			var distance := at.distance_squared_to(point)
			if distance<best_distance:
				best_distance = distance
				best = i
		if best>=0:
			fixture_circuits[item["id"]] = best
	queue_redraw()

func damage_electrical(body: Object,amount: float) -> bool:
	if amount<=0.0 or not is_instance_valid(body):
		return false
	for unit in electrical_units:
		if unit["body"]!=body:
			continue
		unit["fault"] = clampf(float(unit["fault"])+amount/75.0,0.0,1.0)
		if float(unit["cooldown"])<=0.0:
			unit["cooldown"] = 0.75
			if electrical_events.size()<MAX_ELECTRICAL:
				electrical_events.append(unit["at"])
		queue_redraw()
		return true
	return false

func advance_electrical(delta: float,viewer: Vector2) -> void:
	electrical_clock = fposmod(electrical_clock+delta,240.0)
	electrical_redraw -= delta
	var changed := false
	for unit in electrical_units:
		unit["cooldown"] = maxf(0.0,float(unit["cooldown"])-delta)
		if float(unit["fault"])<=0.0:
			continue
		changed = true
		var old_fault := float(unit["fault"])
		unit["fault"] = move_toward(old_fault,0.0,maxf(0.0,delta)*0.035)
		if old_fault>0.0 and float(unit["fault"])==0.0:
			electrical_redraw = 0.0
		var at: Vector2 = unit["at"]
		if float(unit["fault"])>0.25 and float(unit["cooldown"])<=0.0 and at.distance_squared_to(viewer)<750.0*750.0:
			unit["cooldown"] = 1.4+fposmod(float(unit["phase"])+electrical_clock,1.6)
			if electrical_events.size()<MAX_ELECTRICAL:
				electrical_events.append(at)
	if changed and electrical_redraw<=0.0:
		electrical_redraw = 0.1
		queue_redraw()

func drain_electrical_events() -> Array[Vector2]:
	var events: Array[Vector2] = electrical_events.duplicate()
	electrical_events.clear()
	return events

func circuit_gain(item: Dictionary,clock: float) -> float:
	var index := int(fixture_circuits.get(item["id"],-1))
	if index<0 or index>=electrical_units.size():
		return 1.0
	var unit: Dictionary = electrical_units[index]
	var fault := float(unit["fault"])
	var wave := 0.5+0.5*sin(clock*5.1+float(unit["phase"]))
	return clampf(1.0-fault*(0.30+0.28*wave),0.42,1.0)

static func period_for_roll(roll: float) -> int:
	return DAY if roll<0.45 else (DUSK if roll<0.65 else NIGHT)

func configure(seed_value: int,base_rain: float) -> void:
	rng.seed = seed_value
	set_period(period_for_roll(rng.randf()))
	# Independent visual variation without consuming the established weather sequence.
	sun_heading = Vector2.from_angle(0.55+float(posmod(seed_value,101))*0.014)
	rain_base = clampf(base_rain,0.0,1.0)
	rain_goal = rain_base
	rain_now = rain_base
	cloud_cover = clampf(rain_base*0.65,0.0,1.0)
	thunder_delay = -1.0
	thunder_pending = false
	lightning = 0.0
	weather_left = rng.randf_range(22.0,48.0)
	lightning_left = rng.randf_range(12.0,30.0)

func set_period(value: int) -> void:
	period = clampi(value,DAY,NIGHT)
	visual_darkness = [0.12,0.62,1.0][period]
	_invalidate_fixed_fixtures()
	if is_instance_valid(street_glow):
		sync_street_glow()
	queue_redraw()

func advance_weather(delta: float,_indoors: bool) -> void:
	delta = maxf(0.0,delta)
	weather_left -= delta
	if weather_left<=0.0:
		weather_left = rng.randf_range(24.0,52.0)
		rain_goal = clampf(rain_base+rng.randf_range(-0.20,0.46),maxf(0.0,rain_base-0.20),1.0)
		if rain_base<0.1 and rng.randf()<0.50:
			rain_goal = 0.0
	rain_now = move_toward(rain_now,rain_goal,delta*0.035)
	cloud_cover = move_toward(cloud_cover,clampf(rain_now*0.88,0.0,1.0),delta*0.05)
	if thunder_delay>=0.0:
		thunder_delay -= delta
		if thunder_delay<=0.0:
			thunder_pending = true
			thunder_delay = -1.0
	lightning = move_toward(lightning,0.0,delta*0.75)
	lightning_left -= delta
	if lightning_left<=0.0:
		lightning_left = rng.randf_range(15.0,38.0)
		if rain_now>0.66:
			lightning = 0.16
			thunder_delay = rng.randf_range(1.2,3.6)

func consume_thunder() -> bool:
	var pending := thunder_pending
	thunder_pending = false
	return pending

func ambient_for(outside: Color,interior: Color,indoors: bool,rain: float) -> Color:
	var day_tint := outside if not indoors else interior
	var dusk_tint := (outside*Color(0.73,0.60,0.62)) if not indoors else interior*Color(0.87,0.84,0.87)
	var night_tint := Color(0.25,0.31,0.41).lerp(outside*Color(0.45,0.51,0.60),0.25) if not indoors else interior*Color(0.74,0.79,0.86)
	var result: Color = [day_tint,dusk_tint,night_tint][period]
	if not indoors:
		result = result.lerp(result*Color(0.79,0.87,0.96),clampf(maxf(rain,cloud_cover),0.0,1.0)*0.42)
		result = result.lerp(Color(0.76,0.83,0.94),lightning)
	return result

func projected_shadow() -> Vector2:
	return sun_heading*(18.0 if period==DAY else (33.0 if period==DUSK else 7.0))

func projected_shadow_alpha() -> float:
	return (0.36 if period==DAY else (0.48 if period==DUSK else 0.20))*(1.0-cloud_cover*0.55)

func lamp_energy(indoors: bool) -> float:
	return (0.76 if indoors else 0.24) if period==DAY else ((0.90 if indoors else 0.70) if period==DUSK else (1.02 if indoors else 1.12))

func _add_fixture(at: Vector2,kind: String,room: Rect2=Rect2()) -> void:
	if fixtures.size()>=MAX_FIXTURES:
		return
	for item in fixtures:
		var existing: Vector2 = item["at"]
		if existing.distance_squared_to(at)<72.0*72.0:
			return
	fixtures.append({"at":at,"kind":kind,"room":room,"id":fixtures.size()})

func build_fixtures(level) -> void:
	fixtures.clear()
	# Fixed overhead fixtures are anchored to actual rooms and outdoor
	# walkable cells; their positions never follow the camera.
	for raw in level.interiors:
		var room: Rect2 = raw
		if room.size.x<120.0 or room.size.y<100.0:
			continue
		_add_fixture(room.get_center(),"room",room)
		if room.size.x>440.0:
			_add_fixture(room.get_center()+Vector2(room.size.x*0.25,0),"room",room)
	for facility in level.polygon_facilities:
		var bounds: Rect2 = facility["bounds"]
		_add_fixture(bounds.get_center(),"room",bounds)
	for sector in range(3):
		var origin := float(sector)*1200.0
		for offset in [Vector2(160,425),Vector2(810,845),Vector2(1060,620),Vector2(420,640),Vector2(610,1130),Vector2(220,1850),Vector2(820,2100)]:
			var at: Vector2 = Vector2(origin,0)+offset
			if level.spawn_cell_clear(at) and not level.is_inside(at):
				_add_fixture(at,"emergency" if sector==2 and fixtures.size()%3==0 else "street")
	for yy in range(240,level.HEIGHT-100,300):
		for xx in range(200,level.WIDTH-100,320):
			var at := Vector2(xx,yy)
			if level.spawn_cell_clear(at) and not level.is_inside(at):
				_add_fixture(at,"street")
	sync_street_glow()
	_invalidate_fixed_fixtures()
	queue_redraw()


func nearest_fixtures(at: Vector2,inside: bool,limit: int,previous: Array[Dictionary]=[]) -> Array[Dictionary]:
	var previous_ids := {}
	for item in previous:
		previous_ids[item["id"]] = true
	var ranked: Array[Dictionary] = []
	for item in fixtures:
		var point: Vector2 = item["at"]
		var distance := point.distance_squared_to(at)
		if distance>1050.0*1050.0:
			continue
		var room: Rect2 = item["room"]
		var occupied := inside and room.has_point(at)
		var hysteresis := 42000.0 if previous_ids.has(item["id"]) else 0.0
		if not previous.is_empty() and item["id"]==previous[0]["id"]:
			hysteresis += 18000.0
		var room_penalty := 18000.0 if inside and not occupied else (260000.0 if not inside and str(item["kind"])=="room" else 0.0)
		ranked.append({"item":item,"score":distance-(1000000.0 if occupied else 0.0)-hysteresis+room_penalty})
	ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["score"])<float(b["score"]))
	var result: Array[Dictionary] = []
	for i in range(mini(clampi(limit,0,MAX_LOCAL_LIGHTS),ranked.size())):
		result.append(ranked[i]["item"])
	return result

# Preserve existing slots while keeping the highest priority fixture first.
static func stable_slots(ranked: Array[Dictionary],previous: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if ranked.is_empty():
		return result
	result.append(ranked[0])
	var pending: Array[Dictionary] = []
	pending.assign(ranked.slice(1))
	for i in range(1,ranked.size()):
		var retained := -1
		if i<previous.size():
			for j in range(pending.size()):
				if pending[j]["id"]==previous[i]["id"]:
					retained = j
					break
		result.append(pending.pop_at(retained if retained>=0 else 0))
	return result

func fixture_color(item: Dictionary,theme: Color) -> Color:
	match str(item["kind"]):
		"emergency": return Color("#f59767")
		"room": return theme
		_: return Color("#ffd3a0")

func fixture_energy(item: Dictionary,clock: float) -> float:
	var kind := str(item["kind"])
	var base := (0.57 if kind=="room" else 0.45) if period==DAY else ((0.72 if kind=="room" else 1.05) if period==DUSK else (0.87 if kind=="room" else 1.50))
	var phase := float(item["id"])*1.73
	return maxf(0.05,base+(sin(clock*2.5+phase)*0.065 if kind=="emergency" else 0.0))*circuit_gain(item,clock)

	
func _draw() -> void:
	electrical_rebuilds += 1
	for unit in electrical_units:
		var at: Vector2 = unit["at"]
		if not decoration_visible(at,decoration_view,decoration_view_active):
			continue
		var fault := float(unit["fault"])
		var color := Color("#8ebda2") if fault<0.25 else Color("#e8ad6e")
		draw_rect(Rect2(at+Vector2(-11,-8),Vector2(22,5)),Color(0.07,0.10,0.10,0.86))
		for j in range(3):
			var pulse := 0.60+0.25*sin(electrical_clock*3.0+float(unit["phase"])+j) if fault>0.25 else 0.85
			draw_rect(Rect2(at+Vector2(-9+j*6,-7),Vector2(4,3)),Color(color,pulse))
	if fixed_decoration_reference or not is_instance_valid(fixture_decoration_layer):
		_draw_fixture_housings(self)

func _draw_fixture_housings(target: CanvasItem) -> void:
	for item in fixtures:
		var at: Vector2 = item["at"]
		if not decoration_visible(at,decoration_view,decoration_view_active):
			continue
		var room := str(item["kind"])=="room"
		var tint := Color("#d3e2df") if room else Color("#ffd19a")
		if str(item["kind"])=="emergency":
			tint = Color("#f18c64")
		if room:
			target.draw_rect(Rect2(at-Vector2(14,6),Vector2(28,12)),Color(0.14,0.17,0.18,0.95))
			target.draw_rect(Rect2(at-Vector2(11,3),Vector2(22,6)),tint.lerp(Color(0.33,0.38,0.39),0.32*(1.0-visual_darkness)))
		else:
			target.draw_line(at+Vector2(3,4),at+Vector2(24,18),Color(0.04,0.05,0.06,0.50),5.0,true)
			target.draw_circle(at+Vector2(4,5),12.0,Color(0.05,0.06,0.07,0.50))
			target.draw_circle(at,8.0,Color("#30383a"))
			target.draw_circle(at,5.0,tint.lerp(Color("#827b67"),0.48*(1.0-visual_darkness)))
