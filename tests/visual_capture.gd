extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(720,1280)
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.next_enemy = 999.0
	for i in range(165):
		scene._physics_process(1.0/60.0)
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var out: String = OS.get_environment("COLAPSO_CAPTURE_DIR")
	if out.is_empty():
		out = "user://"
	var shot := root.get_texture().get_image()
	if shot == null or shot.is_empty() or shot.save_png(out.path_join("suburb-gameplay.png")) != OK:
		push_error("CAPTURE FAILED")
		quit(1)
		return
	print("PASS real engine render ",shot.get_size())
	quit(0)
