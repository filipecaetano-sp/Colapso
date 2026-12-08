extends RefCounted
const SHADER = preload("res://shaders/spatial_ambient.gdshader")
const CELL := 16
var mask_image: Image
var mask_texture: ImageTexture
var world_extent := Vector2.ZERO
var material: ShaderMaterial
var gain := Vector3.ONE
var uniform_updates := 0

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
