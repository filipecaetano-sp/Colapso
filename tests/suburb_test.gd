extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var world: Node3D = scene.get_node("WeatheredSuburb")
	var chunks := 0
	var props := 0
	var batches := 0
	var textured := 0
	var cylinders := 0
	var grain_ids: Dictionary = {}
	for child in world.get_children():
		if str(child.name).begins_with("StreetBlock_"):
			chunks += 1
			for node in child.get_children():
				if node is MultiMeshInstance3D:
					batches += 1
					props += node.multimesh.instance_count
					if node.material_override is ShaderMaterial:
						textured += 1
						var texture: Texture2D = node.material_override.get_shader_parameter("grain")
						if texture != null:
							grain_ids[texture.get_instance_id()] = true
					if node.multimesh.mesh is CylinderMesh:
						cylinders += node.multimesh.instance_count
	if chunks < 20 or props < 2500 or batches >= props or textured != batches or grain_ids.size() != 1 or cylinders < 100:
		push_error("FAIL suburb geometry")
		quit(1)
		return
	print("PASS detailed streets and shared environment texture")
	print("PASS suburb geometry: ",chunks," blocks, ",props," props, ",batches," batches")
	quit(0)
