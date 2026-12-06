extends RefCounted

const Surface = preload("res://shaders/weathered_surface.gdshader")
const BLOCK_LENGTH := 24.0
var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}
var meshes: Dictionary = {}
var batches: Dictionary = {}
var chunk: Node3D
var grain: NoiseTexture2D

func build(parent: Node3D, length: float, seed_value: int, theme: String = "residential") -> Node3D:
	rng.seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.07
	noise.fractal_octaves = 3
	grain = NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.generate_mipmaps = true
	grain.noise = noise
	var world := Node3D.new()
	world.name = str({"market":"AbandonedMarket","square":"AbandonedSquare","avenue":"AbandonedAvenue","highway":"ClosedHighway"}.get(theme,"WeatheredSuburb"))
	parent.add_child(world)
	var asphalt := Color(0.25,0.26,0.25)
	var grass := Color(0.38,0.35,0.24) if theme == "highway" else Color(0.30,0.34,0.23)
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
		_road_details()
		for side in [-1,1]:
			var sign_x: float = float(side)
			if theme == "highway":
				_highway(sign_x,i)
				continue
			_add(Vector3(sign_x*4.69,0.045,-4),Vector3(0.32,0.25,23.7),pavement)
			_add(Vector3(sign_x*5.37,-0.01,-4),Vector3(1.0,0.16,23.7),Color(0.38,0.39,0.35))
			_add(Vector3(sign_x*6.0,-0.05,-4),Vector3(0.4,0.08,23.6),dirt)
			if theme == "avenue":
				_avenue(sign_x,i)
			elif theme == "market":
				_market(sign_x,i)
			elif theme == "square":
				_square(sign_x,i)
			else:
				_house(sign_x,8.0 if i%2==0 else 9.0,-4.0)
				_yard(sign_x,i)
			if theme not in ["market","avenue"] and i%2==int(side>0):
				_car(Vector3(sign_x*6.6,0.04,-11.0),rng.randf_range(-0.32,0.32))
			if theme not in ["market","avenue"]:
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
	var mat := ShaderMaterial.new()
	mat.shader = Surface
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("grain",grain)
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
		materials[key] = _weathered(color,0.70,0.38)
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
			elif shape == "cylinder":
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = 0.5
				cylinder.bottom_radius = 0.5
				cylinder.height = 1.0
				cylinder.radial_segments = 12
				mesh = cylinder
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
	# Fill the roof gable and align both slopes above the eaves.
	for step in range(4):
		_add(Vector3(x,h+0.11+0.20*step,z),Vector3(4.4,0.24,5.7-1.35*step),wall)
	_add(Vector3(x,h+0.56,z-1.55),Vector3(4.8,0.19,3.45),roof,Vector3(-0.32,0,0))
	_add(Vector3(x,h+0.56,z+1.55),Vector3(4.8,0.19,3.45),roof,Vector3(0.32,0,0))
	_add(Vector3(x,h+1.11,z),Vector3(4.85,0.13,0.21),roof)
	_add(Vector3(x+side*1.25,h+0.84,z-0.8),Vector3(0.55,1.28,0.56),Color(0.38,0.29,0.23))
	var face: float = x-side*2.22
	_add(Vector3(face,0.99,z),Vector3(0.08,1.95,0.94),dark)
	_add(Vector3(face-side*0.07,0.98,z),Vector3(0.05,1.84,0.80),boards)
	_add(Vector3(face-side*0.11,1.01,z+0.29),Vector3(0.06,0.08,0.06),Color(0.54,0.47,0.29))
	for dz in [-2.1,2.1]:
		_add(Vector3(face,1.72,z+float(dz)),Vector3(0.085,0.85,1.10),dark)
		_add(Vector3(face-side*0.06,1.28,z+float(dz)),Vector3(0.24,0.11,1.24),pavement_color())
		_add(Vector3(face-side*0.05,1.72,z+float(dz)),Vector3(0.07,0.83,0.07),boards)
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
	var glass := Color(0.15,0.20,0.21)
	_add(at+basis*Vector3(0,0.42,0),Vector3(1.65,0.60,3.7),body,rotation)
	_add(at+basis*Vector3(0,0.91,0.15),Vector3(1.38,0.48,1.80),glass,rotation)
	_add(at+basis*Vector3(0,1.16,0.15),Vector3(1.45,0.12,1.78),body,rotation)
	_add(at+basis*Vector3(0,0.57,-1.35),Vector3(1.47,0.12,0.73),Color(0.35,0.25,0.18),rotation)
	_add(at+basis*Vector3(0,0.32,-1.9),Vector3(1.72,0.16,0.14),tire,rotation)
	_add(at+basis*Vector3(0,0.32,1.9),Vector3(1.72,0.16,0.14),tire,rotation)
	for sx in [-1,1]:
		for sz in [-1,1]:
			_add(at+basis*Vector3(float(sx)*0.79,0.25,float(sz)*1.14),Vector3(0.55,0.23,0.55),tire,Vector3(0,angle,PI/2),"cylinder")
			_add(at+basis*Vector3(float(sx)*0.92,0.25,float(sz)*1.14),Vector3(0.31,0.04,0.31),Color(0.39,0.40,0.36),Vector3(0,angle,PI/2),"cylinder")
		_add(at+basis*Vector3(float(sx)*0.71,0.90,0.15),Vector3(0.055,0.49,0.13),body,rotation)
		_add(at+basis*Vector3(float(sx)*0.84,0.60,0.36),Vector3(0.05,0.07,0.27),tire,rotation)
		_add(at+basis*Vector3(float(sx)*0.54,0.46,-1.87),Vector3(0.38,0.16,0.08),Color(0.70,0.65,0.48),rotation)
		_add(at+basis*Vector3(float(sx)*0.54,0.46,1.87),Vector3(0.35,0.14,0.08),Color(0.38,0.10,0.08),rotation)

func _tree(at: Vector3, scale_value: float) -> void:
	var trunk := Color(0.32,0.26,0.19)
	_add(at+Vector3(0,1.25*scale_value,0),Vector3(0.27,2.5,0.28)*scale_value,trunk,Vector3(0,0,0.04),"cylinder")
	for branch in [-1,1]:
		_add(at+Vector3(float(branch)*0.27,1.95,0)*scale_value,Vector3(0.14,1.1,0.14)*scale_value,trunk,Vector3(0,0,-float(branch)*0.55),"cylinder")
	for i in range(5):
		var at_top := at+Vector3(float(i-2)*0.37,2.5+float(i%2)*0.48,float(i%3-1)*0.42)*scale_value
		_add(at_top,Vector3(1.5,1.35,1.5)*scale_value,Color(0.25+0.035*float(i),0.34+0.025*float(i),0.18),Vector3.ZERO,"sphere")

func _lamp(at: Vector3, side: float) -> void:
	var metal := Color(0.29,0.30,0.27)
	_add(at+Vector3(0,1.75,0),Vector3(0.12,3.5,0.12),metal)
	_add(at+Vector3(-side*0.5,3.45,0),Vector3(1.1,0.11,0.13),metal)
	_add(at+Vector3(-side,3.36,0),Vector3(0.30,0.13,0.24),Color(0.41,0.40,0.34))

func pavement_color() -> Color:
	return Color(0.47,0.46,0.42)

func _road_details() -> void:
	var dark := Color(0.18,0.19,0.18)
	var patch := Color(0.30,0.31,0.29)
	for i in range(4):
		var z: float = rng.randf_range(-15.0,7.0)
		var x: float = rng.randf_range(-3.8,3.8)
		_add(Vector3(x,0.012,z),Vector3(rng.randf_range(0.40,0.9),0.014,rng.randf_range(0.35,1.15)),patch,Vector3(0,rng.randf()*TAU,0))
		for j in range(3):
			_add(Vector3(x+0.16*j,0.025,z+0.12*j),Vector3(0.36,0.012,0.025),dark,Vector3(0,rng.randf_range(-1.2,1.2),0))
	# Edge paint, worn and irregular, never a gameplay obstacle.
	for side in [-1,1]:
		for j in range(4):
			_add(Vector3(float(side)*4.24,0.017,7.0-j*6.0),Vector3(0.075,0.018,3.2),Color(0.52,0.51,0.46))

func _yard(side: float,index: int) -> void:
	var wood := Color(0.34,0.29,0.22)
	var green := Color(0.29,0.36,0.21)
	for j in range(5):
		var z: float = -15.0+j*2.25
		if (j+index)%4 != 0:
			_add(Vector3(side*7.0,0.48,z),Vector3(0.12,0.95,0.13),wood)
			_add(Vector3(side*7.0,0.63,z+0.9),Vector3(0.08,0.13,1.8),wood,Vector3(rng.randf_range(-0.13,0.13),0,0))
		for leaf in range(3):
			var x: float = side*(6.15+float(leaf)*0.12)
			_add(Vector3(x,0.16,z+0.4),Vector3(0.035,0.35,0.07),green,Vector3(rng.randf_range(-0.4,0.4),rng.randf()*TAU,rng.randf_range(-0.4,0.4)))
	if index%3 == 1:
		_add(Vector3(side*6.2,0.35,1.1),Vector3(0.48,0.70,0.48),Color(0.30,0.27,0.21),Vector3(0,0,0.12),"cylinder")
		_add(Vector3(side*6.2,0.70,1.1),Vector3(0.52,0.07,0.52),Color(0.23,0.24,0.22),Vector3(0,0,0.12),"cylinder")

func _square(side: float,index: int) -> void:
	var paving := Color(0.44,0.43,0.39)
	var concrete := Color(0.52,0.51,0.46)
	var rust := Color(0.34,0.26,0.18)
	var metal := Color(0.23,0.26,0.23)
	# All decorative geometry stays outside the 9 m playable roadway.
	_add(Vector3(side*9.6,0.015,-4),Vector3(7.0,0.12,23.2),paving)
	for j in range(5):
		var z: float = -13.0+j*4.5
		_add(Vector3(side*9.6,0.085,z),Vector3(6.8,0.018,0.06),metal)
		_add(Vector3(side*6.8,0.35,z),Vector3(0.75,0.68,0.75),concrete)
		_add(Vector3(side*6.8,0.68,z),Vector3(0.86,0.09,0.86),rust)
		if j%2 == 0:
			_add(Vector3(side*8.3,0.54,z),Vector3(0.56,0.13,1.95),rust)
			_add(Vector3(side*8.62,0.86,z),Vector3(0.12,0.49,1.95),rust)
			for end in [-1,1]:
				_add(Vector3(side*8.3,0.25,z+float(end)*0.7),Vector3(0.35,0.50,0.12),metal)
	if index%3 == 0:
		# Dry fountain, fractured rim and central stone pedestal.
		var center := Vector3(side*10.5,0,-4)
		_add(center+Vector3(0,0.10,0),Vector3(4.6,0.20,4.6),concrete,Vector3.ZERO,"cylinder")
		_add(center+Vector3(0,0.22,0),Vector3(3.9,0.05,3.9),Color(0.29,0.32,0.27),Vector3.ZERO,"cylinder")
		for i in range(10):
			if i == 3 or i == 7:
				continue
			var angle: float = TAU*float(i)/10.0
			_add(center+Vector3(cos(angle)*2.05,0.40,sin(angle)*2.05),Vector3(0.38,0.42,1.25),concrete,Vector3(0,-angle,0))
		_add(center+Vector3(0,0.64,0),Vector3(0.65,1.0,0.65),concrete,Vector3.ZERO,"cylinder")
		_add(center+Vector3(0,1.18,0),Vector3(1.6,0.23,1.6),concrete,Vector3.ZERO,"cylinder")
	elif index%3 == 1:
		var center := Vector3(side*10.6,0,-5)
		_add(center+Vector3(0,1.15,0),Vector3(2.9,2.3,3.5),Color(0.43,0.39,0.30))
		_add(center+Vector3(0,2.38,0),Vector3(3.3,0.20,3.9),rust)
		_add(center+Vector3(-side*1.49,1.45,0),Vector3(0.08,0.92,2.6),metal)
		for j in range(6):
			_add(center+Vector3(-side*1.55,1.03+j*0.16,0),Vector3(0.09,0.08,2.65),rust)
	else:
		for j in range(3):
			_tree(Vector3(side*(10.0+j%2*1.3),0,-9+j*4.0),1.0)
		_add(Vector3(side*10.8,0.20,-4),Vector3(4.8,0.38,6.0),Color(0.32,0.36,0.25))
		# Abandoned playground frame, low-cost geometry outside the track.
		var play_at := Vector3(side*12.1,0.39,0.7)
		for leg in [-1,1]:
			_add(play_at+Vector3(float(leg)*0.82,0.85,0),Vector3(0.11,1.8,0.11),rust,Vector3(0,0,float(leg)*0.18),"cylinder")
		_add(play_at+Vector3(0,1.70,0),Vector3(1.70,0.11,0.11),rust)
		for chain in [-1,1]:
			_add(play_at+Vector3(float(chain)*0.26,1.04,0),Vector3(0.035,1.12,0.035),metal,Vector3.ZERO,"cylinder")
		_add(play_at+Vector3(0,0.46,0),Vector3(0.65,0.09,0.29),rust)

# Commercial frontage on one side, parking and loading areas on the other.
func _market(side: float,index: int) -> void:
	var asphalt := Color(0.24,0.25,0.24)
	var concrete := Color(0.53,0.51,0.45)
	var dark := Color(0.17,0.20,0.19)
	var rust := Color(0.40,0.27,0.18)
	var faded := Color(0.38,0.46,0.30)
	var paint := Color(0.64,0.61,0.50)
	_add(Vector3(side*12.0,0.015,-4),Vector3(11.0,0.12,23.6),asphalt)
	if side < 0.0:
		var center := Vector3(side*13.4,0,-4)
		_add(center+Vector3(0,2.0,0),Vector3(7.4,4.0,22.0),concrete)
		_add(center+Vector3(0,4.10,0),Vector3(7.8,0.20,22.5),dark)
		var face: float = center.x-side*3.72
		_add(Vector3(face-side*0.12,3.30,-4),Vector3(0.24,0.90,21.6),faded)
		_add(Vector3(face-side*0.66,2.77,-4),Vector3(1.55,0.15,21.0),rust)
		for post in range(5):
			_add(Vector3(face-side*1.18,1.36,-13.0+post*4.5),Vector3(0.14,2.72,0.14),dark)
		for bay in range(4):
			var z: float = -12.0+5.1*bay
			_add(Vector3(face-side*0.04,1.45,z),Vector3(0.12,2.35,4.1),dark)
			if (bay+index)%3 != 0:
				for shutter in range(7):
					_add(Vector3(face-side*0.12,0.55+0.29*shutter,z),Vector3(0.10,0.24,4.03),rust)
			else:
				_add(Vector3(face-side*0.12,1.45,z),Vector3(0.08,2.35,0.10),concrete)
				_add(Vector3(face-side*0.12,1.65,z),Vector3(0.09,0.09,4.05),concrete)
		if index%4 == 0:
			var sign_label := Label3D.new()
			sign_label.text = "MERCADO"
			sign_label.font_size = 64
			sign_label.pixel_size = 0.018
			sign_label.modulate = Color(0.79,0.76,0.61)
			sign_label.outline_size = 5
			sign_label.position = Vector3(face-side*0.30,3.32,-4)
			sign_label.rotation.y = PI/2
			chunk.add_child(sign_label)
		for j in range(3):
			var z: float = -12.0+7.0*j
			_add(Vector3(side*7.0,0.18,z),Vector3(0.90,0.22,0.70),rust)
			_add(Vector3(side*7.0,0.48,z),Vector3(0.72,0.38,0.55),Color(0.46,0.39,0.28))
	else:
		# Marked parking bays, abandoned vehicles and grouped carts.
		for bay in range(6):
			var z: float = -14.0+4.0*bay
			_add(Vector3(side*9.6,0.09,z),Vector3(5.3,0.018,0.09),paint)
			_add(Vector3(side*12.3,0.17,z+1.8),Vector3(0.25,0.20,2.6),concrete)
			if (index+bay)%4 == 0:
				_car(Vector3(side*9.5,0.07,z+1.8),PI/2+rng.randf_range(-0.15,0.15))
		_add(Vector3(side*15.0,0.18,-4),Vector3(2.0,0.32,17.0),concrete)
		for j in range(3):
			_tree(Vector3(side*15.0,0.30,-10.0+6.0*j),0.85)
		for j in range(3):
			var cart := Vector3(side*6.7,0.10,-13.0+0.85*j)
			_add(cart+Vector3(0,0.42,0),Vector3(0.62,0.14,0.90),dark)
			for edge in [-1,1]:
				_add(cart+Vector3(float(edge)*0.30,0.67,0),Vector3(0.06,0.50,0.90),rust)
				_add(cart+Vector3(0,0.67,float(edge)*0.42),Vector3(0.60,0.50,0.06),rust)
			for sx in [-1,1]:
				for sz in [-1,1]:
					_add(cart+Vector3(float(sx)*0.24,0.12,float(sz)*0.33),Vector3(0.18,0.08,0.18),dark,Vector3(0,0,PI/2),"cylinder")

func _avenue(side: float,index: int) -> void:
	var wall := Color(0.47,0.45,0.40)
	var metal := Color(0.23,0.25,0.24)
	var concrete := Color(0.42,0.42,0.39)
	var glass := Color(0.15,0.19,0.19)
	var rust := Color(0.39,0.27,0.20)
	var x: float = side*13.2
	var height: float = 5.0+float((index+int(side>0))%3)*1.5
	_add(Vector3(x,height*0.5,-4),Vector3(7.1,height,20.2),wall)
	_add(Vector3(x,height+0.12,-4),Vector3(7.4,0.24,20.6),metal)
	var front: float = x-side*3.60
	for column in range(5):
		var z: float = -12.0+4.0*column
		_add(Vector3(front-side*0.10,1.35,z),Vector3(0.12,2.7,3.4),glass)
		_add(Vector3(front-side*0.18,1.35,z),Vector3(0.12,2.7,0.10),concrete)
		for floor_index in range(1,floori(height/2.5)):
			var y: float = float(floor_index)*2.5+0.85
			_add(Vector3(front-side*0.06,y,z),Vector3(0.12,1.2,2.7),glass)
			_add(Vector3(front-side*0.15,y-0.66,z),Vector3(0.28,0.14,2.9),concrete)
			if (index+column+floor_index)%3==0:
				_add(Vector3(front-side*0.14,y,z),Vector3(0.09,1.45,0.16),rust,Vector3(0,0,0.12))
	_add(Vector3(front-side*0.6,2.86,-4),Vector3(1.30,0.22,20.2),rust)
	# Keep every roadside vehicle clear of the playable road.
	if (index+int(side>0))%3 == 0:
		_large_vehicle(Vector3(side*7.8,0.04,-6),true)
	elif (index+int(side>0))%3 == 1:
		_large_vehicle(Vector3(side*7.8,0.04,-6),false)
	else:
		_car(Vector3(side*7.6,0.04,-8),0.10)
		_car(Vector3(side*7.7,0.04,1.5),-0.13)
	if index%3 == 0:
		var post := Vector3(side*5.95,0,-13.2)
		_add(post+Vector3(0,1.65,0),Vector3(0.12,3.3,0.12),metal,Vector3.ZERO,"cylinder")
		_add(post+Vector3(0,3.2,0),Vector3(0.36,0.90,0.36),metal)
		for i in range(3):
			var lens: Color = [Color(0.42,0.12,0.09),Color(0.46,0.36,0.14),Color(0.16,0.30,0.17)][i]
			_add(post+Vector3(0,3.47-0.27*i,0.20),Vector3(0.22,0.22,0.05),lens,Vector3(PI/2,0,0),"cylinder")
	if index%4 == 0:
		for i in range(4):
			_add(Vector3(side*6.0,0.36,2.5+i*0.95),Vector3(0.38,0.72,0.38),concrete)
			_add(Vector3(side*6.0,0.70,2.5+i*0.95),Vector3(0.42,0.09,0.42),rust)

func _large_vehicle(at: Vector3,bus: bool) -> void:
	var body := Color(0.46,0.49,0.37) if bus else Color(0.45,0.31,0.23)
	var dark := Color(0.13,0.15,0.14)
	var glass := Color(0.16,0.20,0.20)
	var length: float = 8.4 if bus else 6.8
	_add(at+Vector3(0,0.80,0),Vector3(2.25,1.15,length),body)
	if bus:
		_add(at+Vector3(0,1.80,0),Vector3(2.20,1.20,length-0.20),body)
		_add(at+Vector3(0,2.47,0),Vector3(2.25,0.20,length-0.12),body)
		for side in [-1,1]:
			for i in range(6):
				_add(at+Vector3(float(side)*1.12,1.88,-3.15+1.25*i),Vector3(0.05,0.82,1.05),glass)
		_add(at+Vector3(0,1.82,-length/2),Vector3(1.93,0.90,0.06),glass)
	else:
		_add(at+Vector3(0,1.88,0.85),Vector3(2.30,2.12,length-2.1),Color(0.40,0.42,0.38))
		_add(at+Vector3(0,1.64,-2.36),Vector3(2.18,1.24,1.95),body)
		_add(at+Vector3(0,1.85,-3.35),Vector3(1.87,0.68,0.07),glass)
		for i in range(7):
			for side in [-1,1]:
				_add(at+Vector3(float(side)*1.16,1.88,-1.15+0.63*i),Vector3(0.06,2.0,0.08),dark)
	for side in [-1,1]:
		for axle in [-1,1]:
			_add(at+Vector3(float(side)*1.07,0.39,float(axle)*length*0.32),Vector3(0.79,0.27,0.79),dark,Vector3(0,0,PI/2),"cylinder")
			_add(at+Vector3(float(side)*1.23,0.39,float(axle)*length*0.32),Vector3(0.39,0.04,0.39),Color(0.39,0.39,0.35),Vector3(0,0,PI/2),"cylinder")
		_add(at+Vector3(float(side)*0.77,0.80,-length/2-0.03),Vector3(0.34,0.22,0.07),Color(0.68,0.65,0.51))
	_add(at+Vector3(0,0.46,-length/2),Vector3(2.30,0.21,0.15),dark)

func _highway(side: float,index: int) -> void:
	var dirt := Color(0.43,0.36,0.25)
	var steel := Color(0.37,0.39,0.37)
	var rust := Color(0.32,0.24,0.18)
	_add(Vector3(side*5.6,0.005,-4),Vector3(2.2,0.11,23.8),dirt)
	for j in range(6):
		var z: float = -14.0+4.0*j
		_add(Vector3(side*6.55,0.38,z),Vector3(0.12,0.76,0.14),rust)
		_add(Vector3(side*6.55,0.62,z+1.9),Vector3(0.14,0.25,3.82),steel)
		_add(Vector3(side*6.45,0.68,z),Vector3(0.08,0.09,0.17),Color(0.65,0.62,0.45))
	for j in range(5):
		var z: float = -14.0+j*4.6
		var x: float = side*rng.randf_range(11.0,16.0)
		_tree(Vector3(x,0,z),rng.randf_range(0.85,1.5))
		_add(Vector3(side*rng.randf_range(7.2,10.0),0.14,z),Vector3(0.7,0.35,0.55),Color(0.34,0.39,0.22),Vector3.ZERO,"sphere")
	if (index+int(side>0))%4 == 0:
		_large_vehicle(Vector3(side*8.4,0.04,-6),false)
	elif (index+int(side>0))%4 == 2:
		_car(Vector3(side*8.2,0.04,-7),0.18)
	if index%6 == 0:
		var sign_at := Vector3(side*8.0,0,4)
		_add(sign_at+Vector3(0,1.35,0),Vector3(0.12,2.7,0.12),steel,Vector3.ZERO,"cylinder")
		_add(sign_at+Vector3(0,2.65,0),Vector3(2.1,1.0,0.13),Color(0.24,0.36,0.29))
		var board := Label3D.new()
		board.text = "RODOVIA\nINTERDITADA"
		board.font_size = 48
		board.pixel_size = 0.009
		board.outline_size = 4
		board.position = sign_at+Vector3(0,2.65,0.08)
		chunk.add_child(board)
