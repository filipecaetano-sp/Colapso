extends RefCounted
# Lightweight articulated stand-ins. Final meshes and recorded audio are separate milestones.
const Surface = preload("res://systems/runner/actor_surface.gd")

static func part(parent: Node3D, at: Vector3, size: Vector3, color: Color, rounded: bool = false, shape: String = "", surface: String = "fabric") -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Surface.mesh(shape if not shape.is_empty() else ("round" if rounded else "box"))
	n.scale = size
	n.material_override = Surface.material(color,surface)
	parent.add_child(n)
	n.position = at
	return n

static func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

static func build(parent: Node3D, infected: bool, variant: int = 0) -> Dictionary:
	var torso := pivot(parent,Vector3(0,0.88,0))
	var skin := Color(0.53,0.56,0.40) if infected else Color(0.65,0.49,0.36)
	var cloth: Color = [Color(0.37,0.35,0.27),Color(0.40,0.23,0.18),Color(0.34,0.37,0.40)][variant%3] if infected else Color(0.27,0.34,0.23)
	var pants := Color(0.26,0.27,0.24)
	var boots := Color(0.13,0.14,0.12)
	part(torso,Vector3(0,0.24,0),Vector3(0.58,0.65,0.36),cloth,true,"torso")
	part(torso,Vector3(0,0.57,0),Vector3(0.19,0.22,0.19),skin,true,"limb","skin")
	part(torso,Vector3(0,0.73,0),Vector3(0.30,0.34,0.29),skin,true,"head","skin")
	part(torso,Vector3(0,0.82,0.015),Vector3(0.30,0.16,0.29),Color(0.18,0.17,0.14),true)
	part(torso,Vector3(0,0.01,0),Vector3(0.46,0.15,0.33),pants,true,"limb")
	var face_dir: float = 1.0 if infected else -1.0
	part(torso,Vector3(0,0.70,face_dir*0.145),Vector3(0.065,0.09,0.075),skin,true,"round","skin")
	for side in [-1,1]:
		part(torso,Vector3(float(side)*0.070,0.76,face_dir*0.135),Vector3(0.052,0.028,0.025),Color(0.17,0.18,0.14))
	if infected:
		part(torso,Vector3(0.10,0.35,0.17),Vector3(0.16,0.26,0.025),Color(0.33,0.10,0.08))
	else:
		part(torso,Vector3(0,0.27,0.24),Vector3(0.44,0.48,0.23),Color(0.32,0.28,0.20),true)
		part(torso,Vector3(0,0.12,0.36),Vector3(0.30,0.19,0.06),Color(0.44,0.39,0.28))
		part(torso,Vector3(0,0.50,0),Vector3(0.38,0.09,0.32),Color(0.20,0.23,0.17))
		for side in [-1,1]:
			part(torso,Vector3(float(side)*0.16,0.30,-0.19),Vector3(0.055,0.46,0.035),Color(0.15,0.19,0.14),false,"box","leather")
		part(torso,Vector3(0,0.18,0.38),Vector3(0.30,0.035,0.025),Color(0.17,0.18,0.13),false,"box","leather")
	var legs: Array[Node3D] = []
	var arms: Array[Node3D] = []
	var knees: Array[Node3D] = []
	var elbows: Array[Node3D] = []
	for side in [-1,1]:
		var leg := pivot(parent,Vector3(float(side)*0.15,0.85,0))
		part(leg,Vector3(0,-0.21,0),Vector3(0.23,0.46,0.25),pants,true,"limb")
		var knee := pivot(leg,Vector3(0,-0.42,0))
		part(knee,Vector3(0,-0.17,0),Vector3(0.19,0.38,0.21),pants,true,"limb")
		part(knee,Vector3(0,-0.34,-0.07 if not infected else 0.07),Vector3(0.21,0.18,0.32),boots,false,"box","leather")
		if not infected:
			part(knee,Vector3(0,-0.04,-0.105),Vector3(0.15,0.15,0.06),Color(0.18,0.20,0.17),true,"round","leather")
		knees.append(knee)
		legs.append(leg)
		var arm := pivot(torso,Vector3(float(side)*0.29,0.43,0))
		part(arm,Vector3(0,-0.14,0),Vector3(0.20,0.33,0.21),cloth,true,"limb")
		var elbow := pivot(arm,Vector3(0,-0.29,0))
		part(elbow,Vector3(0,-0.12,0),Vector3(0.16,0.27,0.17),skin,true,"limb","skin")
		part(elbow,Vector3(0,-0.26,0),Vector3(0.15,0.17,0.16),skin if infected else boots,true)
		elbows.append(elbow)
		arms.append(arm)
	var gun := pivot(torso,Vector3(0.31,0.20,-0.32))
	if not infected:
		weapon(gun,"PISTOLA")
	return {"torso":torso,"legs":legs,"arms":arms,"knees":knees,"elbows":elbows,"gun":gun}

static func weapon(gun: Node3D, kind: String) -> void:
	for child in gun.get_children():
		gun.remove_child(child)
		child.queue_free()
	var metal := Color(0.14,0.16,0.16)
	var grip := Color(0.24,0.22,0.19)
	if kind == "ESCOPETA":
		part(gun,Vector3(0,0,-0.12),Vector3(0.15,0.17,0.42),metal,false,"box","metal")
		part(gun,Vector3(0,0,-0.52),Vector3(0.085,0.085,0.54),metal,false,"box","metal")
		part(gun,Vector3(0,-0.075,-0.45),Vector3(0.075,0.07,0.44),metal,false,"box","metal")
		part(gun,Vector3(0,-0.065,-0.40),Vector3(0.16,0.13,0.24),grip,false,"box","leather")
		part(gun,Vector3(0,0,0.30),Vector3(0.13,0.18,0.37),grip,false,"box","leather")
		part(gun,Vector3(0,0,-0.79),Vector3(0.10,0.10,0.04),metal,false,"box","metal")
	elif kind == "SMG":
		part(gun,Vector3(0,0,-0.14),Vector3(0.14,0.19,0.43),metal,false,"box","metal")
		part(gun,Vector3(0,0,-0.43),Vector3(0.07,0.07,0.20),metal,false,"box","metal")
		part(gun,Vector3(0,-0.17,-0.16),Vector3(0.095,0.28,0.11),metal,false,"box","metal")
		part(gun,Vector3(0,0.035,0.22),Vector3(0.10,0.10,0.28),grip,false,"box","leather")
		part(gun,Vector3(0,0.115,-0.16),Vector3(0.09,0.045,0.29),grip,false,"box","leather")
	elif kind in ["FUZIL","RIFLE DE PRECISÃO"]:
		var precision: bool = kind == "RIFLE DE PRECISÃO"
		var length: float = 0.98 if precision else 0.79
		var finish := Color(0.20,0.23,0.17) if precision else Color(0.25,0.22,0.16)
		part(gun,Vector3(0,0,-0.15),Vector3(0.17,0.18,0.46),metal,false,"box","metal")
		part(gun,Vector3(0,0,-0.45),Vector3(0.14,0.14,0.30),finish,false,"box","leather")
		part(gun,Vector3(0,0,-(length+0.52)*0.5),Vector3(0.065,0.065,length-0.52),metal,false,"box","metal")
		part(gun,Vector3(0,0.01,0.27),Vector3(0.12,0.17,0.35),finish,false,"box","leather")
		part(gun,Vector3(0,-0.15,-0.15),Vector3(0.10,0.22 if precision else 0.29,0.12),metal,false,"box","metal")
		if precision:
			part(gun,Vector3(0,0.15,-0.15),Vector3(0.11,0.09,0.32),metal,true,"round","metal")
		else:
			part(gun,Vector3(0,0.13,-0.15),Vector3(0.08,0.07,0.09),metal,false,"box","metal")
	else:
		_pistol(gun,Vector3.ZERO)
		if kind == "PISTOLA DUPLA":
			_pistol(gun,Vector3(-0.56,0,0))
	part(gun,Vector3(0,-0.10,0.04),Vector3(0.10,0.18,0.10),grip,false,"box","leather")

static func _pistol(gun: Node3D, offset: Vector3) -> void:
	var steel := Color(0.19,0.20,0.20)
	part(gun,offset+Vector3(0,0,-0.10),Vector3(0.12,0.105,0.29),steel,false,"box","metal")
	part(gun,offset+Vector3(0,-0.07,-0.03),Vector3(0.10,0.08,0.21),Color(0.12,0.13,0.12))
	part(gun,offset+Vector3(0,-0.14,0.045),Vector3(0.09,0.18,0.10),Color(0.23,0.22,0.19))
	part(gun,offset+Vector3(0,0.065,-0.20),Vector3(0.035,0.025,0.045),Color(0.10,0.11,0.10))

static func animate(rig: Dictionary, time: float, infected: bool, speed: float, lean: float = 0.0) -> void:
	var cycle: float = time * (7.0 + speed*0.7)
	var swing: float = sin(cycle)
	var legs: Array = rig["legs"]
	var arms: Array = rig["arms"]
	var knees: Array = rig["knees"]
	var elbows: Array = rig["elbows"]
	var torso: Node3D = rig["torso"]
	var stride: float = clampf(speed/5.6,0.28,1.0)
	legs[0].rotation.x = swing*0.58*stride
	legs[1].rotation.x = -swing*0.58*stride
	var bend_sign: float = -1.0 if infected else 1.0
	knees[0].rotation.x = bend_sign*(0.10+maxf(0.0,-swing)*0.75*stride)
	knees[1].rotation.x = bend_sign*(0.10+maxf(0.0,swing)*0.75*stride)
	elbows[0].rotation.x = -0.18 if infected else -0.40
	elbows[1].rotation.x = -0.24 if infected else -0.45
	arms[0].rotation.x = (1.1+swing*0.24) if infected else -0.85+swing*0.12
	arms[1].rotation.x = (1.2-swing*0.20) if infected else -1.0
	torso.position.y = 0.88 + absf(swing)*0.045
	torso.rotation.z = clampf(lean*0.06,-0.15,0.15)
	torso.rotation.x = 0.12 if not infected else -0.08

# Low silhouette, alternating arm pulls, trailing legs. Faces +Z like other infected.
static func build_crawler(parent: Node3D) -> Dictionary:
	var body := pivot(parent,Vector3(0,0.34,0))
	var skin := Color(0.52,0.55,0.39)
	var cloth := Color(0.31,0.28,0.22)
	part(body,Vector3(0,0,0),Vector3(0.52,0.30,0.65),cloth,true,"torso")
	part(body,Vector3(0,0.11,0.39),Vector3(0.30,0.29,0.32),skin,true,"head","skin")
	part(body,Vector3(0,0.22,0.37),Vector3(0.28,0.12,0.26),Color(0.20,0.18,0.15),true)
	part(body,Vector3(0.10,0.15,0.05),Vector3(0.17,0.025,0.26),Color(0.32,0.09,0.07))
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	for side in [-1,1]:
		var arm := pivot(body,Vector3(float(side)*0.29,0,0.18))
		part(arm,Vector3(float(side)*0.07,-0.07,0.13),Vector3(0.17,0.18,0.37),cloth,true,"limb")
		part(arm,Vector3(float(side)*0.11,-0.20,0.35),Vector3(0.15,0.14,0.31),skin,true,"limb","skin")
		part(arm,Vector3(float(side)*0.11,-0.23,0.50),Vector3(0.16,0.12,0.18),skin,true,"limb","skin")
		arms.append(arm)
		var leg := pivot(body,Vector3(float(side)*0.13,-0.10,-0.30))
		part(leg,Vector3(0,-0.04,-0.24),Vector3(0.20,0.19,0.48),Color(0.24,0.25,0.22),true)
		part(leg,Vector3(0,-0.07,-0.51),Vector3(0.19,0.18,0.24),Color(0.14,0.15,0.13))
		legs.append(leg)
	return {"body":body,"arms":arms,"legs":legs}

static func animate_crawler(rig: Dictionary,time: float) -> void:
	var cycle: float = sin(time*5.5)
	var body: Node3D = rig["body"]
	body.position.y = 0.34+absf(cycle)*0.035
	body.rotation.z = cycle*0.11
	for i in range(2):
		var arm: Node3D = rig["arms"][i]
		var leg: Node3D = rig["legs"][i]
		var sign_value: float = 1.0 if i == 0 else -1.0
		arm.position.z = 0.18+cycle*sign_value*0.16
		arm.rotation.x = cycle*sign_value*0.25
		leg.rotation.y = cycle*sign_value*0.12
