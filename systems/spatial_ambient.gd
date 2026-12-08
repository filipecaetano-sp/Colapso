extends RefCounted
const SHADER = preload("res://shaders/spatial_ambient.gdshader")
const CELL := 16
var mask_image: Image
var mask_texture: ImageTexture
var world_extent := Vector2.ZERO
var material: ShaderMaterial
var gain := Vector3.ONE
var uniform_updates := 0
var fixed_textures: Dictionary = {}
var fixed_ids: Dictionary = {}
var fixed_period := -1
var fixed_active := false
var fixed_build_usec := 0
var fixed_field_image: Image
var fixed_gain := Vector3.ZERO

# Build the union of fixed rectangular and polygonal roof footprints.
# A separable 3-tap tent filter softens only ambient boundaries; no
# geometry, artwork, dynamic occlusion or collision data is modified.
func configure(level) -> void:
	world_extent = Vector2(level.WIDTH,level.HEIGHT)
	var size := Vector2i(ceili(world_extent.x/CELL),ceili(world_extent.y/CELL))
	var binary := PackedByteArray()
	binary.resize(size.x*size.y)
	for rect in level.interiors:
		_raster(binary,size,rect,PackedVector2Array())
	for item in level.polygon_facilities:
		_raster(binary,size,item["bounds"],item["polygon"])
	var horizontal := _blur(binary,size,true)
	var smooth := _blur(horizontal,size,false)
	mask_image = Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,smooth)
	mask_texture = ImageTexture.create_from_image(mask_image)
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("indoor_mask",mask_texture)
	material.set_shader_parameter("world_extent",world_extent)
	material.set_shader_parameter("indoor_gain",gain)

func _raster(data: PackedByteArray,size: Vector2i,bounds: Rect2,polygon: PackedVector2Array) -> void:
	# Packed arrays are reference-counted; mutate the supplied buffer.
	for y in range(maxi(0,floori(bounds.position.y/CELL)),mini(size.y,ceili(bounds.end.y/CELL))):
		for x in range(maxi(0,floori(bounds.position.x/CELL)),mini(size.x,ceili(bounds.end.x/CELL))):
			var at := Vector2((float(x)+0.5)*CELL,(float(y)+0.5)*CELL)
			if bounds.has_point(at) and (polygon.is_empty() or Geometry2D.is_point_in_polygon(at,polygon)):
				data[y*size.x+x] = 255

static func _blur(data: PackedByteArray,size: Vector2i,horizontal: bool) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(data.size())
	for y in range(size.y):
		for x in range(size.x):
			var a := Vector2i(maxi(0,x-1),y) if horizontal else Vector2i(x,maxi(0,y-1))
			var b := Vector2i(mini(size.x-1,x+1),y) if horizontal else Vector2i(x,mini(size.y-1,y+1))
			var i := y*size.x+x
			result[i] = roundi(float(int(data[a.y*size.x+a.x])+2*int(data[i])+int(data[b.y*size.x+b.x]))*0.25)
	return result

func coverage_at(at: Vector2) -> float:
	if mask_image==null:
		return 0.0
	var size := mask_image.get_size()
	var uv := (at/world_extent).clamp(Vector2.ZERO,Vector2.ONE)
	var p := Vector2i(uv*Vector2(size)).clamp(Vector2i.ZERO,size-Vector2i.ONE)
	return mask_image.get_pixelv(p).r

func set_ambient(exterior: Color,interior: Color) -> void:
	# Match the tempered 0.95.3 indoor contrast locally, not globally.
	var target := exterior.lerp(interior,0.38)
	var next := Vector3(target.r/maxf(exterior.r,0.05),target.g/maxf(exterior.g,0.05),target.b/maxf(exterior.b,0.05))
	next = next.clamp(Vector3.ONE*0.65,Vector3.ONE*1.55)
	if not gain.is_equal_approx(next):
		gain = next
		material.set_shader_parameter("indoor_gain",gain)
		uniform_updates += 1

# Low-frequency irradiance only; all artwork retains native texels.
# Stable sources are baked, damaged circuits and emergency strobes stay live.
# Rectangular/roof masking approximates occlusion, not ray-traced lightmaps.
static func radial_strength(t: float) -> float:
	if t>=1.0:
		return 0.0
	if t<0.22:
		return lerpf(0.94,0.83,t/0.22)
	if t<0.49:
		return lerpf(0.83,0.49,(t-0.22)/0.27)
	if t<0.76:
		return lerpf(0.49,0.14,(t-0.49)/0.27)
	return lerpf(0.14,0.0,(t-0.76)/0.24)

func prepare_fixed_lighting(environment,theme: Color) -> void:
	fixed_ids.clear()
	for item in environment.fixtures:
		if str(item["kind"])!="emergency" and not environment.fixture_circuits.has(item["id"]):
			fixed_ids[item["id"]] = true
	fixed_textures.clear()
	fixed_period = -1
	_update_fixed_field(environment,theme)

func _update_fixed_field(environment,theme: Color) -> void:
	if fixed_period==environment.period:
		return
	fixed_period = environment.period
	if fixed_textures.has(fixed_period):
		material.set_shader_parameter("fixed_lighting",fixed_textures[fixed_period])
		return
	var start := Time.get_ticks_usec()
	var size := mask_image.get_size()
	var buffer := PackedFloat32Array()
	buffer.resize(size.x*size.y*3)
	for item in environment.fixtures:
		if not fixed_ids.has(item["id"]):
			continue
		var center: Vector2 = item["at"]
		var is_room := str(item["kind"])=="room"
		var room: Rect2 = item["room"]
		var radius := 128.0*(1.85 if is_room else 2.35)
		var tint: Color = environment.fixture_color(item,theme)
		var energy: float = environment.fixture_energy(item,0.0)*0.72
		var low := Vector2i((center-Vector2.ONE*radius)/CELL).clamp(Vector2i.ZERO,size-Vector2i.ONE)
		var high := Vector2i((center+Vector2.ONE*radius)/CELL).clamp(Vector2i.ZERO,size-Vector2i.ONE)
		for y in range(low.y,high.y+1):
			for x in range(low.x,high.x+1):
				var at := Vector2((float(x)+0.5)*CELL,(float(y)+0.5)*CELL)
				var strength := radial_strength(at.distance_to(center)/radius)
				if strength<=0.0:
					continue
				var coverage := mask_image.get_pixel(x,y).r
				if is_room:
					var edge := minf(minf(at.x-room.position.x,room.end.x-at.x),minf(at.y-room.position.y,room.end.y-at.y))
					strength *= smoothstep(-18.0,10.0,edge)*coverage
				else:
					strength *= 1.0-coverage
				var amount := strength*energy
				var index := (y*size.x+x)*3
				buffer[index] += amount*tint.r
				buffer[index+1] += amount*tint.g
				buffer[index+2] += amount*tint.b
	var pixels := PackedByteArray()
	pixels.resize(buffer.size())
	for i in range(buffer.size()):
		pixels[i] = roundi(clampf(buffer[i]/2.0,0.0,1.0)*255.0)
	fixed_field_image = Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGB8,pixels)
	var field := ImageTexture.create_from_image(fixed_field_image)
	fixed_textures[fixed_period] = field
	material.set_shader_parameter("fixed_lighting",field)
	fixed_build_usec += Time.get_ticks_usec()-start

func update_fixed_lighting(environment,theme: Color,exterior: Color,enabled: bool) -> void:
	if enabled:
		_update_fixed_field(environment,theme)
		var next_gain := Vector3(2.0/maxf(exterior.r,0.05),2.0/maxf(exterior.g,0.05),2.0/maxf(exterior.b,0.05))
		if not fixed_gain.is_equal_approx(next_gain):
			fixed_gain = next_gain
			material.set_shader_parameter("fixed_gain",fixed_gain)
	if fixed_active!=enabled:
		fixed_active = enabled
		material.set_shader_parameter("fixed_enabled",enabled)
