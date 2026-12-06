extends Node3D
const Catalog = preload("res://systems/loot_catalog.gd")
const MAX_DROPS := 32
const RADIUS := 1.15
var rng := RandomNumberGenerator.new()
var drops: Array[Dictionary] = []
var bag: Dictionary = Catalog.empty()
var meshes: Dictionary = {}
var materials: Dictionary = {}
var recent := ""

func _ready() -> void:
	rng.randomize()

func roll_drop(kind: String, stage: int, at: Vector3) -> void:
	var result: Dictionary = Catalog.roll(rng,kind,stage)
	if not result.is_empty():
		spawn(str(result["id"]),int(result["count"]),at)

func spawn(id: String,count: int,at: Vector3) -> void:
	if not Catalog.ITEMS.has(id) or count <= 0:
		return
	if drops.size() >= MAX_DROPS:
		var removed: Dictionary = drops.pop_front()
		removed["node"].queue_free()
	var node := Node3D.new()
	add_child(node)
	node.position = Vector3(clampf(at.x,-3.8,3.8),0.18,at.z)
	var spec: Dictionary = Catalog.ITEMS[id]
	var color: Color = spec["color"]
	if not meshes.has(id):
		var mesh: PrimitiveMesh
		if id in ["iron","copper","parts"]:
			var ring := CylinderMesh.new()
			ring.top_radius = 0.22
			ring.bottom_radius = 0.22
			ring.height = 0.14
			ring.radial_segments = 8
			mesh = ring
		else:
			var box := BoxMesh.new()
			box.size = Vector3(0.44,0.13,0.28)
			mesh = box
		meshes[id] = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.45 if id != "blueprint" else 0.0
		mat.roughness = 0.65
		mat.emission_enabled = true
		mat.emission = color*0.16
		materials[id] = mat
	var prop := MeshInstance3D.new()
	prop.mesh = meshes[id]
	prop.material_override = materials[id]
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(prop)
	var label := Label3D.new()
	label.text = str(spec["short"])
	label.modulate = color.lightened(0.3)
	label.font_size = 48
	label.pixel_size = 0.006
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.32
	node.add_child(label)
	drops.append({"node":node,"id":id,"count":count,"x":node.position.x,"z":at.z})

func advance(previous: Vector3,current: Vector3,time: float) -> int:
	var earned := 0
	recent = ""
	for i in range(drops.size()-1,-1,-1):
		var item: Dictionary = drops[i]
		var node: Node3D = item["node"]
		node.rotation.y = time*1.8
		node.position.y = 0.18+sin(time*4.0+i)*0.055
		var z: float = float(item["z"])
		if z <= previous.z+RADIUS and z >= current.z-RADIUS:
			var fraction: float = clampf((previous.z-z)/maxf(previous.z-current.z,0.0001),0.0,1.0)
			var x: float = lerpf(previous.x,current.x,fraction)
			if absf(x-float(item["x"])) <= RADIUS:
				var id: String = item["id"]
				var count: int = item["count"]
				bag[id] += count
				earned += count
				recent = "+%d %s" % [count,Catalog.ITEMS[id]["label"]]
				node.queue_free()
				drops.remove_at(i)
				continue
		if z > current.z+3.0:
			node.queue_free()
			drops.remove_at(i)
	return earned
