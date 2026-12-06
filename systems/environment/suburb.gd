extends RefCounted

const Surface = preload("res://shaders/weathered_surface.gdshader")
const BLOCK_LENGTH := 24.0
var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}
var meshes: Dictionary = {}
var batches: Dictionary = {}
var chunk: Node3D

func build(parent: Node3D, length: float, seed_value: int) -> Node3D:
	rng.seed = seed_value
	var world := Node3D.new()
	world.name = "WeatheredSuburb"
	parent.add_child(world)
	var asphalt := Color(0.25,0.26,0.25)
	var grass := Color(0.30,0.34,0.23)
	var dirt := Color(0.38,0.33,0.25)
	var pavement := Color(0.47,0.46,0.42)
	var stripe := Color(0.65,0.61,0.43)
	var road_material := _weathered(asphalt,0.55,0.6)
	var grass_material := _weathered(grass,0.22,0.8)
	_surface(world,Vector3(0,-0.15,-length/2+10),Vector3(9,0.3,length),road_material)
	_surface(world,Vector3(0,-0.29,-length/2+10),Vector3(38,0.25,length),grass_material)
	for i in range(ceili(length/BLOCK_LENGTH)):
		chunk = Node3D.new()
		chunk.name = "StreetBlock_%02d" % i
		world.add_child(chunk)
		chunk.position.z = -float(i)*BLOCK_LENGTH
		batches.clear()
		for line in range(3):
			var z: float = 8.0-float(line)*8.0
			_add(Vector3(0,0.015,z),Vector3(0.10,0.025,rng.randf_range(1.8,2.6)),stripe)
			_add(Vector3(rng.randf_range(-3.7,3.7),0.018,z-2.0),Vector3(rng.randf_range(0.3,1.1),0.012,0.035),Color(0.13,0.14,0.13),Vector3(0,rng.randf_range(-1.2,1.2),0))
		for side in [-1,1]:
			var sign_x: float = float(side)
			_add(Vector3(sign_x*4.69,0.045,-4),Vector3(0.32,0.25,23.7),pavement)
			_add(Vector3(sign_x*5.37,-0.01,-4),Vector3(1.0,0.16,23.7),Color(0.38,0.39,0.35))
			_add(Vector3(sign_x*6.0,-0.05,-4),Vector3(0.4,0.08,23.6),dirt)
			_house(sign_x,8.0 if i%2==0 else 9.0,-4.0)
			if i%2==int(side>0):
				_car(Vector3(sign_x*6.6,0.04,-11.0),rng.randf_range(-0.32,0.32))
			_tree(Vector3(sign_x*7.2,0,5.8),rng.randf_range(0.8,1.2))
			if i%3 == 0:
				_lamp(Vector3(sign_x*5.7,0,-8),sign_x)
			for j in range(8):
				var x: float = sign_x*rng.randf_range(6.0,9.0)
				var z: float = rng.randf_range(-15.0,7.0)
				_add(Vector3(x,0.13,z),Vector3(rng.randf_range(0.18,0.44),rng.randf_range(0.14,0.35),0.28),Color(0.30,0.38,0.21),Vector3(0,rng.randf()*TAU,0),"sphere")
		_flush()
	return world

func _weathered(color: Color, scale_value: float, strength_value: float) -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi_range(1,1000000)
	noise.frequency = 0.07
	noise.fractal_octaves = 3
	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	var mat := ShaderMaterial.new()
	mat.shader = Surface
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("grain",texture)
	mat.set_shader_parameter("texture_scale",scale_value)
	mat.set_shader_parameter("strength",strength_value)
	return mat

func _surface(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.material_override = mat
	parent.add_child(item)
	item.position = at

func _add(at: Vector3, size: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO, shape: String = "box") -> void:
	var key: String = shape+":"+color.to_html()
	if not batches.has(key):
		batches[key] = []
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.94
		materials[key] = mat
	var basis := Basis.from_euler(rotation).scaled_local(size)
	batches[key].append(Transform3D(basis,at))

func _flush() -> void:
	for key in batches:
		var shape: String = str(key).get_slice(":",0)
		if not meshes.has(shape):
			var mesh: PrimitiveMesh
			if shape == "sphere":
				var ball := SphereMesh.new()
				ball.radius = 0.5
				ball.height = 1.0
				ball.radial_segments = 8
				ball.rings = 4
				mesh = ball
			else:
				var box := BoxMesh.new()
				box.size = Vector3.ONE
				mesh = box
			meshes[shape] = mesh
		var instances: Array = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[shape]
		multi.instance_count = instances.size()
		for i in range(instances.size()):
			multi.set_instance_transform(i,instances[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = materials[key]
		chunk.add_child(node)

func _house(side: float, distance: float, z: float) -> void:
	var x: float = side*(distance+1.6)
	var h: float = rng.randf_range(2.6,3.4)
	var wall: Color = [Color(0.51,0.48,0.40),Color(0.43,0.45,0.40),Color(0.54,0.50,0.43)][rng.randi_range(0,2)]
	var roof := Color(0.29,0.28,0.25)
	var dark := Color(0.17,0.19,0.17)
	var boards := Color(0.38,0.32,0.24)
	_add(Vector3(x,h/2,z),Vector3(4.4,h,6.2),wall)
	_add(Vector3(x,h+0.15,z-1.55),Vector3(4.8,0.22,3.45),roof,Vector3(-0.32,0,0))
	_add(Vector3(x,h+0.15,z+1.55),Vector3(4.8,0.22,3.45),roof,Vector3(0.32,0,0))
	var face: float = x-side*2.22
	_add(Vector3(face,0.99,z),Vector3(0.08,1.95,0.94),dark)
	for dz in [-2.1,2.1]:
		_add(Vector3(face,1.72,z+float(dz)),Vector3(0.085,0.85,1.10),dark)
		_add(Vector3(face-side*0.05,1.65,z+float(dz)),Vector3(0.10,0.17,1.20),boards,Vector3(0.18,0,0))
		_add(Vector3(face-side*0.06,1.9,z+float(dz)),Vector3(0.10,0.15,1.20),boards,Vector3(-0.14,0,0))
	_add(Vector3(face-side*0.12,0.08,z),Vector3(0.55,0.18,1.3),Color(0.40,0.39,0.36))
	if rng.randf()<0.5:
		_add(Vector3(face-side*0.03,0.47,z+2.2),Vector3(0.10,0.73,0.76),Color(0.30,0.35,0.22))

func _car(at: Vector3, angle: float) -> void:
	var body: Color = [Color(0.44,0.27,0.18),Color(0.33,0.36,0.38),Color(0.41,0.42,0.34)][rng.randi_range(0,2)]
	var rotation := Vector3(0,angle,0)
	var basis := Basis(Vector3.UP,angle)
	var tire := Color(0.13,0.14,0.13)
	var glass := Color(0.20,0.25,0.25)
	_add(at+basis*Vector3(0,0.42,0),Vector3(1.65,0.60,3.7),body,rotation)
	_add(at+basis*Vector3(0,0.91,0.15),Vector3(1.38,0.48,1.80),glass,rotation)
	_add(at+basis*Vector3(0,1.16,0.15),Vector3(1.45,0.12,1.78),body,rotation)
	_add(at+basis*Vector3(0,0.57,-1.35),Vector3(1.47,0.12,0.73),Color(0.35,0.25,0.18),rotation)
	for sx in [-1,1]:
		for sz in [-1,1]:
			_add(at+basis*Vector3(float(sx)*0.79,0.25,float(sz)*1.14),Vector3(0.23,0.55,0.55),tire,rotation,"sphere")
		_add(at+basis*Vector3(float(sx)*0.54,0.46,-1.87),Vector3(0.38,0.16,0.08),Color(0.70,0.65,0.48),rotation)
		_add(at+basis*Vector3(float(sx)*0.54,0.46,1.87),Vector3(0.35,0.14,0.08),Color(0.38,0.10,0.08),rotation)

func _tree(at: Vector3, scale_value: float) -> void:
	var trunk := Color(0.32,0.26,0.19)
	_add(at+Vector3(0,1.25*scale_value,0),Vector3(0.27,2.5,0.28)*scale_value,trunk,Vector3(0,0,0.04))
	for i in range(3):
		var at_top := at+Vector3(float(i-1)*0.54,2.5+float(i%2)*0.48,float(i%2)*0.3)*scale_value
		_add(at_top,Vector3(1.5,1.35,1.5)*scale_value,Color(0.25+0.035*float(i),0.34+0.025*float(i),0.18),Vector3.ZERO,"sphere")

func _lamp(at: Vector3, side: float) -> void:
	var metal := Color(0.29,0.30,0.27)
	_add(at+Vector3(0,1.75,0),Vector3(0.12,3.5,0.12),metal)
	_add(at+Vector3(-side*0.5,3.45,0),Vector3(1.1,0.11,0.13),metal)
	_add(at+Vector3(-side,3.36,0),Vector3(0.30,0.13,0.24),Color(0.41,0.40,0.34))
