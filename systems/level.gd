extends Node2D
const Graphics = preload("res://systems/graphics.gd")
var graphics_tier := 3
const FLOOR = preload("res://assets/art/asphalt.svg")
const CRATE = preload("res://assets/art/crate.svg")
const CAR = preload("res://assets/art/car.svg")
const BARREL = preload("res://assets/art/barrel.svg")
const ROOF = preload("res://assets/art/roof.svg")
const CONCRETE = preload("res://assets/art/concrete.svg")
const GRASS = preload("res://assets/art/grass.svg")
const TILE = preload("res://assets/art/interior_tile.svg")
const FURNITURE = preload("res://assets/art/furniture.svg")
const SHADOW = preload("res://assets/art/contact_shadow.svg")
const CARGO = preload("res://assets/art/cargo_container.svg")
const QUARANTINE = preload("res://assets/art/quarantine_barrier.svg")
const WRECK = preload("res://assets/art/wrecked_van.svg")
const BARRICADE = preload("res://assets/art/barricade.svg")
const DEBRIS_WOOD = preload("res://assets/art/debris_wood.svg")
const DEBRIS_CONCRETE = preload("res://assets/art/debris_concrete.svg")
const MAX_RUBBLE := 64
const GLASS_TEXTURE = preload("res://assets/art/environment_glass.svg")
const MAX_GLASS_PANELS := 14
var glass_panel_count := 0
var ambient_shadow_offset := Vector2(7,10)
var ambient_shadow_alpha := 0.40
const PROP_HP := {"glass":28.0,"crate":50.0,"furniture":50.0,"barrel":32.0,"door":65.0,"barricade":95.0,"barrier":180.0,"push_crate":120.0}
const MATERIALS := {"glass":"glass","crate":"wood","furniture":"wood","door":"wood","barricade":"wood","barrier":"concrete","barrel":"metal","cargo":"metal","wreck":"metal","car":"metal","transformer":"metal","push_crate":"wood","bed":"metal","bench":"metal","rack":"metal","desk":"wood","server":"metal","machine":"metal","sofa":"wood","pallet":"wood"}
var nav_revision := 0
const ROUTE_CACHE_LIMIT := 384
var route_cache := {}
var route_cache_hits := 0
var route_cache_misses := 0
# Real 2D occluders follow the physical body transform, including movable cover.
const SHADOW_RADIUS := 1100.0
const MAX_ACTIVE_OCCLUDERS := 96
var shadow_occluders: Array[LightOccluder2D] = []
var active_occluders := 0
var last_shadow_at := Vector2.INF
var last_shadow_revision := -1
var last_shadow_budget := -1

func _add_shadow_occluder(body: StaticBody2D,extent: Vector2) -> void:
	var half := extent*0.5
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([Vector2(-half.x,-half.y),Vector2(half.x,-half.y),half,Vector2(-half.x,half.y)])
	polygon.closed = true
	var occluder := LightOccluder2D.new()
	occluder.name = "WorldShadow"
	occluder.occluder = polygon
	occluder.occluder_light_mask = 1
	occluder.set_meta("half_extent",half)
	occluder.visible = false
	body.add_child(occluder)
	shadow_occluders.append(occluder)

func _disable_body_shadow(body: Object) -> void:
	if not is_instance_valid(body):
		return
	var occluder := body.get_node_or_null("WorldShadow") as LightOccluder2D
	if is_instance_valid(occluder):
		if occluder.visible:
			active_occluders = maxi(0,active_occluders-1)
		occluder.hide()
		shadow_occluders.erase(occluder)
		last_shadow_revision = -1

func refresh_shadow_occluders(at: Vector2,force: bool=false,tier_override: int=-1) -> void:
	var tier := Graphics.valid(graphics_tier if tier_override<0 else tier_override)
	var budget := int(Graphics.SHADOW_BUDGET[tier])
	if not force and last_shadow_budget==budget and last_shadow_revision==nav_revision and last_shadow_at.distance_squared_to(at)<4096.0:
		return
	last_shadow_at = at
	last_shadow_revision = nav_revision
	last_shadow_budget = budget
	if budget==0:
		for occluder in shadow_occluders:
			if is_instance_valid(occluder):
				occluder.hide()
		active_occluders = 0
		return
	var candidates: Array[Dictionary] = []
	for occluder in shadow_occluders:
		if not is_instance_valid(occluder):
			continue
		var body := occluder.get_parent() as StaticBody2D
		var half: Vector2 = occluder.get_meta("half_extent")
		var local := body.to_local(at)
		var nearest := local.clamp(-half,half)
		var distance := local.distance_squared_to(nearest)
		if distance<=SHADOW_RADIUS*SHADOW_RADIUS and body.collision_layer!=0:
			candidates.append({"node":occluder,"distance":distance})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"])<float(b["distance"]))
	var selected := {}
	for i in range(mini(budget,candidates.size())):
		selected[candidates[i]["node"]] = true
	for occluder in shadow_occluders:
		if is_instance_valid(occluder):
			occluder.visible = selected.has(occluder)
	active_occluders = selected.size()
var rubble_materials: Array[String] = []

static func material_tint(material: String) -> Color:
	match material:
		"wood": return Color("#9e8965")
		"concrete": return Color("#a0a49d")
		"glass": return Color("#a8cbd3")
		_: return Color("#909d9d")

func material_of(body: Object) -> String:
	if damageables.has(body):
		return str(MATERIALS.get(damageables[body]["kind"],"concrete"))
	for item in props:
		if item["body"]==body:
			return str(MATERIALS.get(item["kind"],"concrete"))
	return "concrete"
const CELL := 40
const WIDTH := 3600
const HEIGHT := 2640
const BASE_HEIGHT := 1440
const LARGE_CRATE = preload("res://assets/art/large_supply_crate.svg")
const MEDICAL_BED = preload("res://assets/art/medical_bed.svg")
const WORKBENCH = preload("res://assets/art/workbench.svg")
const STORAGE_RACK = preload("res://assets/art/storage_rack.svg")
const OFFICE_DESK = preload("res://assets/art/office_desk.svg")
const CLUTTER = preload("res://assets/art/floor_clutter.svg")
const Architecture = preload("res://systems/architecture.gd")
const ROOM_PROPS := {"bed":MEDICAL_BED,"bench":WORKBENCH,"rack":STORAGE_RACK,"desk":OFFICE_DESK,"server":preload("res://assets/art/server_rack.svg"),"machine":preload("res://assets/art/industrial_machine.svg"),"sofa":preload("res://assets/art/sofa.svg"),"pallet":preload("res://assets/art/cargo_pallet.svg")}
var architecture_names: Array[String] = []
var architecture_ground: Array[Dictionary] = []
var room_metadata: Dictionary = {}
var shared_openings: Array[Vector2] = []
var annex_light_anchors: Array[Vector2] = []
var layout_seed: int = 0
var annex_rooms: Array[Rect2] = []
var room_clutter: Array[Rect2] = []
var mobile_crates: Dictionary = {}
const PUSH_SPEED := 95.0
const CRATE_DRAG := 150.0
const MAX_CRATE_IMPULSE := 95.0

static func crate_mass(extent: Vector2) -> float:
	return clampf(extent.x*extent.y/8880.0,0.65,2.5)

static func surface_drag(material: String,wet: bool) -> float:
	var dry := 190.0 if material=="concrete" else (125.0 if material=="metal" else 150.0)
	return dry*(0.82 if wet else 1.0)
var crate_impulses: Dictionary = {}
var nav := AStarGrid2D.new()
var authored_operation := false
var campaign_stage := -1
const Campaign = preload("res://systems/campaign.gd")
const Layouts = preload("res://systems/chapter_layouts.gd")
const INDUSTRIAL = preload("res://assets/art/industrial_floor.svg")
const CLINICAL = preload("res://assets/art/clinical_floor.svg")
const TRANSFORMER = preload("res://assets/art/transformer.svg")
var chapter_layout := false
var open_campaign := false
const WorldPlans = preload("res://systems/world_plans.gd")
const ExteriorSites = preload("res://systems/exterior_sites.gd")
var exterior_expansion := false
var exterior_sites: Array[Dictionary] = []
var exterior_rejections: Array[Vector2] = []
var world_plan: Dictionary = {}
var world_entry := Vector2(115,640)
var world_exit := Vector2(3480,640)
var world_sites: Array[Vector2] = []
var world_spawn_points: Array[Vector2] = []

func _build_global_world() -> void:
	world_plan = WorldPlans.plan(campaign_stage)
	world_entry = world_plan["start"]
	world_exit = world_plan["exit"]
	var random := RandomNumberGenerator.new()
	random.seed = layout_seed
	var room_id := 10
	for room in world_plan["rooms"]:
		_build_architecture_room(room,room_id,0,false,random)
		var rect: Rect2 = annex_rooms.back()
		var region := clampi(floori(rect.get_center().x/1200.0),0,2)
		room_metadata[rect]["sector"] = region
		if room_id%2==1:
			weapon_caches.back()["sector"] = region
		room_id += 1
	for index in world_plan["sites"]:
		world_sites.append(annex_rooms[int(index)].get_center())
	for bounds in world_plan["polygons"]:
		var rect: Rect2 = bounds
		_polygon_facility(rect,clampi(floori(rect.get_center().x/1200.0),0,2))
	for raw in world_plan["zones"]:
		var zone: Rect2 = raw
		var crate_rect := Rect2(zone.get_center()-Vector2(60,37),Vector2(120,74))
		_prop(crate_rect,"push_crate")
		mobile_crates[props.back()["body"]]["zone"] = zone
	if exterior_expansion:
		_build_exterior_sites()
	# Real global spawn samples: no repeated fixed regional rows or teleporting.
	for y in range(100,HEIGHT-100,160):
		for x in range(100,WIDTH-100,160):
			var at := Vector2(x,y)
			if spawn_cell_clear(at):
				world_spawn_points.append(at)
	for room in annex_rooms:
		if spawn_cell_clear(room.get_center()):
			world_spawn_points.append(room.get_center())

func _exterior_clear(bounds: Rect2) -> bool:
	# Check every navigation cell in the footprint and a full perimeter.
	# The added props cannot cut a narrow existing corridor.
	var guard := bounds.grow(40.0)
	if not Rect2(80,80,WIDTH-160,HEIGHT-160).encloses(guard):
		return false
	for room in annex_rooms:
		if guard.intersects(room):
			return false
	for facility in polygon_facilities:
		if guard.intersects(facility["bounds"]):
			return false
	for y in range(floori(guard.position.y/CELL),ceili(guard.end.y/CELL)):
		for x in range(floori(guard.position.x/CELL),ceili(guard.end.x/CELL)):
			if not spawn_cell_clear(Vector2((x+0.5)*CELL,(y+0.5)*CELL)):
				return false
	for site in exterior_sites:
		if guard.intersects(Rect2(site["bounds"]).grow(40.0)):
			return false
	return true

func _build_exterior_sites() -> void:
	for at in ExteriorSites.ordered_candidates(campaign_stage,layout_seed+984):
		if exterior_sites.size()>=ExteriorSites.LIMIT:
			break
		var bounds := Rect2(at-ExteriorSites.SIZE*0.5,ExteriorSites.SIZE)
		if not _exterior_clear(bounds):
			exterior_rejections.append(at)
			continue
		if at.distance_to(world_entry)<270.0 or at.distance_to(world_exit)<270.0:
			continue
		var info: Dictionary = ExteriorSites.theme(campaign_stage,exterior_sites.size(),layout_seed).duplicate()
		info["bounds"] = bounds
		info["at"] = at
		info["bodies"] = []
		var placements: Array[Rect2] = ExteriorSites.prop_rects(bounds)
		for i in range(placements.size()):
			_prop(placements[i],str(info["props"][i]))
			info["bodies"].append(props.back()["body"])
		exterior_sites.append(info)

func exploration_zone(at: Vector2) -> String:
	for i in range(exterior_sites.size()):
		if Rect2(exterior_sites[i]["bounds"]).has_point(at):
			return "installation:%d" % i
	# Room identities stay stable across door destruction and repeated
	# crossings. Outside, use coarse cells for corridor/yard encounters.
	for i in range(annex_rooms.size()):
		if annex_rooms[i].has_point(at):
			return "room:%d" % i
	return "area:%d:%d" % [floori(at.x/420.0),floori(at.y/420.0)]

func global_spawn_candidates(at: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point in world_spawn_points:
		var distance := at.distance_squared_to(point)
		if distance>=160.0*160.0 and distance<=1150.0*1150.0 and spawn_cell_clear(point):
			result.append(point)
	# Bounded pathfinding: deterministic sample spread across all candidate cells.
	if result.size()>48:
		var sampled: Array[Vector2] = []
		for i in range(48):
			sampled.append(result[floori(float(i)*result.size()/48.0)])
		return sampled
	return result

# Lower quality changes texel density, not the physical repeat period.
func _surface_repeat_size(tex: Texture2D) -> Vector2:
	var path := tex.resource_path
	if path.contains("/photo_") and (path.ends_with("_low.png") or path.ends_with("_medium.png")):
		return Vector2(2048,2048)
	return tex.get_size()

func _draw_surface(tex: Texture2D,rect: Rect2,tint: Color=Color.WHITE,target: CanvasItem=null) -> void:
	if target==null:
		target = self
	if not render_contains(rect):
		return
	var period := _surface_repeat_size(tex)
	var rendered_texture: Texture2D = lit_surfaces.get(tex,tex) if runtime_materials_enabled else tex
	if period==tex.get_size():
		target.draw_texture_rect(rendered_texture,rect,true,tint)
		return
	var points := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	var uv := PackedVector2Array()
	for point in points:
		uv.append((point-rect.position)/period)
	target.draw_polygon(points,PackedColorArray([tint]),uv,rendered_texture)

# Exact conservative culling of ground-only draw commands. The original
# padded render cache, UV coordinates, geometry and lighting stay unchanged.
static func ground_segment_bounds(a: Vector2,b: Vector2,padding: float) -> Rect2:
	return Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(b.x-a.x),absf(b.y-a.y))).grow(padding)

static func ground_polyline_bounds(points: PackedVector2Array,padding: float) -> Rect2:
	if points.is_empty():
		return Rect2()
	var bounds := Rect2(points[0],Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds.grow(padding)

func _ground_command_visible(rect: Rect2) -> bool:
	ground_commands_considered += 1
	if ground_culling_reference or render_contains(rect):
		ground_commands_submitted += 1
		return true
	return false

func set_ground_culling_reference(enabled: bool) -> void:
	if ground_culling_reference != enabled:
		ground_culling_reference = enabled
		_invalidate_ground()
		queue_redraw()

func _draw_global_ground(target: CanvasItem) -> void:
	ground_commands_considered = 0
	ground_commands_submitted = 0
	var floor_art: Texture2D = environment_materials[world_plan["floor"]]
	if campaign_stage==0:
		# Distinguish urban lots from asphalt streets; preserve other maps.
		floor_art = pavement_texture
	if not ground_partition_lab or target!=ground_layer:
		_draw_surface(floor_art,Rect2(40,40,WIDTH-80,HEIGHT-80),Color(0.78,0.80,0.77) if campaign_stage==0 else Color.WHITE,target)
	# Irregular islands of photographic grass and broken concrete, away from doors,
	# goals and road strips. Ground-only detail does not imply collision.
	for entry in WorldPlans.landscape(campaign_stage):
		var patch_rect: Rect2 = entry[0]
		if not render_contains(patch_rect):
			continue
		var patch_kind := str(entry[1])
		if campaign_stage==0 and patch_kind=="rubble":
			target.draw_texture_rect(preload("res://assets/art/commercial_rubble.svg"),patch_rect.grow(8.0),false)
			continue
		var patch_texture: Texture2D = rubble_texture if patch_kind=="rubble" and is_instance_valid(rubble_texture) else environment_materials["grass" if patch_kind=="grass" else "industrial"]
		var p := patch_rect.position
		var sz := patch_rect.size
		var face := PackedVector2Array([p+sz*Vector2(0.10,0.23),p+sz*Vector2(0.42,0.04),p+sz*Vector2(0.83,0.12),p+sz*Vector2(0.99,0.50),p+sz*Vector2(0.79,0.91),p+sz*Vector2(0.30,0.98),p+sz*Vector2(0.02,0.66)])
		var uv := PackedVector2Array()
		for point in face:
			uv.append(point/_surface_repeat_size(patch_texture))
		target.draw_polygon(face,PackedColorArray([Color(0.69,0.75,0.63,0.85) if patch_kind=="grass" else Color(0.69,0.70,0.66,0.82)]),uv,patch_texture)
	# Photographic surface strips replace flat-color roads. UVs follow the actual
	# length and width of each segment rather than stretching a single image.
	for raw in world_plan["roads"]:
		var points := PackedVector2Array(raw)
		# Cull only whole roads, not individual joins. Conservative padding
		# includes thick antialiased road borders and corner overhangs.
		if points.size()<2 or not _ground_command_visible(ground_polyline_bounds(points,256.0)):
			continue
		if campaign_stage==0:
			target.draw_polyline(points,Color("#777c72"),184.0,true)
			target.draw_polyline(points,Color("#303b38"),162.0,true)
		else:
			target.draw_polyline(points,Color("#39443e"),158.0,true)
		for i in range(points.size()-1):
			var a := points[i]
			var b := points[i+1]
			# The textured strip extends 72 units perpendicular to the road.
			# A 76-unit AABB also covers the filtered edge.
			if not _ground_command_visible(ground_segment_bounds(a,b,76.0)):
				continue
			var n := (b-a).normalized().orthogonal()*72.0
			var face := PackedVector2Array([a+n,b+n,b-n,a-n])
			var uv := PackedVector2Array()
			for point in face:
				uv.append(point/_surface_repeat_size(road_texture))
			target.draw_polygon(face,PackedColorArray([Color("#b6bcb0")]),uv,road_texture)
		if campaign_stage==0:
			for i in range(points.size()-1):
				var a := points[i]
				var b := points[i+1]
				var heading := a.direction_to(b)
				var distance := a.distance_to(b)
				for offset in range(34, floori(distance)-28,72):
					var start := a+heading*float(offset)
					var end := start+heading*30.0
					if _ground_command_visible(ground_segment_bounds(start,end,4.0)):
						target.draw_line(start,end,Color(0.81,0.74,0.48,0.75),3.2,true)
		else:
			target.draw_polyline(points,Color(0.72,0.70,0.55,0.38),2.0,true)
	for raw in world_plan["zones"]:
		var rect: Rect2 = raw
		if not _ground_command_visible(rect.grow(4.0)):
			continue
		target.draw_rect(rect,Color(0.27,0.35,0.30,0.24))
		target.draw_rect(rect,Color("#918968"),false,2.0)
	for site in exterior_sites:
		var bounds: Rect2 = site["bounds"]
		if not _ground_command_visible(bounds.grow(8.0)):
			continue
		var tint: Color = site["tint"]
		_draw_surface(environment_materials[site["floor"]],bounds,Color(0.85,0.87,0.82),target)
		target.draw_rect(bounds,Color(tint,0.65),false,2.0)
		for x in [bounds.position.x+12.0,bounds.end.x-12.0]:
			for y in [bounds.position.y+12.0,bounds.end.y-12.0]:
				target.draw_line(Vector2(x-7,y),Vector2(x+7,y),tint,2.0)
				target.draw_line(Vector2(x,y-7),Vector2(x,y+7),tint,2.0)
		target.draw_string(ThemeDB.fallback_font,bounds.position+Vector2(10,bounds.size.y-12),str(site["name"]),HORIZONTAL_ALIGNMENT_LEFT,bounds.size.x-20,13,tint)
	target.draw_string(ThemeDB.fallback_font,world_entry+Vector2(15,-40),str(world_plan["name"]),HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("#b7c7b7"))
var open_connections: Array[Rect2] = []
var environment_materials: Dictionary = {}
var lit_surfaces: Dictionary = {}
var render_bounds := Rect2()
var render_bounds_active := false
var render_window_updates := 0
var drawn_wall_count := 0
var drawn_prop_count := 0
var ground_layer: Node2D
var ground_draw_rebuilds := 0
var ground_culling_reference := false
var ground_commands_considered := 0
var ground_commands_submitted := 0
var ground_partition_lab := false
var ground_overdraw_lab := false
var ground_overdraw_active := false
var ground_overdraw_saved_area := 0.0
var ground_opacity_cache: Dictionary = {}
var ground_partition_layer: Node2D
var ground_partition_tiles: Array[Node2D] = []
const GROUND_TILE_SIZE := 384

func _install_ground_cache() -> void:
	ground_layer = Node2D.new()
	ground_layer.name = "StaticGroundCommands"
	ground_layer.show_behind_parent = true
	ground_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground_layer.draw.connect(_draw_cached_ground)
	add_child(ground_layer)

func _draw_cached_ground() -> void:
	ground_draw_rebuilds += 1
	ground_overdraw_active = false
	ground_overdraw_saved_area = 0.0
	if not ground_partition_lab:
		if ground_overdraw_lab and not world_plan.is_empty() and _ground_floor_is_opaque():
			# Retain a two-world-unit overlap at the border to avoid raster
			# edge gaps. Preserve UV phase, material and original draw order.
			var source := Rect2(0,0,WIDTH,HEIGHT)
			var cover := Rect2(40,40,WIDTH-80,HEIGHT-80).grow(-2.0)
			for part in ground_uncovered_rects(source,cover):
				_draw_partition_surface(ground_layer,Rect2(Vector2.ZERO,Vector2(WIDTH,HEIGHT)),source,road_texture,Color.WHITE,part)
			ground_overdraw_active = true
			ground_overdraw_saved_area = cover.get_area()
		else:
			_draw_surface(road_texture,Rect2(0,0,WIDTH,HEIGHT),Color.WHITE,ground_layer)
	if not world_plan.is_empty():
		_draw_global_ground(ground_layer)

func set_ground_overdraw_lab(enabled: bool) -> void:
	if ground_overdraw_lab!=enabled:
		ground_overdraw_lab = enabled
		_invalidate_ground()

func _ground_floor_is_opaque() -> bool:
	var tex: Texture2D = pavement_texture if campaign_stage==0 else environment_materials[world_plan["floor"]]
	if ground_opacity_cache.has(tex):
		return bool(ground_opacity_cache[tex])
	var image := tex.get_image()
	var opaque := false
	if image!=null and not image.is_empty():
		if not image.is_compressed() or image.decompress()==OK:
			opaque = image.detect_alpha()==Image.ALPHA_NONE
	ground_opacity_cache[tex] = opaque
	return opaque

# Subtract an axis-aligned opaque rectangle without overlapping strips.
static func ground_uncovered_rects(source: Rect2,cover: Rect2) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var cut := source.intersection(cover)
	if not cut.has_area():
		result.append(source)
		return result
	for rect in [Rect2(source.position,Vector2(source.size.x,cut.position.y-source.position.y)),Rect2(Vector2(source.position.x,cut.end.y),Vector2(source.size.x,source.end.y-cut.end.y)),Rect2(Vector2(source.position.x,cut.position.y),Vector2(cut.position.x-source.position.x,cut.size.y)),Rect2(Vector2(cut.end.x,cut.position.y),Vector2(source.end.x-cut.end.x,cut.size.y))]:
		if rect.has_area():
			result.append(rect)
	return result

# Laboratory only: split the two largest lit ground surfaces into
# independent canvas items. Keep UV origin and layer ordering unchanged.
# Original rendering remains the default until A/B image validation.
func set_ground_partition_lab(enabled: bool) -> void:
	if ground_partition_lab==enabled or not is_instance_valid(ground_layer):
		return
	ground_partition_lab = enabled
	if enabled:
		if not is_instance_valid(ground_partition_layer):
			ground_partition_layer = Node2D.new()
			ground_partition_layer.name = "GroundPartitionLab"
			ground_partition_layer.show_behind_parent = true
			ground_partition_layer.use_parent_material = true
			ground_partition_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			ground_layer.add_child(ground_partition_layer)
			for y in range(0,HEIGHT,GROUND_TILE_SIZE):
				for x in range(0,WIDTH,GROUND_TILE_SIZE):
					var bounds := Rect2(x,y,mini(GROUND_TILE_SIZE,WIDTH-x),mini(GROUND_TILE_SIZE,HEIGHT-y))
					var tile := Node2D.new()
					tile.position = bounds.position
					tile.use_parent_material = true
					tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
					tile.set_meta("world_bounds",bounds)
					tile.draw.connect(_draw_ground_partition_tile.bind(tile,bounds))
					ground_partition_layer.add_child(tile)
					ground_partition_tiles.append(tile)
		ground_partition_layer.show()
		_refresh_ground_partition()
	else:
		ground_partition_layer.hide()
	ground_layer.queue_redraw()

func _refresh_ground_partition() -> void:
	if not ground_partition_lab:
		return
	for tile in ground_partition_tiles:
		var bounds: Rect2 = tile.get_meta("world_bounds")
		tile.visible = render_contains(bounds)
		if tile.visible:
			tile.queue_redraw()

static func ground_tile_uv(point: Vector2,origin: Vector2,period: Vector2) -> Vector2:
	return (point-origin)/period

func _draw_partition_surface(tile: Node2D,bounds: Rect2,source: Rect2,tex: Texture2D,tint: Color,clip: Rect2=Rect2()) -> void:
	var part := bounds.intersection(source)
	if clip.has_area():
		part = part.intersection(clip)
	if not part.has_area():
		return
	var period := _surface_repeat_size(tex)
	var rendered_texture: Texture2D = lit_surfaces.get(tex,tex) if runtime_materials_enabled else tex
	var points := PackedVector2Array([part.position,Vector2(part.end.x,part.position.y),part.end,Vector2(part.position.x,part.end.y)])
	var uv := PackedVector2Array()
	for i in range(points.size()):
		uv.append(ground_tile_uv(points[i],source.position,period))
		points[i] -= bounds.position
	tile.draw_polygon(points,PackedColorArray([tint]),uv,rendered_texture)

func _draw_ground_partition_tile(tile: Node2D,bounds: Rect2) -> void:
	_draw_partition_surface(tile,bounds,Rect2(0,0,WIDTH,HEIGHT),road_texture,Color.WHITE)
	if not world_plan.is_empty():
		var floor_art: Texture2D = pavement_texture if campaign_stage==0 else environment_materials[world_plan["floor"]]
		_draw_partition_surface(tile,bounds,Rect2(40,40,WIDTH-80,HEIGHT-80),floor_art,Color(0.78,0.80,0.77) if campaign_stage==0 else Color.WHITE)

func _invalidate_ground() -> void:
	if is_instance_valid(ground_layer):
		ground_layer.queue_redraw()
	_refresh_ground_partition()

# Cache draw commands for a padded camera region. Only rebuild when the
# visible viewport approaches the cache edge, never for every camera tick.
func set_render_window(view: Rect2) -> bool:
	if view.size.x<=0.0 or view.size.y<=0.0:
		return false
	if render_bounds_active and render_bounds.grow(-100.0).encloses(view):
		return false
	render_bounds = view.grow(320.0)
	render_bounds_active = true
	render_window_updates += 1
	_invalidate_ground()
	queue_redraw()
	return true

func render_contains(rect: Rect2,margin: float=0.0) -> bool:
	return not render_bounds_active or render_bounds.intersects(rect.grow(margin),true)
var runtime_materials_enabled := true

func set_runtime_materials(enabled: bool) -> void:
	if runtime_materials_enabled!=enabled:
		runtime_materials_enabled = enabled
		_invalidate_ground()
		queue_redraw()
const WALL_NORMAL = preload("res://assets/art/environment_wall_normal.svg")
const FLOOR_NORMAL = preload("res://assets/art/environment_floor_normal.svg")
const SURFACE_SPECULAR = preload("res://assets/art/environment_surface_specular.svg")

func _prepare_lit_surfaces() -> void:
	lit_surfaces.clear()
	if graphics_tier<2:
		return
	for id in ["wall","industrial","clinical","road"]:
		var diffuse: Texture2D = environment_materials[id]
		var material := CanvasTexture.new()
		material.diffuse_texture = diffuse
		material.normal_texture = FLOOR_NORMAL if id in ["clinical","industrial"] else WALL_NORMAL
		material.specular_texture = SURFACE_SPECULAR
		material.specular_color = Color(0.45,0.49,0.51) if id=="clinical" else Color(0.24,0.27,0.28)
		material.specular_shininess = 0.55 if id=="clinical" else 0.25
		lit_surfaces[diffuse] = material
var photo_material_count := 0
var model_textures: Dictionary = {}
var rubble_texture: Texture2D
var room_art_atlas: Texture2D
# Native HD atlas has alpha only inside authored rectangular rooms.
# Partition into non-overlapping row spans, including a conservative
# four-world-pixel guard for texture filtering. Keep the original texture.
const ROOM_ART_TILE := 128
const ROOM_ART_GUARD := 4.0
var room_art_regions: Array[Rect2] = []
var room_art_full_reference := false
var room_art_draw_area := 0.0
var room_art_draw_regions := 0

static func build_room_art_regions(rooms: Array[Rect2],world_size: Vector2i) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	if rooms.is_empty() or world_size.x<=0 or world_size.y<=0:
		return regions
	for y in range(0,world_size.y,ROOM_ART_TILE):
		var height := mini(ROOM_ART_TILE,world_size.y-y)
		var run_start := -1
		for x in range(0,world_size.x+ROOM_ART_TILE,ROOM_ART_TILE):
			var occupied := false
			var width := mini(ROOM_ART_TILE,world_size.x-x)
			if width>0:
				var tile := Rect2(x,y,width,height)
				for room in rooms:
					if tile.intersects(room.grow(ROOM_ART_GUARD)):
						occupied = true
						break
			if occupied and run_start<0:
				run_start = x
			elif not occupied and run_start>=0:
				regions.append(Rect2(run_start,y,mini(x,world_size.x)-run_start,height))
				run_start = -1
	return regions

func _prepare_room_art_regions() -> void:
	room_art_regions.clear()
	# Low/medium downsampled variants have a different filtering footprint.
	# Keep those unchanged; optimize the exact native atlas only.
	if not is_instance_valid(room_art_atlas) or room_art_atlas.get_size()!=Vector2(WIDTH,HEIGHT) or world_plan.is_empty():
		return
	var rooms: Array[Rect2] = []
	for item in world_plan["rooms"]:
		rooms.append(item["rect"])
	room_art_regions = build_room_art_regions(rooms,Vector2i(WIDTH,HEIGHT))

func set_room_art_reference(enabled: bool) -> void:
	if room_art_full_reference==enabled:
		return
	room_art_full_reference = enabled
	queue_redraw()

func _draw_room_art() -> void:
	room_art_draw_area = 0.0
	room_art_draw_regions = 0
	if not is_instance_valid(room_art_atlas):
		return
	if room_art_full_reference or room_art_regions.is_empty():
		draw_texture_rect(room_art_atlas,Rect2(0,0,WIDTH,HEIGHT),false)
		room_art_draw_area = float(WIDTH)*HEIGHT
		room_art_draw_regions = 1
		return
	for region in room_art_regions:
		if not render_contains(region):
			continue
		# Same source and destination coordinates; do not clamp UVs at
		# internal tile boundaries, so linear filtering can cross seams.
		draw_texture_rect_region(room_art_atlas,region,region,Color.WHITE,false,false)
		room_art_draw_area += region.get_area()
		room_art_draw_regions += 1


func _load_photographic_art() -> void:
	for id in ["industrial","clinical","wall","roof","grass","road","rubble"]:
		var path := Graphics.asset_path("photo_"+str(id),graphics_tier)
		if ResourceLoader.exists(path):
			var image = load(path)
			if image is Texture2D:
				photo_material_count += 1
				if id=="rubble":
					rubble_texture = image
				else:
					environment_materials[id] = image
	for kind in ["push_crate","barrel","rack","crate","desk","sofa","tool_cabinet","transformer","bench","retail_shelf","turbine","relay_panel","car","barrier","maintenance_cart","surgical_table","med_cart","lab_station","containment_pod"]:
		var path := Graphics.asset_path("render_"+str(kind),graphics_tier)
		if ResourceLoader.exists(path):
			var image = load(path)
			if image is Texture2D:
				model_textures[kind] = image
var raster_material_count := 0
var ground_decals: Array[Rect2] = []
const DETAIL_KINDS := ["crate","furniture","barrel","cargo","barrier","wreck","car","transformer","barricade","push_crate","bed","bench","rack","desk","server","machine","sofa","pallet"]
const DECAL_KINDS := ["crack","papers","tracks","grime"]
const MAX_DETAIL_DECALS := 108
const THEME_PROPS := {"tool_cabinet":preload("res://assets/art/tool_cabinet.svg"),"engine_lift":preload("res://assets/art/engine_lift.svg"),"checkout":preload("res://assets/art/checkout.svg"),"retail_shelf":preload("res://assets/art/retail_shelf.svg"),"surgical_table":preload("res://assets/art/surgical_table.svg"),"med_cart":preload("res://assets/art/med_cart.svg"),"relay_panel":preload("res://assets/art/relay_panel.svg"),"turbine":preload("res://assets/art/turbine.svg"),"security_console":preload("res://assets/art/security_console.svg"),"weapon_locker":preload("res://assets/art/weapon_locker.svg"),"lab_station":preload("res://assets/art/lab_station.svg"),"containment_pod":preload("res://assets/art/containment_pod.svg")}
var theme_textures: Dictionary = {}
var theme_raster_count := 0
var prop_textures: Dictionary = {}
var detail_textures: Dictionary = {}
var detailed_sprite_count := 0
var detail_decals: Array[Dictionary] = []
var contact_texture: Texture2D = SHADOW

func _load_prop_detail() -> void:
	for kind in THEME_PROPS:
		var path := "res://assets/art/generated/theme_%s.png" % kind
		theme_textures[kind] = THEME_PROPS[kind]
		if ResourceLoader.exists(path):
			var theme_image = load(path)
			if theme_image is Texture2D:
				theme_textures[kind] = theme_image
				theme_raster_count += 1
	for kind in DETAIL_KINDS:
		for variant in range(2):
			var key := "%s_%d" % [kind,variant]
			var path := "res://assets/art/generated/prop_%s.png" % key
			if ResourceLoader.exists(path):
				var texture = load(path)
				if texture is Texture2D:
					prop_textures[key] = texture
					detailed_sprite_count += 1
	for kind in DECAL_KINDS:
		var path := "res://assets/art/generated/decal_%s.png" % kind
		if ResourceLoader.exists(path):
			var texture = load(path)
			if texture is Texture2D:
				detail_textures[kind] = texture
				detailed_sprite_count += 1
	if ResourceLoader.exists("res://assets/art/generated/prop_contact_shadow.png"):
		var texture = load("res://assets/art/generated/prop_contact_shadow.png")
		if texture is Texture2D:
			contact_texture = texture
			detailed_sprite_count += 1

# Match the rendered long axis to the physical fixture. Fit, rather than
# stretching a portrait source into a landscape rectangle or vice versa.
static func model_sprite_layout(source: Vector2,target: Vector2) -> Dictionary:
	var rotated := (source.x>source.y)!=(target.x>target.y)
	var bounds := Vector2(target.y,target.x) if rotated else target
	var factor := minf(bounds.x/maxf(source.x,1.0),bounds.y/maxf(source.y,1.0))
	return {"size":source*factor,"angle":PI/2.0 if rotated else 0.0}

func _prop_texture(kind: String,variant: int,fallback: Texture2D) -> Texture2D:
	if model_textures.has(kind):
		return model_textures[kind]
	return prop_textures.get("%s_%d" % [kind,variant],fallback)

func _detail_variant(rect: Rect2) -> int:
	return posmod(floori(rect.position.x)*31+floori(rect.position.y)*17,2)

func _add_detail(at: Vector2,kind: String,extent: Vector2,angle: float) -> void:
	if detail_decals.size()>=MAX_DETAIL_DECALS or not detail_textures.has(kind) or not spawn_cell_clear(at):
		return
	detail_decals.append({"at":at,"kind":kind,"extent":extent,"angle":angle})

func _prepare_detail_decals() -> void:
	var detail_rng := RandomNumberGenerator.new()
	detail_rng.seed = layout_seed+3700
	# Keep clutter near room edges, never add collision or interactable markers.
	for room in interiors:
		for i in range(2):
			var at := room.position+Vector2(room.size.x*(0.22 if i==0 else 0.78),room.size.y*0.68)
			if room.size.x>=180.0 and room.size.y>=160.0:
				_add_detail(at,"papers" if i==0 else "grime",Vector2(64,48),detail_rng.randf_range(-0.5,0.5))
	for region in range(3):
		for i in range(12):
			var at := Vector2(region*1200.0+110.0+detail_rng.randf_range(0,980),detail_rng.randf_range(455,2520))
			if not is_inside(at):
				_add_detail(at,"tracks" if i%3==0 else "crack",Vector2(112,78),detail_rng.randf_range(-PI,PI))

func _draw_detail_decals() -> void:
	for item in detail_decals:
		var extent: Vector2 = item["extent"]
		var at: Vector2 = item["at"]
		var radius := extent.length()*0.5
		if not render_contains(Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.0)):
			continue
		draw_set_transform(at,float(item["angle"]))
		draw_texture_rect(detail_textures[item["kind"]],Rect2(-extent*0.5,extent),false,Color(1,1,1,0.75))
	draw_set_transform(Vector2.ZERO)

func _load_environment_materials() -> void:
	var fallback := {"industrial":INDUSTRIAL,"clinical":CLINICAL,"wall":CONCRETE,"roof":ROOF,"grass":GRASS,"road":FLOOR,"oil":SHADOW}
	for id in fallback:
		var path := "res://assets/art/generated/env_%s.png" % id
		var texture: Texture2D = fallback[id]
		if (graphics_tier>=2 or id=="oil") and ResourceLoader.exists(path):
			var raster = load(path)
			if raster is Texture2D:
				texture = raster
				raster_material_count += 1
		environment_materials[id] = texture

func _prepare_ground_decals() -> void:
	# Fixed seeded-looking positions; avoid every objective, cache and gate.
	for s in range(3):
		var x := float(s)*1200.0
		for i in range(12):
			var point := Vector2(x+135.0+float((i*197+s*83)%915),470.0+float((i*127+s*59)%395))
			if not spawn_cell_clear(point) or point.distance_to(Vector2(x+590,800))<100.0:
				continue
			var dims := Vector2(52.0+float(i%4)*18.0,35.0+float(i%3)*12.0)
			ground_decals.append(Rect2(point-dims*0.5,dims))

func _draw_ground_decals() -> void:
	for rect in ground_decals:
		if not render_contains(rect):
			continue
		draw_texture_rect(environment_materials["oil"],rect,false,Color(1,1,1,0.54))

var road_texture: Texture2D = FLOOR
var pavement_texture: Texture2D = CONCRETE
var interior_texture: Texture2D = TILE
var walls: Array[Rect2] = []
var props: Array[Dictionary] = []
var doors: Dictionary = {}
var door_rects: Dictionary = {}
var secondary_gates: Dictionary = {}
var secondary_gate_rects: Dictionary = {}
var core_facilities: Array[Dictionary] = []
const PolygonArchitecture = preload("res://systems/polygon_architecture.gd")
const ANGLED_WALL_THICKNESS := 18.0
var polygon_facilities: Array[Dictionary] = []
var angled_walls: Array[Dictionary] = []

func _mark_angled_wall(a: Vector2,b: Vector2) -> void:
	# Exact oriented-wall clearance for grid cells, not an oversized AABB.
	var radius := ANGLED_WALL_THICKNESS*0.5+22.0
	var box := Rect2(a,Vector2.ZERO).expand(b).grow(radius+1.0)
	for y in range(maxi(0,floori(box.position.y/CELL)),mini(HEIGHT/CELL,ceili(box.end.y/CELL))):
		for x in range(maxi(0,floori(box.position.x/CELL)),mini(WIDTH/CELL,ceili(box.end.x/CELL))):
			var point := Vector2(x*CELL+CELL*0.5,y*CELL+CELL*0.5)
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))<=radius:
				nav.set_point_solid(Vector2i(x,y),true)

func _angled_wall(a: Vector2,b: Vector2) -> void:
	if a.distance_to(b)<1.0:
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = (a+b)*0.5
	body.rotation = (b-a).angle()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(a.distance_to(b)+2.0,ANGLED_WALL_THICKNESS)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	angled_walls.append({"a":a,"b":b,"body":body})
	_add_shadow_occluder(body,shape.size)
	_mark_angled_wall(a,b)

func _polygon_facility(bounds: Rect2,sector: int) -> void:
	var polygon := PolygonArchitecture.footprint(bounds,campaign_stage)
	var landmark := bounds.get_center()
	var floor_name := "clinical" if campaign_stage in [2,3] else "industrial"
	var name_text: String = "Posto de apoio do cais" if campaign_stage==5 else ("Pavilhão ferroviário" if campaign_stage==6 else PolygonArchitecture.NAMES[campaign_stage])
	var info := {"bounds":bounds,"polygon":polygon,"name":name_text,"floor":floor_name,"sector":sector}
	core_facilities.append(info)
	polygon_facilities.append(info)
	core_landmarks.append(landmark)
	for edge in PolygonArchitecture.wall_segments(polygon,bounds):
		_angled_wall(edge[0],edge[1])
	# Furniture stays clear of the entrance and central radial circulation.
	# Candidate positions are accepted only when every corner is inside and
	# no corner lies near the wall; narrow footprints can remain open.
	for side in [-1.0,1.0]:
		var center := landmark+Vector2(side*bounds.size.x*0.28,-bounds.size.y*0.12)
		var rect := Rect2(center-Vector2(32,20),Vector2(64,40))
		var safe := true
		for corner in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
			if not Geometry2D.is_point_in_polygon(corner,polygon):
				safe = false
			for edge in PolygonArchitecture.wall_segments(polygon,bounds):
				if Vector2(corner).distance_to(Geometry2D.get_closest_point_to_segment(corner,edge[0],edge[1]))<35.0:
					safe = false
		if safe:
			_prop(rect,"machine" if campaign_stage==1 else ("bed" if campaign_stage==2 else ("server" if campaign_stage==3 else "rack")))

func _draw_polygon_facilities() -> void:
	for facility in polygon_facilities:
		if not render_contains(facility["bounds"],64.0):
			continue
		var polygon: PackedVector2Array = facility["polygon"]
		var tex: Texture2D = environment_materials[facility["floor"]]
		var uv := PackedVector2Array()
		for point in polygon:
			uv.append(point/_surface_repeat_size(tex))
		draw_polygon(polygon,PackedColorArray([Color("#c3ccc3")]),uv,tex)
		var bounds: Rect2 = facility["bounds"]
		var center := bounds.get_center()
		var radius := minf(bounds.size.x,bounds.size.y)*0.24
		# Radial floor joints, concentric maintenance rings and industrial signage.
		for ring in [0.55,0.80,1.0]:
			draw_arc(center,radius*ring,0.0,TAU,40,Color(0.29,0.43,0.39,0.58),2.0,true)
		for i in range(8):
			var direction := Vector2.from_angle(TAU*float(i)/8.0)
			draw_line(center+direction*radius*0.58,center+direction*radius,Color("#859a8c"),2.0,true)
		draw_string(ThemeDB.fallback_font,center+Vector2(-radius,-radius-10),str(facility["name"]).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#aabeb0"))

func _draw_angled_walls() -> void:
	for wall in angled_walls:
		var a: Vector2 = wall["a"]
		var b: Vector2 = wall["b"]
		if not render_contains(Rect2(a,Vector2.ZERO).expand(b),64.0):
			continue
		var normal := (b-a).normalized().orthogonal()
		draw_line(a+Vector2(8,12),b+Vector2(8,12),Color(0.03,0.05,0.05,0.38),32.0,true)
		draw_line(a,b,Color("#2b3534"),ANGLED_WALL_THICKNESS+5.0,true)
		var half := ANGLED_WALL_THICKNESS*0.5
		var face := PackedVector2Array([a+normal*half,b+normal*half,b-normal*half,a-normal*half])
		var tex: Texture2D = environment_materials["wall"]
		var uv := PackedVector2Array()
		for point in face:
			uv.append(point/_surface_repeat_size(tex))
		draw_polygon(face,PackedColorArray([Color("#a1aca3")]),uv,tex)
		draw_line(a-normal*half,b-normal*half,Color("#a2ada3"),2.0,true)
		draw_line(a+normal*half,b+normal*half,Color("#333e3b"),3.0,true)
var core_landmarks: Array[Vector2] = []
var route_corridors: Array[Rect2] = []
var gate_hint_cache := {}
const CORE_NAMES := [
	["MERCADO","ESTACIONAMENTO COBERTO","OFICINA","ARMAZÉM","CENTRAL DE ÔNIBUS","DEPÓSITO"],
	["SALA DE TURBINAS","OFICINA ELÉTRICA","CENTRAL DE RELÉS","GERADORES","CONTROLE","MANUTENÇÃO"],
	["TRIAGEM","ALA DE REPOUSO","FARMÁCIA","CENTRAL DE SUPRIMENTOS","OBSERVAÇÃO","ISOLAMENTO"],
	["CÂMARA DE ANÁLISE","DESCONTAMINAÇÃO","SERVIDORES","CÂMARA DE TESTES","ARQUIVO","PESQUISA"]
]
var rubble: Array[Rect2] = []
var damageables: Dictionary = {}
var interiors: Array[Rect2] = []
var caches: Array[Dictionary] = []
var interior_doors: Dictionary = {}
var weapon_caches: Array[Dictionary] = []
var opening_doors: Dictionary = {}
const OPEN_TIME := 0.55
func _ready() -> void:
	if ResourceLoader.exists("res://assets/art/generated/asphalt_hd.png"):
		var texture = load("res://assets/art/generated/asphalt_hd.png")
		if texture is Texture2D:
			road_texture = texture
	if ResourceLoader.exists("res://assets/art/generated/concrete_hd.png"):
		pavement_texture = load("res://assets/art/generated/concrete_hd.png")
	if ResourceLoader.exists("res://assets/art/generated/interior_hd.png"):
		interior_texture = load("res://assets/art/generated/interior_hd.png")
	chapter_layout = not authored_operation and campaign_stage>=0 and campaign_stage<4
	_load_environment_materials()
	_load_photographic_art()
	_prepare_lit_surfaces()
	if open_campaign and campaign_stage<4:
		var atlas_path := Graphics.asset_path("room_art_"+str(campaign_stage),graphics_tier)
		if ResourceLoader.exists(atlas_path):
			room_art_atlas = load(atlas_path) as Texture2D
	_load_prop_detail()
	if photo_material_count>0 or not ResourceLoader.exists("res://assets/art/generated/asphalt_hd.png"):
		road_texture = environment_materials["road"]
	if photo_material_count>0:
		pavement_texture = environment_materials["industrial"]
		interior_texture = environment_materials["clinical"]
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	nav.region = Rect2i(0,0,WIDTH/CELL,HEIGHT/CELL)
	nav.cell_size = Vector2(CELL,CELL)
	nav.offset = Vector2(CELL/2.0,CELL/2.0)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	route_cache.clear()
	_wall(Rect2(0,0,WIDTH,40))
	_wall(Rect2(0,HEIGHT-40,WIDTH,40))
	_wall(Rect2(0,0,40,HEIGHT))
	_wall(Rect2(WIDTH-40,0,40,HEIGHT))
	if layout_seed==0:
		layout_seed = int(Time.get_ticks_usec())
	if open_campaign:
		_build_global_world()
		_prepare_room_art_regions()
		_prepare_ground_decals()
		_prepare_detail_decals()
		_install_ground_cache()
		queue_redraw()
		return
	for sector in range(3):
		var x: float = 1200.0*sector
		var shift: float = 0.0 if sector==0 else (70.0 if sector==1 else -60.0)
		if authored_operation:
			_build_operation_sector(sector)
		elif campaign_stage>=0 and campaign_stage<4:
			_build_campaign_sector(sector)
		else:
			_house(Rect2(x+190+shift,70,370,330),sector)
			_wall(Rect2(x+650,70,380,280))
			_wall(Rect2(x+130,900,370,310))
			_house(Rect2(x+720+shift,880,330,330),sector+3)
			_prop(Rect2(x+440+shift,455,110,55),"car")
			_prop(Rect2(x+760,755,88,66),"crate")
			_prop(Rect2(x+920,420,65,65),"crate")
			_prop(Rect2(x+620,720,44,44),"barrel")
			_prop(Rect2(x+1040,820,44,44),"barrel")
		if sector < 2:
			_build_region_boundary(sector)
	if layout_seed==0:
		layout_seed = int(Time.get_ticks_usec())
	_build_annexes()
	if chapter_layout:
		_build_core_facilities()
	if open_campaign:
		for index in range(2):
			open_door(index)
	_prepare_ground_decals()
	_prepare_detail_decals()
	_install_ground_cache()
	queue_redraw()

func _build_region_boundary(index: int) -> void:
	var x := float(index+1)*1200.0-20.0
	var primary := Rect2(x,500,40,280)
	door_rects[index] = primary
	doors[index] = _body(primary)
	_mark(primary,true)
	_wall(Rect2(x,40,40,460))
	if campaign_stage<0:
		_wall(Rect2(x,780,40,HEIGHT-820))
		return
	# Secondary connections unlock atomically with the same mission objective.
	# Different chapters and boundaries use different approach depths.
	var depths := [1980.0,2020.0,2060.0,1960.0,2010.0]
	var center: float = depths[clampi(campaign_stage,0,4)]+float(index)*40.0
	var side := Rect2(x,center-130.0,40,260)
	secondary_gate_rects[index] = side
	secondary_gates[index] = _body(side)
	_mark(side,true)
	# Open campaign maps retain the architecture but also gain a broad
	# middle crossing, turning the two-gate divider into a three-route network.
	if open_campaign:
		var middle := Rect2(x,1300.0+float(index)*40.0,40,280)
		_wall(Rect2(x,780,40,middle.position.y-780))
		_wall(Rect2(x,middle.end.y,40,side.position.y-middle.end.y))
		open_connections.append(middle)
		route_corridors.append(Rect2(middle.position-Vector2(115,0),Vector2(270,middle.size.y)))
	else:
		_wall(Rect2(x,780,40,side.position.y-780))
	_wall(Rect2(x,side.end.y,40,HEIGHT-40-side.end.y))
	route_corridors.append(Rect2(x-125,center-130,290,260))

func gate_route(index: int,at: Vector2) -> Vector2:
	var goal := Vector2(float(index+1)*1200.0+55.0,640.0)
	if not secondary_gate_rects.has(index):
		return goal
	# Cache by coarse position and geometry revision to avoid two A* queries
	# on every physics tick. Use actual path length, not straight-line distance.
	var cell := Vector2i(floori(at.x/120.0),floori(at.y/120.0))
	var key := Vector3i(cell.x,cell.y,index)
	if gate_hint_cache.has(key):
		var cached: Dictionary = gate_hint_cache[key]
		if int(cached["revision"])==nav_revision:
			return cached["goal"]
	var alternate: Rect2 = secondary_gate_rects[index]
	var other := Vector2(goal.x,alternate.get_center().y)
	var best := INF
	for point in [goal,other]:
		var path := path_between(at,point)
		if path.is_empty():
			continue
		var length := at.distance_to(path[0])
		for i in range(1,path.size()):
			length += path[i-1].distance_to(path[i])
		if length<best:
			best = length
			goal = point
	if gate_hint_cache.size()>=128:
		gate_hint_cache.clear()
	gate_hint_cache[key] = {"revision":nav_revision,"goal":goal}
	return goal

func _build_core_facilities() -> void:
	for s in range(3):
		var spec := Layouts.sector(campaign_stage,s)
		for i in range(2):
			var bounds: Rect2 = spec["structures"][i]
			bounds.position.x += s*1200.0
			if i==0:
				_polygon_facility(bounds,s)
			else:
				_core_facility(bounds,s,i)

func _core_facility(bounds: Rect2,sector: int,which: int) -> void:
	# Axis-aligned concave footprint with a recessed courtyard. Existing solid
	# blocks become traversable, furnished facilities rather than more clones.
	var p := bounds.position
	var w := bounds.size.x
	var h := bounds.size.y
	var north := which==0
	var notch_w := 76.0 if (campaign_stage+sector)%2==0 else 96.0
	var notch_h := 66.0 if (campaign_stage+sector)%3==0 else 48.0
	var left_notch := (campaign_stage+sector+which)%2==0
	var main := Rect2(p,Vector2(w,h-notch_h)) if north else Rect2(p+Vector2(0,notch_h),Vector2(w,h-notch_h))
	var wing := Rect2(Vector2(p.x+notch_w if left_notch else p.x,p.y+h-notch_h if north else p.y),Vector2(w-notch_w,notch_h))
	var name_text: String = CORE_NAMES[campaign_stage][sector*2+which]
	var floor_name := "clinical" if campaign_stage in [2,3] else "industrial"
	var entrance := Vector2(wing.get_center().x,bounds.end.y if north else bounds.position.y)
	core_facilities.append({"bounds":bounds,"main":main,"wing":wing,"name":name_text,"floor":floor_name,"entrance":entrance})
	core_landmarks.append(main.get_center())
	interiors.append(main)
	interiors.append(wing)
	# Outer walls follow the concave footprint; no wall at the internal seam.
	var t := 18.0
	var outer_y := bounds.position.y if north else bounds.end.y-t
	_wall(Rect2(p.x,outer_y,w,t))
	var main_side_y := main.position.y
	_wall(Rect2(p.x,main_side_y,t,main.size.y))
	_wall(Rect2(bounds.end.x-t,main_side_y,t,main.size.y))
	var wing_y := wing.position.y
	_wall(Rect2(wing.position.x,wing_y,t,wing.size.y))
	_wall(Rect2(wing.end.x-t,wing_y,t,wing.size.y))
	var notch_x := p.x if left_notch else bounds.end.x-notch_w
	var notch_y := main.end.y-t if north else main.position.y
	_wall(Rect2(notch_x,notch_y,notch_w,t))
	var door_width := 180.0
	var side := (wing.size.x-door_width)*0.5
	var door_y := bounds.end.y-t if north else p.y
	_wall(Rect2(wing.position.x,door_y,side,t))
	_wall(Rect2(wing.position.x+side+door_width,door_y,side,t))
	# Furnish the large hall along the far wall, away from the open concourse.
	var prop_y := main.position.y+30.0 if north else main.end.y-70.0
	var kind := "machine" if campaign_stage==1 else ("bed" if campaign_stage==2 else ("server" if campaign_stage==3 else "rack"))
	_prop(Rect2(main.position.x+30,prop_y,78,40),kind)
	_prop(Rect2(main.end.x-108,prop_y,78,40),"bench" if campaign_stage in [1,3] else "desk")
	room_clutter.append(Rect2(main.position+Vector2(35,main.size.y*0.5-15),Vector2(58,32)))

func _build_annexes() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = layout_seed
	var profile: Array = Architecture.profile(campaign_stage,authored_operation)
	var room_id := 10
	for s in range(3):
		var plan: Dictionary = Architecture.PLANS[int(profile[s])]
		var mirror := random.randf()<0.5
		architecture_names.append(str(plan["name"]))
		var ground := {"sector":s,"floor":plan["floor"],"name":plan["name"],"paths":[]}
		for path in plan["paths"]:
			ground["paths"].append(Architecture.transform_rect(path,s,mirror))
		architecture_ground.append(ground)
		for room in plan["rooms"]:
			_build_architecture_room(room,room_id,s,mirror,random)
			room_id += 1
		for entry in plan["decor"]:
			_prop(Architecture.transform_rect(entry[0],s,mirror),str(entry[1]))
		for raw in plan["zones"]:
			var zone: Rect2 = Architecture.transform_rect(raw,s,mirror)
			var crate_rect := Rect2(zone.get_center()-Vector2(60,37),Vector2(120,74))
			_prop(crate_rect,"push_crate")
			mobile_crates[props.back()["body"]]["zone"] = zone
			annex_light_anchors.append(zone.get_center())
		annex_light_anchors.append(Vector2(s*1200.0+600,1850))

func _architecture_wall(rect: Rect2,sector: int,mirror: bool) -> void:
	if rect.size.x>0.0 and rect.size.y>0.0:
		_wall(Architecture.transform_rect(rect,sector,mirror))

# Only exterior wall segments of authored global maps can become glass.
# The original collision footprint is preserved until the pane breaks.
func _exterior_glass_candidate(local: Rect2,side: String,at: Vector2) -> bool:
	if world_plan.is_empty() or glass_panel_count>=MAX_GLASS_PANELS:
		return false
	var outward: Vector2 = {"N":Vector2.UP,"S":Vector2.DOWN,"W":Vector2.LEFT,"E":Vector2.RIGHT}[side]
	for lateral in [-50.0,0.0,50.0]:
		var edge: Vector2 = at+outward*36.0+outward.orthogonal()*lateral
		for raw in world_plan["rooms"]:
			var room: Rect2 = raw["rect"]
			if room!=local and room.grow(8.0).has_point(edge):
				return false
		for raw in world_plan["polygons"]:
			var bounds: Rect2 = raw
			if bounds.grow(36.0).has_point(edge):
				return false
	return true

func _build_architecture_room(room: Dictionary,id: int,sector: int,mirror: bool,random: RandomNumberGenerator) -> void:
	var local: Rect2 = room["rect"]
	var rect: Rect2 = Architecture.transform_rect(local,sector,mirror)
	interiors.append(rect)
	annex_rooms.append(rect)
	room_metadata[rect] = {"name":room["name"],"floor":room["floor"],"sector":sector}
	var p := local.position
	var end := local.end
	var doors_spec: Dictionary = room["doors"]
	var pane_installed := false
	for side in ["N","S","W","E"]:
		var horizontal: bool = side in ["N","S"]
		var start: float = p.x if horizontal else p.y
		var finish: float = end.x if horizontal else end.y
		var edge: float = (p.y if side=="N" else end.y-22) if horizontal else (p.x if side=="W" else end.x-22)
		var segments: Array = [[start,finish]]
		if doors_spec.has(side):
			var center := float(doors_spec[side])
			segments = [[start,center-90.0],[center+90.0,finish]]
			var marker := Vector2(center,edge+11) if horizontal else Vector2(edge+11,center)
			shared_openings.append(Architecture.transform_rect(Rect2(marker-Vector2.ONE,Vector2(2,2)),sector,mirror).get_center())
		for segment in segments:
			var a: float = segment[0]
			var length: float = float(segment[1])-a
			var midpoint := Vector2(a+length*0.5,edge+11.0) if horizontal else Vector2(edge+11.0,a+length*0.5)
			if not pane_installed and length>=190.0 and str(room["floor"])=="clinical" and _exterior_glass_candidate(local,side,midpoint):
				var left := (length-100.0)*0.5
				_architecture_wall(Rect2(a,edge,left,22) if horizontal else Rect2(edge,a,22,left),sector,mirror)
				var pane := Rect2(a+left,edge,100,22) if horizontal else Rect2(edge,a+left,22,100)
				_prop(Architecture.transform_rect(pane,sector,mirror),"glass")
				_architecture_wall(Rect2(a+left+100.0,edge,left,22) if horizontal else Rect2(edge,a+left+100.0,22,left),sector,mirror)
				glass_panel_count += 1
				pane_installed = true
			else:
				_architecture_wall(Rect2(a,edge,length,22) if horizontal else Rect2(edge,a,22,length),sector,mirror)
	for entry in room["props"]:
		var kind := str(entry[1])
		_prop(Architecture.transform_rect(entry[0],sector,mirror),kind)
		props.back()["style"] = Architecture.prop_style(str(room["name"]),kind)
	# Clutter is purely visual, not an invisible obstacle. Vary orientation/placement
	# within the authored room, without changing the protected access geometry.
	for i in range(3):
		var at := rect.position+Vector2(38.0+random.randf_range(0.0,30.0),rect.size.y-78.0+random.randf_range(0.0,16.0))
		at.x += float(i)*minf(56.0,rect.size.x*0.16)
		room_clutter.append(Rect2(at,Vector2(56,32)))
	if id%2==0:
		caches.append({"at":rect.get_center(),"id":id,"taken":false,"kind":["gloves","pants","helmet","vest","boots"][id%5]})
	else:
		weapon_caches.append({"at":rect.get_center(),"id":id,"taken":false,"weapon":random.randi_range(0,7),"sector":sector})

func _crate_cell_signature(rect: Rect2) -> Rect2i:
	var expanded := rect.grow(22.0)
	var start := Vector2i(ceili((expanded.position.x-CELL/2.0)/CELL),ceili((expanded.position.y-CELL/2.0)/CELL))
	var end := Vector2i(ceili((expanded.end.x-CELL/2.0)/CELL),ceili((expanded.end.y-CELL/2.0)/CELL))
	return Rect2i(start,end-start)

func push_crate(body: Object,movement: Vector2,delta: float) -> bool:
	if _move_crate(body,movement.limit_length()*PUSH_SPEED*clampf(delta,0.0,0.05)):
		crate_impulses[body] = movement.limit_length()*30.0
		return true
	return false

func add_crate_impulse(body: Object,impulse: Vector2) -> void:
	if is_instance_valid(body) and mobile_crates.has(body) and damageables.has(body):
		var current: Vector2 = crate_impulses.get(body,Vector2.ZERO)
		var rect: Rect2 = damageables[body]["rect"]
		crate_impulses[body] = (current+impulse*0.48/crate_mass(rect.size)).limit_length(MAX_CRATE_IMPULSE)

func advance_crate_impulses(delta: float,wet: bool=false) -> void:
	var step := clampf(delta,0.0,0.05)
	if step<=0.0:
		return
	var transfers := {}
	for body in crate_impulses.keys():
		if not is_instance_valid(body) or not mobile_crates.has(body):
			crate_impulses.erase(body)
			continue
		var motion: Vector2 = crate_impulses[body]
		if motion.length()<3.0:
			crate_impulses.erase(body)
		elif not _move_crate(body,motion*step):
			var neighbor: Object = _crate_contact(body,motion*step)
			if is_instance_valid(neighbor) and motion.length()>18.0:
				var stored: Vector2 = transfers.get(neighbor,Vector2.ZERO)
				transfers[neighbor] = (stored+motion*crate_mass(damageables[body]["rect"].size)*0.60).limit_length(MAX_CRATE_IMPULSE)
			crate_impulses.erase(body)
		else:
			crate_impulses[body] = motion.move_toward(Vector2.ZERO,surface_drag("wood",wet and not is_inside(body.position))*step)
	for body in transfers:
		add_crate_impulse(body,transfers[body])

func _crate_contact(body: Object,displacement: Vector2) -> Object:
	if not damageables.has(body) or displacement.length_squared()<0.0001:
		return null
	var current: Rect2 = damageables[body]["rect"]
	var shape := RectangleShape2D.new()
	shape.size = current.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0,current.get_center()+displacement)
	query.collision_mask = 1|2|4|8
	query.exclude = [body.get_rid()]
	var hits := get_world_2d().direct_space_state.intersect_shape(query,8)
	# A wall or live actor stops transfer. Only an actual crate contact is valid.
	var candidate: Object = null
	for hit in hits:
		var collider: Object = hit["collider"]
		if not mobile_crates.has(collider):
			return null
		if candidate==null:
			candidate = collider
	return candidate

func set_ambient_shadow(offset: Vector2,strength: float) -> void:
	if ambient_shadow_offset.distance_squared_to(offset)>1.0 or absf(ambient_shadow_alpha-strength)>0.02:
		ambient_shadow_offset = offset
		ambient_shadow_alpha = clampf(strength,0.0,0.65)
		queue_redraw()

func _move_crate(body: Object,displacement: Vector2) -> bool:
	if not is_instance_valid(body) or not mobile_crates.has(body) or not damageables.has(body) or displacement.length_squared()<0.0001:
		return false
	var item: Dictionary = damageables[body]
	var current: Rect2 = item["rect"]
	var next := Rect2(current.position+displacement,current.size)
	var zone: Rect2 = mobile_crates[body]["zone"]
	if not zone.encloses(next):
		return false
	var shape := RectangleShape2D.new()
	shape.size = next.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0,current.get_center())
	query.collision_mask = 1|2|4|8
	query.exclude = [body.get_rid()]
	var space := get_world_2d().direct_space_state
	query.motion = displacement
	var fractions := space.cast_motion(query)
	if fractions.size()<2 or fractions[0]<0.999:
		return false
	# cast_motion ignores initial overlaps; verify the destination too.
	query.motion = Vector2.ZERO
	query.transform = Transform2D(0.0,next.get_center())
	if not space.intersect_shape(query,1).is_empty():
		return false
	body.position = next.get_center()
	item["rect"] = next
	if _crate_cell_signature(current)!=_crate_cell_signature(next):
		_mark(current,false)
		_rebuild_obstacles()
	return true

func _build_campaign_sector(index: int) -> void:
	var x := float(index)*1200.0
	var offset := Vector2(x,0)
	var spec := Layouts.sector(campaign_stage,index)
	var north: Rect2 = spec["north"]
	var south: Rect2 = spec["south"]
	north.position += offset
	south.position += offset
	_house(north,index)
	_house(south,index+3)
	# Former opaque structures are rebuilt as irregular accessible facilities
	# after the original mission rooms and annexes, preserving their indices.
	for entry in spec["props"]:
		var rect: Rect2 = entry[0]
		rect.position += offset
		_prop(rect,str(entry[1]))
	if campaign_stage in [1,3]:
		for room in [north,south]:
			var rect: Rect2 = room
			var half := rect.size.x*0.5
			var y := rect.position.y+rect.size.y*0.5+65.0
			_wall(Rect2(rect.position.x+22,y,half-102,18))
			_wall(Rect2(rect.position.x+half+80,y,half-102,18))
	_prop(Rect2(x+1040,850,44,44),"barrel")

func chapter_spawn_points(index: int) -> Array[Vector2]:
	var x := float(index)*1200.0
	var points: Array[Vector2] = []
	for y in [460.0,540.0,720.0,820.0,890.0,1450.0,1860.0,1950.0,2050.0,2130.0,2540.0]:
		for local_x in [100.0,230.0,400.0,570.0,730.0,910.0,1080.0]:
			var at := Vector2(x+local_x,y)
			if spawn_cell_clear(at):
				points.append(at)
	for room in annex_rooms:
		if int(room_metadata[room]["sector"])==index and spawn_cell_clear(room.get_center()):
			points.append(room.get_center())
	for point in core_landmarks:
		if floori(point.x/1200.0)==index and spawn_cell_clear(point):
			points.append(point)
	return points

func _build_operation_sector(index: int) -> void:
	# Three original environments connected by the existing mission gates.
	var x := float(index)*1200.0
	match index:
		0:
			_house(Rect2(185,70,390,325),0)
			_wall(Rect2(680,80,385,280))
			_wall(Rect2(100,950,390,300))
			_house(Rect2(735,905,340,340),3)
			_prop(Rect2(440,455,110,55),"car")
			_prop(Rect2(770,760,85,62),"crate")
			_prop(Rect2(930,420,65,65),"crate")
			_prop(Rect2(620,720,44,44),"barrel")
			_prop(Rect2(1040,820,44,44),"barrel")
		1:
			# Freight depot: loading bays, separated cargo stacks and a yard.
			_house(Rect2(x+85,75,510,325),1)
			_house(Rect2(x+690,950,420,340),4)
			_wall(Rect2(x+720,80,400,245))
			_wall(Rect2(x+95,1030,425,200))
			_prop(Rect2(x+270,470,70,190),"cargo")
			_prop(Rect2(x+690,475,220,60),"cargo")
			_prop(Rect2(x+775,765,70,70),"crate")
			_prop(Rect2(x+995,790,45,45),"barrel")
			# Leave the beacon at (1660,800) and its clearance unobstructed.
			_prop(Rect2(x+450,875,112,24),"barricade")
			_prop(Rect2(x+550,940,120,62),"wreck")
		2:
			# Quarantine station: open central kill zone, flanking rooms.
			_house(Rect2(x+75,100,365,300),2)
			_house(Rect2(x+740,925,365,335),5)
			_wall(Rect2(x+770,80,345,260))
			_wall(Rect2(x+100,1000,350,270))
			_prop(Rect2(x+305,465,58,130),"barrier")
			_prop(Rect2(x+675,700,58,125),"barrier")
			_prop(Rect2(x+945,470,58,110),"barrier")
			_prop(Rect2(x+545,875,110,55),"wreck")
			_prop(Rect2(x+1050,820,44,44),"barrel")
			_prop(Rect2(x+475,810,112,24),"barricade")

func _body(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	_add_shadow_occluder(body,rect.size)
	return body
func _mark(rect: Rect2,solid: bool) -> void:
	route_cache.clear()
	var expanded := rect.grow(22.0)
	for y in range(maxi(0,floori(expanded.position.y/CELL)),mini(HEIGHT/CELL,ceili(expanded.end.y/CELL))):
		for x in range(maxi(0,floori(expanded.position.x/CELL)),mini(WIDTH/CELL,ceili(expanded.end.x/CELL))):
			var p := Vector2i(x,y)
			if expanded.has_point(Vector2(x*CELL+CELL/2.0,y*CELL+CELL/2.0)):
				nav.set_point_solid(p,solid)
func _wall(rect: Rect2) -> void:
	walls.append(rect)
	_body(rect)
	_mark(rect,true)
func _prop(rect: Rect2,kind: String) -> void:
	var body := _body(rect)
	var hp := float(PROP_HP.get(kind,INF))
	var item := {"rect":rect,"kind":kind,"body":body,"hp":hp,"max_hp":hp,"variant":_detail_variant(rect)}
	props.append(item)
	if PROP_HP.has(kind):
		damageables[body] = item
	if kind=="push_crate":
		mobile_crates[body] = {"zone":rect.grow(90)}
		var shadow_sprite := Sprite2D.new()
		shadow_sprite.texture = contact_texture
		shadow_sprite.position = Vector2(7,8)
		shadow_sprite.scale = (rect.size+Vector2(26,26))/contact_texture.get_size()
		body.add_child(shadow_sprite)
		var crate_sprite := Sprite2D.new()
		crate_sprite.texture = _prop_texture("push_crate",int(item["variant"]),LARGE_CRATE)
		crate_sprite.scale = rect.size/crate_sprite.texture.get_size()
		body.add_child(crate_sprite)
	# Keep collider and sprite indices stable for the existing movable-crate path.
	var shadow := body.get_node_or_null("WorldShadow")
	if shadow!=null:
		if kind in ["furniture","desk","bed","sofa","bench","barrel","glass"]:
			shadow_occluders.erase(shadow)
			body.remove_child(shadow)
			shadow.queue_free()
		elif kind=="push_crate":
			body.move_child(shadow,body.get_child_count()-1)
	_mark(rect,true)
func _house(rect: Rect2,id: int) -> void:
	interiors.append(rect)
	var p: Vector2 = rect.position
	var w: float = rect.size.x
	var h: float = rect.size.y
	var doorway: float = 180.0 if chapter_layout else 120.0
	var side_width: float = (w-doorway)*0.5
	var north: bool = id>=3
	_wall(Rect2(p,Vector2(22,h)))
	_wall(Rect2(p+Vector2(w-22,0),Vector2(22,h)))
	_wall(Rect2(p+Vector2(0,h-22 if north else 0),Vector2(w,22)))
	var y: float = p.y if north else p.y+h-22
	_wall(Rect2(p.x,y,side_width,22))
	_wall(Rect2(p.x+side_width+doorway,y,side_width,22))
	_prop(Rect2(p.x+side_width,y,doorway,22),"door")
	interior_doors[id] = props.back()["body"]
	# Furnished rooms leave at least 100 px of navigable corridor.
	_prop(Rect2(p+Vector2(42,52),Vector2(75,44)),"furniture")
	_prop(Rect2(p+Vector2(w-105,h-100),Vector2(65,48)),"furniture")
	caches.append({"at":p+Vector2(w/2.0,h/2.0),"id":id,"taken":false,"kind":["helmet","vest","boots"][id%3]})
	weapon_caches.append({"at":p+Vector2(w/2.0,h/2.0-74.0),"id":id,"taken":false,"weapon":id if authored_operation else id%3,"sector":id%3})
	# Optional additional caches in the depot and quarantine rooms.
	if authored_operation and id in [4,5]:
		weapon_caches.append({"at":p+Vector2(w/2.0,h/2.0+74.0),"id":id+6,"taken":false,"weapon":id+2,"sector":id%3})
func cache_at(at: Vector2) -> Dictionary:
	for item in caches:
		if not item["taken"] and at.distance_to(item["at"])<=38.0:
			item["taken"] = true
			queue_redraw()
			return item.duplicate()
	return {}
func configure_run_caches(random: RandomNumberGenerator) -> void:
	var rules = preload("res://systems/run_rules.gd")
	for item in weapon_caches:
		var reward: Dictionary = rules.roll_cache(random)
		for key in reward:
			item[key] = reward[key]
	queue_redraw()

func weapon_cache_at(at: Vector2) -> Dictionary:
	for item in weapon_caches:
		if not item["taken"] and at.distance_to(item["at"])<=34.0:
			item["taken"] = true
			queue_redraw()
			return item.duplicate()
	return {}
func is_inside(at: Vector2) -> bool:
	for facility in polygon_facilities:
		var bounds: Rect2 = facility["bounds"]
		if bounds.grow(0.01).has_point(at) and Geometry2D.is_point_in_polygon(at,facility["polygon"]):
			return true
	for rect in interiors:
		if rect.has_point(at):
			return true
	return false
func request_nearby_door(at: Vector2) -> bool:
	var closest = null
	var distance := 85.0
	for body in interior_doors.values():
		if not is_instance_valid(body) or opening_doors.has(body):
			continue
		var d: float = at.distance_to(body.position)
		if d<distance:
			closest = body
			distance = d
	if closest==null:
		return false
	opening_doors[closest] = OPEN_TIME
	return true
func advance_doors(delta: float) -> void:
	for body in opening_doors.keys():
		if not is_instance_valid(body) or not damageables.has(body):
			opening_doors.erase(body)
			continue
		opening_doors[body] = float(opening_doors[body])-delta
		if float(opening_doors[body])<=0.0:
			# Reuse collider/nav removal without creating debris or loot.
			var item: Dictionary = damageables[body]
			var rect: Rect2 = item["rect"]
			opening_doors.erase(body)
			damageables.erase(body)
			for id in interior_doors.keys():
				if interior_doors[id]==body:
					interior_doors.erase(id)
			props.erase(item)
			_disable_body_shadow(body)
			body.collision_layer = 0
			body.queue_free()
			_mark(rect,false)
			_rebuild_obstacles()
		queue_redraw()
func open_door(sector: int) -> void:
	if not doors.has(sector):
		return
	var body: StaticBody2D = doors[sector]
	_disable_body_shadow(body)
	body.collision_layer = 0
	body.queue_free()
	doors.erase(sector)
	_mark(door_rects[sector],false)
	if secondary_gates.has(sector):
		var secondary: StaticBody2D = secondary_gates[sector]
		_disable_body_shadow(secondary)
		secondary.collision_layer = 0
		secondary.queue_free()
		secondary_gates.erase(sector)
		_mark(secondary_gate_rects[sector],false)
	for rect in walls:
		_mark(rect,true)
	_rebuild_obstacles()
	queue_redraw()
func _rebuild_obstacles() -> void:
	nav_revision += 1
	route_cache.clear()
	for wall in angled_walls:
		_mark_angled_wall(wall["a"],wall["b"])
	for rect in walls:
		_mark(rect,true)
	for item in props:
		_mark(item["rect"],true)
	for id in doors:
		_mark(door_rects[id],true)
	for id in secondary_gates:
		_mark(secondary_gate_rects[id],true)
func can_enemy_breach(body: Object) -> bool:
	# Authored mission gates are not in damageables and must never be
	# bypassed by AI. Limit breaches to ordinary cover, not loot objects.
	return is_instance_valid(body) and damageables.has(body) and str(damageables[body]["kind"]) in ["door","barricade","barrier","glass"]

func damage_prop(body: Object,amount: float) -> Dictionary:
	if not damageables.has(body) or amount<=0.0:
		return {}
	var item: Dictionary = damageables[body]
	item["hp"] = maxf(0.0,float(item["hp"])-amount)
	queue_redraw()
	if item["hp"]>0.0:
		return {}
	var rect: Rect2 = item["rect"]
	var kind: String = item["kind"]
	damageables.erase(body)
	mobile_crates.erase(body)
	crate_impulses.erase(body)
	opening_doors.erase(body)
	for id in interior_doors.keys():
		if interior_doors[id]==body:
			interior_doors.erase(id)
	props.erase(item)
	_disable_body_shadow(body)
	body.collision_layer = 0
	body.queue_free()
	if rubble.size()>=MAX_RUBBLE:
		rubble.pop_front()
		rubble_materials.pop_front()
	rubble.append(rect)
	var material := str(MATERIALS.get(kind,"concrete"))
	rubble_materials.append(material)
	_mark(rect,false)
	_rebuild_obstacles()
	queue_redraw()
	return {"at":rect.get_center(),"kind":kind,"material":material,"rect":rect}
func _nearest_free(p: Vector2i) -> Vector2i:
	if nav.is_in_boundsv(p) and not nav.is_point_solid(p):
		return p
	for radius in range(1,4):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var candidate := p+Vector2i(x,y)
				if nav.is_in_boundsv(candidate) and not nav.is_point_solid(candidate):
					return candidate
	return Vector2i(-1,-1)
func spawn_cell_clear(at: Vector2) -> bool:
	var cell := Vector2i(floori(at.x/CELL),floori(at.y/CELL))
	return nav.is_in_boundsv(cell) and not nav.is_point_solid(cell)

func path_between(from: Vector2,to: Vector2) -> PackedVector2Array:
	var a := _nearest_free(Vector2i(floori(from.x/CELL),floori(from.y/CELL)))
	var b := _nearest_free(Vector2i(floori(to.x/CELL),floori(to.y/CELL)))
	if not nav.is_in_boundsv(a) or not nav.is_in_boundsv(b):
		return PackedVector2Array()
	# Exact snapped cell pair; cached failures are invalidated on geometry
	# changes too. Copy before handing out a mutable waypoint sequence.
	var key := Vector4i(a.x,a.y,b.x,b.y)
	if route_cache.has(key):
		route_cache_hits += 1
		var cached: PackedVector2Array = route_cache[key]
		return cached.duplicate()
	route_cache_misses += 1
	var result := nav.get_point_path(a,b)
	if route_cache.size()>=ROUTE_CACHE_LIMIT:
		route_cache.clear()
	route_cache[key] = result.duplicate()
	return result
func _draw() -> void:
	# Background commands live on a behind-parent canvas; geometry redraws
	# (doors, props, projected shadows) no longer rebuild the ground.
	if not is_instance_valid(ground_layer):
		_draw_surface(road_texture,Rect2(0,0,WIDTH,HEIGHT))
		if not world_plan.is_empty():
			_draw_global_ground(self)
	if not world_plan.is_empty():
		_draw_ground_decals()
		_draw_geometry()
		return
	if chapter_layout:
		_draw_chapter_ground()
	else:
		_draw_standard_ground()
	if authored_operation:
		_draw_operation_details()
	elif chapter_layout:
		_draw_campaign_details()
	_draw_annex_ground()
	_draw_ground_decals()
	_draw_route_corridors()
	_draw_geometry()
	_draw_secondary_gates()

func _draw_route_corridors() -> void:
	for rect in route_corridors:
		_draw_surface(pavement_texture,rect,Color("#afb8ad"))
		draw_rect(rect.grow(-5),Color("#73887d"),false,2)
		for i in range(6):
			draw_rect(Rect2(rect.position+Vector2(16+float(i)*43.0,rect.size.y*0.5),Vector2(22,4)),Color("#c5b88f"))

func _draw_secondary_gates() -> void:
	for id in secondary_gate_rects:
		var rect: Rect2 = secondary_gate_rects[id]
		var locked := secondary_gates.has(id)
		if locked:
			draw_rect(rect,Color("#3b4645"))
			draw_rect(rect,Color("#9a8963"),false,3)
			for i in range(7):
				draw_line(rect.position+Vector2(0,10+float(i)*34),rect.position+Vector2(40,31+float(i)*34),Color("#b4a06e"),5)
		else:
			draw_rect(rect,Color(0.24,0.55,0.39,0.18))
			draw_line(rect.position,Vector2(rect.end.x,rect.position.y),Color("#95c0a3"),3)
			draw_line(Vector2(rect.position.x,rect.end.y),rect.end,Color("#95c0a3"),3)
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(-70,-18),"PASSAGEM "+("BLOQUEADA" if locked else "LIBERADA"),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#b4aa8c") if locked else Color("#9bc9ae"))

func _draw_annex_ground() -> void:
	for ground in architecture_ground:
		var s := int(ground["sector"])
		var x := float(s)*1200.0
		var floor_art: Texture2D = environment_materials[str(ground["floor"])]
		_draw_surface(floor_art,Rect2(x+42,BASE_HEIGHT,1116,HEIGHT-BASE_HEIGHT-40),Color("#9ca39a"))
		for lane in ground["paths"]:
			var rect: Rect2 = lane
			_draw_surface(pavement_texture,rect,Color("#b8bcb0"))
			draw_rect(rect.grow(-6),Color(0.38,0.47,0.43,0.65),false,3)
			if rect.size.x>450.0:
				for i in range(10):
					draw_rect(Rect2(rect.position+Vector2(24+i*(rect.size.x-48.0)/10.0,rect.size.y*0.52),Vector2(40,4)),Color("#b4a17c"))
		draw_string(ThemeDB.fallback_font,Vector2(x+75,2075),str(ground["name"]),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#b1bcae"))
	for marker in shared_openings:
		draw_arc(marker,16.0,0.0,TAU,18,Color(0.63,0.66,0.46,0.22),1.0,true)

func _draw_standard_ground() -> void:
	for sector in range(3):
		var x: float = 1200.0*sector
		_draw_surface(pavement_texture,Rect2(x+44,1245,1112,150))
		for i in range(8):
			var at := Vector2(x+80.0+i*135.0,1375.0)
			draw_rect(Rect2(at,Vector2(80,8)),Color(0.63,0.62,0.47,0.25))
		for y in [44,875]:
			_draw_surface(environment_materials["grass"],Rect2(x+45,y,1110,350))
		for y in [400,855]:
			_draw_surface(pavement_texture,Rect2(x+42,y,1116,28))
		for j in range(12):
			draw_rect(Rect2(x+45+j*95,634,45,5),Color(0.63,0.59,0.43,0.44))
		for y in [420,852]:
			draw_line(Vector2(x+40,y),Vector2(x+1160,y),Color(0.55,0.54,0.45,0.5),3)
		# Deterministic wear, drains and skid marks on the existing street.
		for i in range(14):
			var at := Vector2(x+85.0+float((i*173+sector*97)%1020),470.0+float((i*67+sector*53)%345))
			draw_line(at,at+Vector2(17+i%8,-9+i%7),Color(0.08,0.13,0.10,0.22),1.6,true)
		for i in range(2):
			var at := Vector2(x+180.0+i*690.0,560.0+sector*34.0)
			draw_circle(at,16.0,Color(0.15,0.19,0.17))
			draw_arc(at,13.0,0,TAU,24,Color(0.43,0.46,0.39),1.5,true)
			for j in range(-2,3):
				draw_line(at+Vector2(-9,j*4),at+Vector2(9,j*4),Color(0.30,0.34,0.30),1.2)
		for i in range(3):
			var at := Vector2(x+300.0+i*210.0,790.0-45.0*i)
			draw_line(at,at+Vector2(95,-20),Color(0.11,0.14,0.11,0.20),4.0,true)
			draw_line(at+Vector2(0,15),at+Vector2(95,-5),Color(0.11,0.14,0.11,0.20),4.0,true)
func _draw_room_identity() -> void:
	for rect in room_metadata:
		var room: Rect2 = rect
		if not render_contains(room,64.0):
			continue
		var name_text := str(room_metadata[rect]["name"])
		var accent := Color("#a29270")
		var clinical: bool = name_text in ["Triagem","Enfermaria","Sala cirúrgica","Farmácia","Recepção"]
		var lab: bool = name_text in ["Análise de amostras","Pesquisa biológica","Câmara de testes","Banco de dados","Vestiário descontaminação"]
		var industrial: bool = name_text in ["Oficina mecânica","Peças e ferramentas","Garagem de manutenção","Sala de máquinas","Controle de energia","Geradores auxiliares"]
		var security: bool = name_text in ["Guarita","Central de vigilância","Arsenal de segurança","Alojamento"]
		if clinical:
			accent = Color("#9ab6b2")
		elif lab:
			accent = Color("#78aaa0")
		elif industrial:
			accent = Color("#b6a26b")
		elif security:
			accent = Color("#879eaa")
		# Low-contrast worn circulation stripes and fixture bays, never fake walls.
		var inset := room.grow(-28.0)
		draw_rect(inset,Color(accent,0.11),false,4.0)
		for i in range(3):
			var at := room.position+Vector2(34.0+float(i)*35.0,room.end.y-room.position.y-33.0)
			draw_line(at,at+Vector2(22.0,0.0),Color(accent,0.34),3.0,true)
		if clinical or lab:
			var line_y := room.get_center().y
			draw_line(Vector2(room.position.x+37,line_y),Vector2(room.end.x-37,line_y),Color(accent,0.18),3.0,true)
		elif industrial:
			for i in range(6):
				var at := room.position+Vector2(36.0+float(i)*16.0,room.size.y-50.0)
				draw_line(at,at+Vector2(12,-12),Color(accent,0.35),4.0,true)
	for item in props:
		if not theme_textures.has(str(item.get("style",""))):
			continue
		var rect: Rect2 = item["rect"]
		if not render_contains(rect,32.0):
			continue
		var bay := rect.grow(9.0)
		draw_rect(bay,Color(0.68,0.71,0.62,0.17),false,2.0)
		draw_rect(Rect2(bay.position,Vector2(17,3)),Color(0.75,0.68,0.46,0.52))
		draw_rect(Rect2(bay.end-Vector2(17,3),Vector2(17,3)),Color(0.75,0.68,0.46,0.52))

func _draw_geometry() -> void:
	drawn_wall_count = 0
	drawn_prop_count = 0
	_draw_room_art()
	for rect in interiors:
		if not render_contains(rect,64.0):
			continue
		var floor_art: Texture2D = environment_materials["clinical"] if chapter_layout and campaign_stage in [2,3] else (environment_materials["industrial"] if chapter_layout and campaign_stage==1 else interior_texture)
		if room_metadata.has(rect):
			floor_art = environment_materials[room_metadata[rect]["floor"]]
		if not is_instance_valid(room_art_atlas) or not room_metadata.has(rect):
			_draw_surface(floor_art,rect,Color(0.90,0.91,0.87) if room_metadata.has(rect) else Color(0.79,0.81,0.78))
		if room_metadata.has(rect):
			draw_string(ThemeDB.fallback_font,rect.position+Vector2(34,35),str(room_metadata[rect]["name"]).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#adb9ad"))
			draw_rect(rect.grow(-28),Color(0.48,0.56,0.49,0.20),false,2)
		elif chapter_layout:
			draw_rect(rect.grow(-32),Color(Campaign.STAGES[campaign_stage]["tint"],0.24),false,2)
		for side in [0,1]:
			var y := rect.position.y if side==0 else rect.end.y-10
			draw_rect(Rect2(rect.position.x,y,rect.size.x,10),Color(0.03,0.035,0.04,0.30))
		draw_rect(rect,Color(0.32,0.35,0.32),false,3)
	_draw_polygon_facilities()
	for facility in core_facilities:
		if facility.has("polygon"):
			continue
		var main: Rect2 = facility["main"]
		var wing: Rect2 = facility["wing"]
		if not render_contains(main.merge(wing),64.0):
			continue
		var tex: Texture2D = environment_materials[facility["floor"]]
		_draw_surface(tex,main,Color("#c5cac3"))
		_draw_surface(tex,wing,Color("#c5cac3"))
		draw_string(ThemeDB.fallback_font,main.position+Vector2(34,main.size.y*0.54),str(facility["name"]),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#b1c0b1"))
		draw_line(main.get_center()-Vector2(40,0),main.get_center()+Vector2(40,0),Color(0.7,0.75,0.59,0.24),2)
	_draw_room_identity()
	_draw_detail_decals()
	for rect in room_clutter:
		if not render_contains(rect,32.0):
			continue
		draw_texture_rect(CLUTTER,rect,false,Color(0.83,0.86,0.82))
	for rect in walls:
		if not render_contains(rect,96.0):
			continue
		drawn_wall_count += 1
		# Soft contact shadow plus a directional wall face. Collision and
		# navigable geometry are deliberately unchanged.
		draw_texture_rect(SHADOW,Rect2(rect.position-Vector2(12,5),rect.size+Vector2(48,45)),false,Color(1,1,1,0.75))
		draw_rect(Rect2(rect.position+ambient_shadow_offset,rect.size+Vector2(12,12)),Color(0.02,0.025,0.027,ambient_shadow_alpha))
		if rect.size.x>100 and rect.size.y>100:
			draw_colored_polygon(PackedVector2Array([Vector2(rect.end.x,rect.position.y),rect.end,rect.end+Vector2(32,30),Vector2(rect.end.x,rect.position.y)+Vector2(32,30)]),Color(0.025,0.035,0.032,0.23))
			draw_colored_polygon(PackedVector2Array([Vector2(rect.position.x,rect.end.y),rect.end,rect.end+Vector2(32,30),Vector2(rect.position.x,rect.end.y)+Vector2(32,30)]),Color(0.025,0.035,0.032,0.23))
		draw_rect(rect,Color(0.29,0.30,0.29))
		if rect.size.x>100 and rect.size.y>100:
			_draw_surface(environment_materials["roof"],rect.grow(-5),Color(0.87,0.88,0.85))
			# Raised roof trim and two low-profile ventilation details, wholly inside collider.
			draw_rect(rect.grow(-8),Color(0.43,0.47,0.44,0.8),false,4)
			for vent_index in range(2):
				var vent := Rect2(rect.position+Vector2(rect.size.x*(0.26+0.38*vent_index),rect.size.y*0.37),Vector2(42,32))
				draw_rect(Rect2(vent.position+Vector2(6,7),vent.size),Color(0.05,0.07,0.07,0.52))
				draw_rect(vent,Color("#414d4c"))
				draw_rect(vent.grow(-2),Color("#87908b"),false,2)
				for fin in range(5):
					draw_line(vent.position+Vector2(5,5+fin*5),vent.position+Vector2(37,5+fin*5),Color("#273432"),2)
		else:
			_draw_surface(environment_materials["wall"],rect,Color(0.71,0.73,0.70))
			if rect.size.x>=180.0 and rect.size.y<=30.0:
				var cable_start := rect.position+Vector2(12,rect.size.y*0.35)
				var cable_end := Vector2(rect.end.x-12,cable_start.y)
				draw_line(cable_start,cable_end,Color(0.16,0.20,0.20,0.70),2.5,true)
				draw_line(cable_start+Vector2(0,-1),cable_end+Vector2(0,-1),Color(0.59,0.61,0.55,0.36),1.0,true)
				for j in range(1,mini(5,floori(rect.size.x/80.0))):
					var clip := cable_start.lerp(cable_end,float(j)/5.0)
					draw_rect(Rect2(clip-Vector2(2,3),Vector2(4,6)),Color("#6d7470"))
			elif rect.size.y>=180.0 and rect.size.x<=30.0:
				var pipe_start := rect.position+Vector2(rect.size.x*0.44,12)
				var pipe_end := Vector2(pipe_start.x,rect.end.y-12)
				draw_line(pipe_start,pipe_end,Color(0.16,0.20,0.20,0.70),3.0,true)
				draw_line(pipe_start-Vector2(1,0),pipe_end-Vector2(1,0),Color(0.65,0.67,0.60,0.32),1.0,true)
		var bottom := rect.end.y
		draw_rect(Rect2(rect.position.x,bottom-6,rect.size.x,6),Color(0.13,0.15,0.16,0.90))
		draw_line(rect.position,Vector2(rect.end.x,rect.position.y),Color(0.64,0.64,0.59,0.65),2.0)
		draw_line(rect.position,Vector2(rect.position.x,bottom),Color(0.49,0.51,0.49,0.65),2.0)
	_draw_angled_walls()
	for i in range(rubble.size()):
		var rect: Rect2 = rubble[i]
		if not render_contains(rect,32.0):
			continue
		if rubble_materials[i]=="glass":
			for j in range(9):
				var shard := rect.get_center()+Vector2(sin(float(j)*2.3),cos(float(j)*1.7))*rect.size*0.42
				draw_colored_polygon(PackedVector2Array([shard,shard+Vector2(5,-3),shard+Vector2(2,5)]),Color(0.58,0.78,0.81,0.55))
			continue
		var texture := DEBRIS_WOOD if rubble_materials[i]=="wood" else DEBRIS_CONCRETE
		if rubble_materials[i]=="concrete" and is_instance_valid(rubble_texture):
			draw_texture_rect(rubble_texture,rect,false,Color(0.67,0.68,0.63,0.65))
		draw_texture_rect(texture,rect.grow(15.0),false)
	for p in props:
		if p["kind"]=="push_crate":
			continue
		var bounds: Rect2 = p["rect"]
		# Generous padding includes rotated sprite overhangs and shadows.
		if not render_contains(bounds,maxf(128.0,bounds.size.length()*0.5)):
			continue
		drawn_prop_count += 1
		if p["kind"]=="glass":
			var pane: Rect2 = p["rect"]
			var vertical := pane.size.y>pane.size.x
			var dims := Vector2(pane.size.y,pane.size.x) if vertical else pane.size
			draw_set_transform(pane.get_center(),PI*0.5 if vertical else 0.0)
			draw_texture_rect(GLASS_TEXTURE,Rect2(-dims*0.5,dims),false)
			var damage := 1.0-float(p["hp"])/float(p["max_hp"])
			if damage>0.0:
				for j in range(5):
					var tip := Vector2(cos(float(j)*1.7)*dims.x*0.45,sin(float(j)*2.3)*dims.y*0.45)
					draw_line(Vector2.ZERO,tip,Color(0.77,0.91,0.94,0.80),1.0,true)
			draw_set_transform(Vector2.ZERO)
			continue
		var tex: Texture2D = CAR if p["kind"]=="car" else (BARREL if p["kind"]=="barrel" else (FURNITURE if p["kind"]=="furniture" else CRATE))
		match p["kind"]:
			"cargo": tex = CARGO
			"barrier": tex = QUARANTINE
			"wreck": tex = WRECK
			"barricade": tex = BARRICADE
			"transformer": tex = TRANSFORMER
		if ROOM_PROPS.has(p["kind"]):
			tex = ROOM_PROPS[p["kind"]]
		tex = _prop_texture(str(p["kind"]),int(p.get("variant",0)),tex)
		var style := str(p.get("style",""))
		if model_textures.has(style):
			tex = model_textures[style]
		elif theme_textures.has(style):
			tex = theme_textures[style]
		var rect: Rect2 = p["rect"]
		if p["kind"]=="door" and opening_doors.has(p["body"]):
			var fraction := clampf(float(opening_doors[p["body"]])/OPEN_TIME,0.0,1.0)
			rect.size.x *= fraction
		draw_texture_rect(contact_texture,Rect2(rect.position-Vector2(8,4),rect.size+Vector2(23,24)),false)
		var rendered := (model_textures.has(style) or (not theme_textures.has(style) and model_textures.has(str(p["kind"]))))
		if rendered:
			var layout := model_sprite_layout(tex.get_size(),rect.size)
			var visual_size: Vector2 = layout["size"]
			draw_set_transform(rect.get_center(),float(layout["angle"]))
			draw_texture_rect(tex,Rect2(-visual_size*0.5,visual_size),false)
			draw_set_transform(Vector2.ZERO)
		elif p["kind"] in ["cargo","barrier","barricade","transformer","server","machine","rack","bed","pallet","sofa","bench","desk"] and rect.size.y>rect.size.x:
			draw_set_transform(rect.get_center(),PI/2.0)
			draw_texture_rect(tex,Rect2(-rect.size.y/2.0,-rect.size.x/2.0,rect.size.y,rect.size.x),false)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(tex,rect,false)
		if float(p["max_hp"])<INF:
			var damage := 1.0-float(p["hp"])/maxf(1.0,float(p["max_hp"]))
			if damage>0.0:
				var center := rect.get_center()
				var extent := rect.size*0.42
				var chips := clampi(ceili(damage*6.0),1,6)
				for i in range(chips):
					var start := center+Vector2(sin(float(i)*2.1)*extent.x,cos(float(i)*3.1)*extent.y)
					var end := center+Vector2(cos(float(i)*2.6)*extent.x,sin(float(i)*2.9)*extent.y)
					draw_line(start,end,Color(0.09,0.11,0.10,0.35+damage*0.45),2.0,true)
				if damage>=0.5:
					draw_rect(rect,Color(0.04,0.04,0.03,damage*0.19))
	for item in caches:
		if not item["taken"]:
			var at: Vector2 = item["at"]
			draw_rect(Rect2(at-Vector2(18,14),Vector2(36,28)),Color(0.14,0.23,0.17))
			draw_rect(Rect2(at-Vector2(18,14),Vector2(36,28)),Color(0.62,0.73,0.48),false,2)
			draw_line(at-Vector2(8,0),at+Vector2(8,0),Color(0.85,0.85,0.64),3)
			draw_line(at-Vector2(0,8),at+Vector2(0,8),Color(0.85,0.85,0.64),3)
	for item in weapon_caches:
		if not item["taken"]:
			var at: Vector2 = item["at"]
			draw_rect(Rect2(at-Vector2(24,14),Vector2(48,28)),Color(0.19,0.25,0.27))
			var border := Color("#e9bd64") if item.get("permanent",false) else Color("#69c7df")
			draw_rect(Rect2(at-Vector2(24,14),Vector2(48,28)),border,false,3)
			if item.get("permanent",false):
				draw_arc(at,32.0,0,TAU,24,Color(border,0.65),2.0,true)
			draw_rect(Rect2(at-Vector2(15,3),Vector2(30,6)),Color(0.77,0.83,0.79))
			draw_rect(Rect2(at+Vector2(0,3),Vector2(6,7)),Color(0.77,0.83,0.79))
	for sector in doors:
		var rect: Rect2 = door_rects[sector]
		draw_rect(rect,Color(0.36,0.32,0.23))
		draw_rect(rect,Color(0.72,0.57,0.26),false,3)
		for j in range(8):
			draw_line(rect.position+Vector2(0,j*35),rect.position+Vector2(40,j*35+25),Color(0.20,0.21,0.18),5)
	if not open_campaign:
		draw_rect(Rect2(3430,555,100,170),Color(0.26,0.54,0.38,0.28))
		draw_rect(Rect2(3430,555,100,170),Color(0.50,0.77,0.54),false,3)

func _draw_operation_details() -> void:
	# Original industrial markings and local contrast, not copied game art.
	for s in range(3):
		var x := float(s)*1200.0
		var accent: Color = [Color("#9e9a75"),Color("#b49a5e"),Color("#a96253")][s]
		var apron := Rect2(x+46,435,1108,420)
		if s>0:
			_draw_surface(pavement_texture,apron,Color(0.66,0.67,0.63,0.78))
			for y in [445.0,843.0]:
				draw_line(Vector2(x+55,y),Vector2(x+1145,y),accent,3.0,true)
			for i in range(9):
				var px := x+85.0+i*118.0
				draw_line(Vector2(px,447),Vector2(px+32,478),accent.darkened(0.25),5.0,true)
		if s==1:
			for i in range(4):
				var bay := Rect2(x+80+i*265,835,210,82)
				draw_rect(bay,Color(0.18,0.19,0.18,0.3))
				draw_rect(bay,accent.darkened(0.25),false,2)
		if s==2:
			for i in range(8):
				var px := x+475.0+i*22.0
				draw_line(Vector2(px,470),Vector2(px+18,490),accent,5.0,true)
			var zone := Rect2(x+475,505,200,260)
			draw_rect(zone,accent.darkened(0.3),false,2)
			draw_line(zone.position,zone.end,Color(0.52,0.25,0.20,0.45),2)
			draw_line(Vector2(zone.end.x,zone.position.y),Vector2(zone.position.x,zone.end.y),Color(0.52,0.25,0.20,0.45),2)
		# Hand-placed-looking deterministic scratches and oily patches.
		for i in range(30):
			var p := Vector2(x+80.0+float((i*193+s*83)%1040),475.0+float((i*97+s*71)%335))
			draw_circle(p,3.0+float(i%7),Color(0.11,0.09,0.07,0.13))
			draw_line(p,p+Vector2(11+i%19,-3+i%7),Color(0.10,0.11,0.10,0.22),1.5,true)

func _draw_chapter_ground() -> void:
	var accent: Color = Campaign.STAGES[campaign_stage]["tint"]
	for s in range(3):
		var x := float(s)*1200.0
		var slab := Rect2(x+42,42,1116,1356)
		match campaign_stage:
			0:
				_draw_surface(environment_materials["grass"],Rect2(x+44,44,1112,390))
				_draw_surface(environment_materials["grass"],Rect2(x+44,910,1112,480))
				for y in [430.0,875.0]:
					_draw_surface(pavement_texture,Rect2(x+44,y,1112,28))
				for i in range(12):
					draw_rect(Rect2(x+55+i*95,634,46,5),Color("#92866a"))
			1:
				_draw_surface(environment_materials["industrial"],slab,Color("#89948e"))
				for y in [440.0,930.0]:
					draw_rect(Rect2(x+52,y,1096,34),Color("#353e3b"))
					for i in range(27):
						draw_line(Vector2(x+55+i*40,y+2),Vector2(x+79+i*40,y+30),Color("#9a8652"),6.0,true)
			2:
				_draw_surface(pavement_texture,slab,Color("#b1ad9b"))
				for i in range(5):
					var bay := Rect2(x+65+i*220,475,185,92)
					draw_rect(bay,Color(0.82,0.77,0.58,0.35),false,3)
					draw_line(bay.position+Vector2(12,12),bay.position+Vector2(12,80),Color("#b5ad8b"),4)
				draw_rect(Rect2(x+48,720,1104,46),Color(0.19,0.34,0.29,0.48))
			3:
				_draw_surface(environment_materials["industrial"],slab,Color("#9ba9a6"))
				_draw_surface(environment_materials["clinical"],Rect2(x+45,465,1110,415),Color("#8eaba9"))
				for y in [475.0,870.0]:
					draw_line(Vector2(x+50,y),Vector2(x+1150,y),Color("#639790"),5)
				for i in range(8):
					draw_rect(Rect2(x+78+i*140,655,85,6),Color("#738b88"))
		for i in range(42):
			var at := Vector2(x+70+float((i*173+s*81+campaign_stage*43)%1040),460+float((i*91+s*53)%435))
			draw_line(at,at+Vector2(8+i%19,-5+i%11),Color(0.07,0.10,0.09,0.16),1.6,true)
		draw_string(ThemeDB.fallback_font,Vector2(x+74,1356),str(Campaign.STAGES[campaign_stage]["area"]).to_upper()+" / "+str(s+1),HORIZONTAL_ALIGNMENT_LEFT,-1,22,accent.darkened(0.15))

func _draw_campaign_details() -> void:
	var accent: Color = Campaign.STAGES[campaign_stage]["tint"]
	for s in range(3):
		var x := float(s)*1200.0
		if campaign_stage in [1,3]:
			var mark := Vector2(x+590,800)
			draw_arc(mark,62.0,0.0,TAU,36,accent,2.0,true)
			draw_line(mark-Vector2(18,0),mark+Vector2(18,0),accent,4.0,true)
			draw_line(mark-Vector2(0,18),mark+Vector2(0,18),accent,4.0,true)
