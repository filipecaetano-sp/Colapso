extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	# Disable random enemy pressure in this deterministic movement probe.
	scene.next_enemy = 999.0
	var gates: Array = scene.groups[0]["gates"]
	scene.target_x = float(gates[0]["x"])
	for frame in range(420):
		scene._physics_process(1.0/60.0)
	if scene.collected != 1 or absf(scene.player.position.z + 39.2) > 0.05 or absf(scene.elapsed - 7.0) > 0.01:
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
	for group in scene.groups:
		group["node"].queue_free()
	scene.groups.clear()
	scene.next_gate = 9999.0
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
	# Confirm new camera puts the survivor below center and keeps road ahead visible.
	var viewport_size: Vector2 = scene.camera.get_viewport().get_visible_rect().size
	var player_screen: Vector2 = scene.camera.unproject_position(scene.player.position + Vector3(0,0.8,0)) / viewport_size
	var ahead_screen: Vector2 = scene.camera.unproject_position(scene.player.position + Vector3(0,0,-15)) / viewport_size
	if player_screen.y < 0.60 or player_screen.y > 0.85 or ahead_screen.y < 0.0 or ahead_screen.y >= player_screen.y:
		push_error("FAIL camera composition: "+str(player_screen)+" ahead="+str(ahead_screen))
		quit(1)
		return
	print("PASS slower pacing and forward camera: player=",player_screen," ahead=",ahead_screen)
	print("PASS runner movement and single gate crossing")
	print("PASS obstacle damage and dodge protection")
	quit(0)
