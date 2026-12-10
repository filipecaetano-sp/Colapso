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
	assert(lab.collider_count>=20)
	assert(lab.y_sort_enabled)
	assert(lab.door!=null)
	assert(not lab.door.open)
	assert(not lab.door.shape_node.disabled)
	assert(lab.operator.frames.size()==8)
	assert(int(lab.operator.clips["walk"])==10)
	assert(int(lab.operator.clips["run"])==10)
	assert(lab.operator.upper!=lab.operator.lower)
	assert(lab.operator.upper.texture!=null and lab.operator.lower.texture!=null)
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
	assert(lab.operator.aim_index!=lab.operator.gait_index)
	assert(lab.operator.current_clip in ["walk","run"])
	assert(lab.operator.gait_phase>0.0)
	assert(lab.operator.upper.hframes==10 and lab.operator.lower.hframes==10)
	var phase_before: float = lab.operator.gait_phase
	lab.operator.update_animation(0.1,Vector2.RIGHT*120.0,Vector2.UP)
	assert(not is_equal_approx(lab.operator.gait_phase,phase_before))
	lab.operator.update_animation(0.1,Vector2.DOWN*100.0,Vector2.UP)
	assert(lab.operator.gait_facing.is_equal_approx(Vector2.UP))
	print("PASS independent aim, stride phase, atlas and backward gait")
	for tick in range(90):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	var stop: Vector2 = lab.operator.position
	for tick in range(20):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	assert(absf(lab.operator.position.y-stop.y)<1.0)
	assert(lab.operator.position.y<lab.world_size.y)
	assert(lab.operator.current_clip=="idle")
	print("PASS laboratory load, directional input, movement and solid boundary")
	var door = lab.door
	assert(door.toggle_door())
	for tick in range(40):
		door.advance(1.0/60.0)
		await physics_frame
	assert(door.open and door.shape_node.disabled)
	lab.operator.position = door.body.position
	await physics_frame
	await physics_frame
	assert(not door.toggle_door(), "door must not close on operator")
	lab.operator.position = origin
	await physics_frame
	await physics_frame
	assert(door.toggle_door())
	for tick in range(40):
		door.advance(1.0/60.0)
		await physics_frame
	assert(not door.open and not door.shape_node.disabled)
	var crate: RigidBody2D
	for prop in lab.props:
		if prop.label_text=="Medical crate":
			crate = prop.body as RigidBody2D
	assert(crate!=null)
	var before: Vector2 = crate.position
	lab.operator.position = before+Vector2(-90,0)
	lab.operator.velocity = Vector2.ZERO
	await physics_frame
	for tick in range(45):
		lab.operator.advance(1.0/60.0,Vector2.RIGHT,Vector2.RIGHT)
		await physics_frame
	assert(crate.position.x>before.x+3.0,"player must physically push crate")
	print("PASS layered room, sliding door, anti-crush guard and contact-driven rigid body")
	quit(0)
