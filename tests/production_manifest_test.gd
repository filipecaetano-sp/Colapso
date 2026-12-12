extends SceneTree

# Run on actual generated/imported resources BEFORE expensive integration and
# Android setup. This checks the exact runtime catalog, not only Python files.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://art/operator_v2_generated/operator.json"))
	var operator_problem := LabOperator.production_manifest_error(raw)
	assert(operator_problem.is_empty(),operator_problem)
	print("PASS production operator revision agrees with runtime loader")
	for id in LabRoomCatalog.ROOMS:
		var data := LabRoomCatalog.read_manifest(str(id))
		assert(not data.is_empty(),"Missing production manifest: "+str(id))
		var problem := LabRoomCatalog.production_contract_error(data)
		assert(problem.is_empty(),str(id)+": "+problem)
		var checked := {}
		for entry in data["chunks"]+data["objects"]:
			var path := str(entry["path"])
			if not checked.has(path):
				assert(ResourceLoader.exists(path,"Texture2D"),str(id)+": missing imported texture "+path)
				checked[path] = true
		print("PASS imported production manifest ",id," ",checked.size()," unique textures")
	print("PASS actual production catalog, numeric dimensions, all chunks and texture references")
	# Exercise the real startup before the long compact-fixture integration suite.
	var scene := load("res://scenes/laboratory.tscn") as PackedScene
	assert(scene!=null,"Missing production scene")
	var opening = scene.instantiate()
	opening.checkpoint_enabled = false
	root.add_child(opening)
	await process_frame
	opening.set_physics_process(false)
	assert(opening.ready_for_test,"Production startup did not complete")
	assert(opening.operator.frames.size()==48,"Missing production direction atlases")
	assert(is_equal_approx(opening.operator.sprite_scale,float(raw["scale"])*LabOperator.PRODUCTION_SCALE),"Production skin scale mismatch")
	var texture: Texture2D = opening.operator.frames[0]["upper"]["idle"]
	assert(texture!=null and "military_v2_" in texture.resource_path,"Unexpected active production skin texture")
	opening.queue_free()
	await process_frame
	print("PASS real production startup and active Ranger operator")
	quit(0)
