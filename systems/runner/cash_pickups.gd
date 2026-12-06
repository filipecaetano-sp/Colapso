extends Node3D
const RADIUS := 0.82
const VALUE := 5
var pickups: Array[Dictionary] = []
var collected := 0
var rng := RandomNumberGenerator.new()

func build(duration: float, speed: float, seed_value: int) -> void:
	rng.seed = seed_value
	# Three notes between each gate and obstacle sequence, never on the obstacle.
	var time := 6.0
	while time < duration-5.0:
		var x := rng.randf_range(-3.2,3.2)
		for i in range(3):
			if time+0.45*i < duration-4.0:
				spawn(Vector3(x,0.15,-(time+0.45*i)*speed),VALUE)
		time += 11.0

func spawn(at: Vector3, value: int) -> void:
	var node := Node3D.new()
	add_child(node)
	node.position = at
	# Stylized fictional bills, visible from the elevated camera.
	var base := BoxMesh.new()
	base.size = Vector3(0.68,0.08,0.39)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.39,0.65,0.33)
	paper.emission_enabled = true
	paper.emission = Color(0.13,0.25,0.09)
	var mesh := MeshInstance3D.new()
	mesh.mesh = base
	mesh.material_override = paper
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mesh)
	var band := MeshInstance3D.new()
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(0.16,0.09,0.40)
	band.mesh = band_mesh
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.83,0.82,0.62)
	band.material_override = band_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(band)
	var label := Label3D.new()
	label.text = "$"
	label.font_size = 64
	label.pixel_size = 0.008
	label.outline_size = 5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.38
	node.add_child(label)
	pickups.append({"node":node,"value":maxi(1,value),"x":at.x,"z":at.z})

func advance(previous: Vector3, current: Vector3, time: float) -> int:
	var earned := 0
	for i in range(pickups.size()-1,-1,-1):
		var item: Dictionary = pickups[i]
		var node: Node3D = item["node"]
		node.rotation.y = time*1.4
		node.position.y = 0.15+sin(time*3.2+float(i))*0.05
		var z: float = float(item["z"])
		# Swept segment prevents missed collections at low frame rates.
		if z <= previous.z+RADIUS and z >= current.z-RADIUS:
			var fraction: float = clampf((previous.z-z)/maxf(previous.z-current.z,0.0001),0.0,1.0)
			var x: float = lerpf(previous.x,current.x,fraction)
			if absf(x-float(item["x"])) <= RADIUS:
				earned += int(item["value"])
				node.queue_free()
				pickups.remove_at(i)
				continue
		if z > current.z+3.0:
			node.queue_free()
			pickups.remove_at(i)
	collected += earned
	return earned
