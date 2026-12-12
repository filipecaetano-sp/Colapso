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
		assert(data.get("scene_revision","")=="authored_atmosphere_v3",str(id)+": old scenery")
		assert(int(data["scene_report"]["zones"])==6 and int(data["scene_report"]["wall_overlap"])==0)
		assert(ResourceLoader.exists(str(data["atmosphere"]["audio"]),"AudioStreamWAV"),str(id)+": missing ambience")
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
	assert(opening.combat.audio.recorded.size()==3,"Recorded weapon samples missing")
	for key in ["shot","pistol","shotgun"]:
		assert(opening.combat.audio.has_sound(key) and not opening.combat.audio.sounds.has(key))
		var voice_index: int = opening.combat.audio.cursor
		opening.combat.audio.play_sound(key)
		assert(opening.combat.audio.voices[voice_index].stream in opening.combat.audio.recorded[key])
	print("PASS real recorded rifle, pistol and shotgun audio loaded")
	LabInfected.warm_art()
	assert(LabInfected.art_manifest.get("source_revision","")=="vinish_zombies_ccby4_v1")
	assert(LabInfected.art_manifest.get("source_models",{}).size()==6)
	assert(FileAccess.file_exists("res://art/infected_generated/credits.txt"))
	print("PASS six licensed external infected models loaded")
	assert(opening.operator.stamina.value==100.0)
	assert(opening.operator.tactical_speed(Vector2.UP,Vector2.ZERO,"",true)==365.0)
	assert(is_instance_valid(opening.atmosphere) and opening.atmosphere.hotspots.size()==6)
	opening.atmosphere.update_view(opening.operator.global_position,Vector2.UP,opening.operator.global_position,Vector2(1600,1000),0.2)
	assert(opening.atmosphere.active.size()<=3 and opening.atmosphere.lamps.size()<=2)
	assert(opening.atmosphere.flashlight.shadow_enabled and opening.atmosphere.occluder_count>0)
	assert(opening.atmosphere.active_wet.size()<=2)
	print("PASS wall-occluded flashlight and bounded wet-surface effects")
	print("PASS authored room atmosphere, bounded effects and positional audio")
	assert(opening.operator.frames.size()==48,"Missing production direction atlases")
	assert(is_equal_approx(opening.operator.sprite_scale,float(raw["scale"])*LabOperator.PRODUCTION_SCALE),"Production skin scale mismatch")
	var texture: Texture2D = opening.operator.get_atlas(0,"upper","idle")
	assert(texture!=null and "military_v2_" in texture.resource_path,"Unexpected active production skin texture")
	assert(opening.operator.expanded_motion and int(opening.operator.clips["walk"])==16)
	assert(opening.operator.frames[0]["upper"].size()==9 and opening.operator.frames[0]["lower"].size()==6)
	opening.operator.update_animation(0.4,Vector2.ZERO,Vector2.ZERO)
	assert(opening.operator.upper_clip=="carry_idle" and not opening.operator.ready_to_fire())
	opening.operator.update_animation(0.08,Vector2.RIGHT*100.0,Vector2.RIGHT)
	assert(opening.operator.upper_clip=="raise" and not opening.operator.ready_to_fire())
	opening.operator.update_animation(0.2,Vector2.RIGHT*100.0,Vector2.RIGHT)
	assert(opening.operator.upper_clip=="walk" and opening.operator.ready_to_fire())
	opening.operator.update_animation(0.2,Vector2.LEFT*100.0,Vector2.RIGHT)
	assert(opening.operator.lower_clip=="backpedal")
	opening.operator.update_animation(0.4,Vector2.RIGHT*220.0,Vector2.ZERO)
	assert(opening.operator.upper_clip=="carry_run")
	for index in range(48):
		opening.operator.get_atlas(index,"upper","carry_idle")
		opening.operator.get_atlas(index,"lower","idle")
	assert(opening.operator.atlas_cache.size()<=LabOperator.ATLAS_CACHE_LIMIT)
	print("PASS expanded weapon posture, aim transition, backward gait and bounded atlas cache")
	opening.queue_free()
	await process_frame
	print("PASS real production startup and active Ranger operator")
	quit(0)
