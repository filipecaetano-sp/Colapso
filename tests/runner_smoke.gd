extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var gates: Array = scene.groups[0]["gates"]
	scene.target_x = float(gates[0]["x"])
	for frame in range(420):
		scene._physics_process(1.0/60.0)
	if scene.collected != 1 or scene.player.position.z >= -30 or scene.elapsed < 4.9:
		push_error("FAIL runner crossing")
		quit(1)
		return
	if scene.groups.is_empty() or scene.hp <= 0:
		push_error("FAIL runner state")
		quit(1)
		return
	# Verify actual obstacle damage and dash protection, isolated from random enemies.
	for entry in scene.enemies:
		entry["node"].queue_free()
	scene.enemies.clear()
	scene.next_enemy = 999.0
	var obstacle: Dictionary = scene.obstacles[0]
	scene.player.position.x = float(obstacle["x"])
	scene.target_x = scene.player.position.x
	scene.player.position.z = -float(obstacle["distance"])+0.7
	scene.hp = 100.0
	scene._physics_process(1.0/60.0)
	if not is_equal_approx(scene.hp,86.0):
		push_error("FAIL obstacle damage")
		quit(1)
		return
	obstacle = scene.obstacles[0]
	scene.player.position.x = float(obstacle["x"])
	scene.target_x = scene.player.position.x
	scene.player.position.z = -float(obstacle["distance"])+0.7
	scene.dash_time = 0.2
	scene._physics_process(1.0/60.0)
	if not is_equal_approx(scene.hp,86.0):
		push_error("FAIL dash obstacle protection")
		quit(1)
		return
	print("PASS runner movement and single gate crossing")
	print("PASS obstacle damage and dodge protection")
	quit(0)
