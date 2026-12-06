extends RefCounted
# Original procedural mesh and raster material library. No external asset dependencies.
static var meshes: Dictionary = {}
static var materials: Dictionary = {}
static var textures: Dictionary = {}

static func material(color: Color, surface: String) -> StandardMaterial3D:
	var key := surface + ":" + color.to_html()
	if materials.has(key):
		return materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = texture(surface)
	mat.roughness = 0.64 if surface == "metal" else (0.78 if surface == "skin" else 0.92)
	mat.metallic = 0.55 if surface == "metal" else 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	materials[key] = mat
	return mat

static func texture(surface: String) -> ImageTexture:
	if textures.has(surface):
		return textures[surface]
	var image := Image.create(128,128,false,Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 47103
	noise.frequency = 0.075
	for y in range(128):
		for x in range(128):
			var coarse: float = noise.get_noise_2d(x,y)
			var fine: float = noise.get_noise_2d(x*5.0,y*5.0)
			var value: float = 0.89+coarse*0.16+fine*0.09
			match surface:
				"fabric":
					value -= 0.045 if (x+y)%4 == 0 else 0.0
				"metal":
					value = 0.83+coarse*0.14+fine*0.13
					if (x+3*y)%47 == 0:
						value += 0.09
				"leather":
					value -= absf(fine)*0.10
				"skin":
					value = 0.94+coarse*0.11+fine*0.035
			value = clampf(value,0.5,1.0)
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	textures[surface] = tex
	return tex

static func mesh(shape: String) -> Mesh:
	if meshes.has(shape):
		return meshes[shape]
	var result: Mesh
	if shape == "box":
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		result = box
	elif shape == "round":
		var sphere := SphereMesh.new()
		sphere.radial_segments = 16
		sphere.rings = 10
		result = sphere
	else:
		var rings: Array
		match shape:
			"torso": rings = [[-0.5,0.05,0.05],[-0.44,0.36,0.38],[-0.18,0.39,0.43],[0.16,0.50,0.50],[0.35,0.47,0.44],[0.46,0.27,0.32],[0.5,0.02,0.02]]
			"limb": rings = [[-0.5,0.03,0.03],[-0.42,0.34,0.36],[-0.12,0.44,0.45],[0.18,0.50,0.50],[0.40,0.40,0.42],[0.5,0.02,0.02]]
			"head": rings = [[-0.5,0.05,0.07],[-0.40,0.26,0.35],[-0.10,0.40,0.46],[0.14,0.49,0.50],[0.35,0.42,0.43],[0.47,0.23,0.24],[0.5,0.01,0.01]]
			_: rings = [[-0.5,0.01,0.01],[-0.35,0.42,0.42],[0.0,0.5,0.5],[0.35,0.42,0.42],[0.5,0.01,0.01]]
		result = _profile(rings)
	meshes[shape] = result
	return result

static func _profile(rings: Array) -> ArrayMesh:
	const SIDES := 16
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in range(rings.size()):
		var r: Array = rings[row]
		var previous: Array = rings[maxi(0,row-1)]
		var following: Array = rings[mini(rings.size()-1,row+1)]
		var dy: float = maxf(float(following[0])-float(previous[0]),0.001)
		for col in range(SIDES+1):
			var angle: float = TAU*float(col)/SIDES
			var x: float = cos(angle)
			var z: float = sin(angle)
			vertices.append(Vector3(x*float(r[1]),float(r[0]),z*float(r[2])))
			var slope: float = ((float(following[1])-float(previous[1]))*x*x+(float(following[2])-float(previous[2]))*z*z)/dy
			normals.append(Vector3(x,-slope,z).normalized())
			uvs.append(Vector2(float(col)/SIDES,0.5-float(r[0])))
	for row in range(rings.size()-1):
		for col in range(SIDES):
			var a: int = row*(SIDES+1)+col
			var b: int = a+SIDES+1
			indices.append_array(PackedInt32Array([a,b+1,b,a,a+1,b+1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return model
