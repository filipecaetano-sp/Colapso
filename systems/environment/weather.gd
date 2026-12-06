extends Node3D
# Visual-only weather. Fixed pool, no collisions and no gameplay penalties.
const COUNT := 112
const DUST_COUNT := 28
var rng := RandomNumberGenerator.new()
var mode := "clear"
var intensity := 0.0
var target_intensity := 0.0
var wind := 0.0
var next_change := 18.0
var elapsed := 0.0
var rain: MultiMeshInstance3D
var dust: MultiMeshInstance3D
var rain_positions: Array[Vector3] = []
var dust_positions: Array[Vector3] = []
var environment: Environment
var sun: DirectionalLight3D

func setup(env: Environment, light: DirectionalLight3D, seed_value: int) -> void:
	environment = env
	sun = light
	rng.seed = seed_value
	rain = _pool(COUNT,Color(0.64,0.74,0.81,0.48))
	dust = _pool(DUST_COUNT,Color(0.60,0.54,0.39,0.42))
	for i in range(COUNT):
		rain_positions.append(_random_position(8.0))
	for i in range(DUST_COUNT):
		dust_positions.append(_random_position(1.4))
	set_weather(["clear","wind","rain"][rng.randi_range(0,2)])
	advance(0.0,Vector3.ZERO)

func _pool(count: int, color: Color) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	multi.mesh = mesh
	multi.instance_count = count
	node.multimesh = multi
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _random_position(height: float) -> Vector3:
	return Vector3(rng.randf_range(-7,7),rng.randf_range(0.1,height),rng.randf_range(-28,6))

func set_weather(value: String) -> void:
	mode = value if value in ["clear","wind","rain"] else "clear"
	target_intensity = 1.0 if mode != "clear" else 0.0
	wind = rng.randf_range(0.9,2.4) * (-1.0 if rng.randf()<0.5 else 1.0)

func advance(delta: float, center: Vector3) -> void:
	elapsed += delta
	if elapsed >= next_change:
		next_change = elapsed+rng.randf_range(18.0,30.0)
		set_weather(["clear","wind","rain"][rng.randi_range(0,2)])
	intensity = move_toward(intensity,target_intensity,delta*0.55)
	position = Vector3(0,0,center.z)
	var raining: bool = mode == "rain"
	var dusty: bool = mode == "wind"
	rain.visible = raining and intensity > 0.01
	dust.visible = dusty and intensity > 0.01
	rain.multimesh.visible_instance_count = roundi(COUNT*intensity) if raining else 0
	dust.multimesh.visible_instance_count = roundi(DUST_COUNT*intensity) if dusty else 0
	if rain.visible:
		for i in range(COUNT):
			var p: Vector3 = rain_positions[i]
			p += Vector3(wind,-13.0,3.0)*delta
			if p.y < 0 or absf(p.x)>7 or p.z>6:
				p = _random_position(8.0)
				p.y = 8.0
			rain_positions[i] = p
			var basis := Basis(Vector3.FORWARD,wind/13.0).scaled_local(Vector3(0.018,0.48,0.018))
			rain.multimesh.set_instance_transform(i,Transform3D(basis,p))
	if dust.visible:
		for i in range(DUST_COUNT):
			var p: Vector3 = dust_positions[i]
			p += Vector3(wind*1.8,sin(elapsed+i)*0.12,2.0)*delta
			if absf(p.x)>7 or p.z>6:
				p = _random_position(1.4)
			dust_positions[i] = p
			dust.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled_local(Vector3(0.09,0.035,0.05)),p))
	var storm: float = intensity if raining else 0.0
	environment.fog_density = lerpf(0.012,0.023,storm)
	sun.light_energy = lerpf(1.15,0.65,storm)
