extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var gates: Array = scene.groups[0]["gates"]
	scene.target_x = float(gates[0]["x"])
	for frame in range(300):
		scene._physics_process(1.0/60.0)
	if scene.collected != 1 or scene.player.position.z >= -30 or scene.elapsed < 4.9:
		push_error("FAIL runner crossing")
		quit(1)
		return
	if scene.groups.is_empty() or scene.hp <= 0:
		push_error("FAIL runner state")
		quit(1)
		return
	print("PASS runner movement and single gate crossing")
	quit(0)
