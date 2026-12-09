extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc",false), "Android requires ETC2/ASTC import")
	print("PASS Android texture import configuration")
	var scene := load("res://scenes/laboratory.tscn") as PackedScene
	assert(scene != null)
	var lab = scene.instantiate()
	root.add_child(lab)
	await process_frame
	assert(lab.ready_for_test)
	assert(lab.collider_count>=9)
	assert(lab.operator.frames.size()==8)
	var stick = lab.sticks
	assert(stick.stick_value(Vector2.ZERO)==Vector2.ZERO)
	assert(stick.stick_value(Vector2(1000,0)).is_equal_approx(Vector2.RIGHT))
	lab.set_physics_process(false)
	await physics_frame
	var origin: Vector2 = lab.operator.position
	for tick in range(15):
		lab.operator.advance(1.0/60.0,Vector2.RIGHT,Vector2.UP)
		await physics_frame
	assert(lab.operator.position.x>origin.x+10.0)
	assert(lab.operator.facing.is_equal_approx(Vector2.UP))
	for tick in range(90):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	var stop: Vector2 = lab.operator.position
	for tick in range(20):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	assert(absf(lab.operator.position.y-stop.y)<1.0)
	assert(lab.operator.position.y<lab.world_size.y)
	print("PASS laboratory load, directional input, movement and solid boundary")
	quit(0)
