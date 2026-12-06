extends SceneTree
const Visual = preload("res://systems/runner/actor_visual.gd")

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
	for i in range(3):
		scene._spawn_enemy(["walker","runner","crawler"][i])
		var entry: Dictionary = scene.enemies.back()
		var enemy: Node3D = entry["node"]
		enemy.position = scene.player.position+Vector3((i-1)*2.4,0,-6.5-i*3.0)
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
	scene.weather.set_weather("rain")
	scene.weather.advance(2.0,scene.player.position)
	await RenderingServer.frame_post_draw
	var storm := root.get_texture().get_image()
	if storm == null or storm.is_empty() or storm.save_png(out.path_join("rain-gameplay.png")) != OK:
		push_error("CAPTURE FAILED rain preview")
		quit(1)
		return
	print("PASS real engine rain preview ",storm.get_size())
	scene.queue_free()
	await process_frame
	await _capture_actors(out)


func _capture_actors(out: String) -> void:
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12,0.15,0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76,0.80,0.76)
	env.ambient_light_energy = 0.75
	world.environment = env
	studio.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,-32,0)
	light.light_energy = 1.3
	light.shadow_enabled = true
	studio.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12,12)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.21,0.23,0.20)
	floor_mesh.material_override = mat
	studio.add_child(floor_mesh)
	for i in range(4):
		var actor := Node3D.new()
		studio.add_child(actor)
		actor.position.x = (i-1.5)*1.15
		if i == 3:
			var crawler := Visual.build_crawler(actor)
			Visual.animate_crawler(crawler,0.4)
		else:
			var rig := Visual.build(actor,i != 0,i)
			if i == 0:
				actor.rotation.y = -0.6
				Visual.weapon(rig["gun"],"ESCOPETA")
			elif i == 2:
				actor.scale = Vector3(1.35,1.2,1.35)
			Visual.animate(rig,0.1,i != 0,1.4)
	var cam := Camera3D.new()
	studio.add_child(cam)
	cam.position = Vector3(0,3.25,6.2)
	cam.fov = 48
	cam.look_at(Vector3(0,0.8,0))
	cam.make_current()
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if shot == null or shot.is_empty() or shot.save_png(out.path_join("actor-preview.png")) != OK:
		push_error("CAPTURE FAILED actor preview")
		quit(1)
		return
	print("PASS real engine actor preview ",shot.get_size())
	quit(0)
