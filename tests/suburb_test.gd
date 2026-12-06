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
	for child in world.get_children():
		if str(child.name).begins_with("StreetBlock_"):
			chunks += 1
			for node in child.get_children():
				if node is MultiMeshInstance3D:
					batches += 1
					props += node.multimesh.instance_count
	if chunks < 20 or props < 1000 or batches >= props:
		push_error("FAIL suburb geometry")
		quit(1)
		return
	print("PASS suburb geometry: ",chunks," blocks, ",props," props, ",batches," batches")
	quit(0)
