extends Node3D

# Short-lived, bounded combat visuals. No gameplay damage is calculated here.
const MAX_PARTICLES := 96
const MAX_BODIES := 10
const MAX_STAINS := 18
var rng := RandomNumberGenerator.new()
var particles: Array[Dictionary] = []
var bodies: Array[Dictionary] = []
var stains: Array[Dictionary] = []
var particle_mesh := BoxMesh.new()
var stain_mesh := CylinderMesh.new()
var materials: Dictionary = {}

func _ready() -> void:
	rng.randomize()
	particle_mesh.size = Vector3.ONE
	stain_mesh.top_radius = 0.5
	stain_mesh.bottom_radius = 0.5
	stain_mesh.height = 0.012
	stain_mesh.radial_segments = 10

func _material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var key: String = color.to_html() + str(glow)
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.95
		if glow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = mat
	return materials[key]

func _piece(at: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = particle_mesh
	node.material_override = _material(color,glow)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at
	node.scale = size
	return node

func _emit(at: Vector3, velocity: Vector3, life: float, size: Vector3, color: Color, gravity: float, glow: bool = false) -> void:
	if particles.size() >= MAX_PARTICLES:
		return
	var node := _piece(at,size,color,glow)
	particles.append({"node":node,"velocity":velocity,"life":life,"gravity":gravity,"scale":size,"duration":life})

func shot(origin: Vector3, target: Vector3) -> void:
	var direction: Vector3 = (target-origin).normalized()
	for i in range(4):
		_emit(origin+direction*0.07,direction*rng.randf_range(0.5,2.0),0.055,Vector3(0.14,0.12,0.20),Color(1.0,0.75,0.24),0.0,true)
	_emit(origin+direction*0.18,direction*0.7+Vector3.UP*0.35,0.32,Vector3(0.12,0.12,0.12),Color(0.39,0.40,0.37),0.0)
	_emit(origin,Vector3(0.9,1.2,0),0.40,Vector3(0.045,0.035,0.085),Color(0.67,0.47,0.20),8.0)

func impact(at: Vector3, direction: Vector3, lethal: bool) -> void:
	for i in range(13 if lethal else 6):
		var velocity: Vector3 = direction*rng.randf_range(0.4,1.8)+Vector3(rng.randf_range(-0.9,0.9),rng.randf_range(0.4,1.7),rng.randf_range(-0.9,0.9))
		var size: float = rng.randf_range(0.035,0.08)
		_emit(at,velocity,rng.randf_range(0.22,0.46),Vector3.ONE*size,Color(0.34,0.055,0.045),6.0)
	if lethal:
		_stain(Vector3(at.x,0.028,at.z))

func _stain(at: Vector3) -> void:
	if stains.size() >= MAX_STAINS:
		var old: Dictionary = stains.pop_front()
		_dispose(old["node"])
	var node := MeshInstance3D.new()
	node.mesh = stain_mesh
	node.material_override = _material(Color(0.25,0.06,0.045))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at
	node.scale = Vector3(rng.randf_range(0.35,0.75),1,rng.randf_range(0.35,0.75))
	stains.append({"node":node,"life":8.0})

func fall(body: Node3D, direction: Vector3, rig: Dictionary = {}, kind: String = "") -> void:
	if bodies.size() >= MAX_BODIES:
		var old: Dictionary = bodies.pop_front()
		_dispose(old["node"])
	body.reparent(self,true)
	var angle: float = 1.5 if direction.z >= 0.0 else -1.5
	bodies.append({"node":body,"age":0.0,"angle":angle,"drift":Vector3(direction.x,0,direction.z)*0.7,"start_y":body.position.y,"rig":rig,"kind":kind,"duration":0.58 if kind == "brute" or kind == "boss" else 0.42,"side":clampf(direction.x*0.38,-0.38,0.38)})

func _dispose(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()

func advance(delta: float, player_z: float) -> void:
	for i in range(particles.size()-1,-1,-1):
		var p: Dictionary = particles[i]
		var node: MeshInstance3D = p["node"]
		p["life"] = float(p["life"])-delta
		if float(p["life"]) <= 0.0:
			_dispose(node)
			particles.remove_at(i)
			continue
		var velocity: Vector3 = p["velocity"]
		velocity.y -= float(p["gravity"])*delta
		p["velocity"] = velocity
		node.position += velocity*delta
		node.scale = p["scale"] * clampf(float(p["life"])/float(p["duration"]),0.15,1.0)
	for i in range(bodies.size()-1,-1,-1):
		var b: Dictionary = bodies[i]
		var node: Node3D = b["node"]
		b["age"] = float(b["age"])+delta
		var t: float = clampf(float(b["age"])/float(b["duration"]),0.0,1.0)
		var ease: float = t*t
		var crawler: bool = b["kind"] == "crawler"
		node.rotation.x = (0.16 if crawler else float(b["angle"]))*ease
		node.rotation.z = float(b["side"])*ease
		node.position.y = float(b["start_y"])+(0.015 if crawler else 0.15)*ease
		var rig: Dictionary = b["rig"]
		if not rig.is_empty():
			for arm in rig.get("arms",[]):
				arm.rotation.x = lerpf(arm.rotation.x,0.12,minf(delta*7.0,1.0))
			for knee in rig.get("knees",[]):
				knee.rotation.x = lerpf(knee.rotation.x,-0.25,minf(delta*5.0,1.0))
		if t < 1.0:
			node.position += b["drift"]*delta
		if float(b["age"]) >= 5.0 or node.global_position.z > player_z+12.0:
			_dispose(node)
			bodies.remove_at(i)
	for i in range(stains.size()-1,-1,-1):
		var s: Dictionary = stains[i]
		s["life"] = float(s["life"])-delta
		var node: Node3D = s["node"]
		if float(s["life"]) <= 0.0 or node.global_position.z > player_z+12.0:
			_dispose(node)
			stains.remove_at(i)
