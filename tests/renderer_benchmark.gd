extends SceneTree
# Real rendering (not headless); this desktop test isolates rendering and
# uses identical scripted art motion, fixed camera, fixed period and seed.
const Art = preload("res://systems/actor_art.gd")
const Stats = preload("res://systems/performance_stats.gd")
const Footprint = preload("res://systems/light_footprint_lab.gd")
const WARMUP := 20
const SAMPLES := 60
const ISOLATION_WARMUP := 8
const ISOLATION_SAMPLES := 24

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var requested := "mobile" if args.has("--expect-mobile") else "gl_compatibility"
	var actual := RenderingServer.get_current_rendering_method()
	if actual!=requested or DisplayServer.get_name()=="headless":
		push_error("RENDERER LAB unavailable/fallback: "+requested+" -> "+actual)
		quit(2)
		return
	root.size = Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(9590)
	var scene = load("res://scenes/campaign_1.tscn").instantiate()
	scene.profile_path = "user://renderer_lab_isolated.cfg"
	scene.environment_seed_override = 9590
	scene.environment_period_override = 2
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	scene.sound.set_paused(true)
	scene.player.position = Vector2(570,640)
	scene.camera.reset_smoothing()
	scene._refresh_render_window()
	scene._update_environment_lighting(1.0,false)
	if scene.graphics_tier!=3:
		push_error("RENDERER LAB requires Ultra")
		quit(1)
		return
	var actors: Array[Node2D] = []
	var rows: Array[Dictionary] = []
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	# One-factor render isolation at zero scripted actors, in the very same
	# loaded scene. Restore the exact original states before every case.
	# Hiding the level also hides its child occluders: this is deliberately
	# labelled a coupled world-visibility measurement, not a pure GPU cost.
	var isolation: Array[Dictionary] = []
	var lights: Array[PointLight2D] = []
	lights.assign(scene.fixture_light_pool+scene.blast_lights+[scene.lamp,scene.glow])
	var light_enabled: Array[bool] = []
	var shadow_enabled: Array[bool] = []
	for light in lights:
		light_enabled.append(light.enabled)
		shadow_enabled.append(light.shadow_enabled)
	# Reference and experiment use the very same lights and positions.
	var original_textures: Array[Texture2D] = []
	var compact_textures: Dictionary = {}
	var compact_source_pixels := 0
	var compact_result_pixels := 0
	for i in range(lights.size()):
		var light := lights[i]
		original_textures.append(light.texture)
		if not light.enabled or not light.visible or light.shadow_enabled or light.offset!=Vector2.ZERO:
			continue
		var candidate := Footprint.prepare(light.texture)
		if not candidate.is_empty():
			compact_textures[i] = candidate["texture"]
			compact_source_pixels += int(candidate["source_pixels"])
			compact_result_pixels += int(candidate["cropped_pixels"])
	var original_materials: bool = scene.level.runtime_materials_enabled
	var original_puddles: bool = scene.atmosphere_layer.diagnostic_plain_puddles
	var original_atmosphere: bool = scene.atmosphere_layer.visible
	var original_weather: bool = scene.weather.visible
	var original_world: bool = scene.level.visible
	var original_ground: bool = scene.level.ground_layer.visible
	var original_ground_reference: bool = scene.level.ground_culling_reference
	var baseline_image: Image
	var partition_image: Image
	var original_fixtures: bool = scene.environment_system.visible
	var original_fixed: bool = scene.spatial_ambient.fixed_active
	for scenario in ["baseline_before","without_shadows","without_point_lights","without_normal_specular","without_spatial_shader","without_fixed_irradiance","without_atmosphere_weather","without_fixture_art","without_ground_culling","without_ground_layer","compact_light_footprints","partitioned_ground_lab","opaque_ground_overdraw_lab","without_world_and_child_occluders","baseline_after"]:
		for i in range(lights.size()):
			lights[i].enabled = light_enabled[i] and scenario!="without_point_lights"
			lights[i].shadow_enabled = shadow_enabled[i] and scenario!="without_shadows"
			lights[i].texture = compact_textures.get(i,original_textures[i]) if scenario=="compact_light_footprints" else original_textures[i]
		scene.level.set_runtime_materials(original_materials and scenario!="without_normal_specular")
		scene.atmosphere_layer.diagnostic_plain_puddles = original_puddles or scenario=="without_normal_specular"
		scene.atmosphere_layer.queue_redraw()
		# Preserve the exterior CanvasModulate and all light energies. The
		# shader-only case must not additionally switch global ambient tint.
		scene._set_spatial_ambient_reference(scenario=="without_spatial_shader")
		var field_on: bool = original_fixed and scenario not in ["without_spatial_shader","without_fixed_irradiance","without_point_lights"]
		scene.spatial_ambient.material.set_shader_parameter("fixed_enabled",field_on)
		scene.atmosphere_layer.visible = original_atmosphere and scenario!="without_atmosphere_weather"
		scene.weather.visible = original_weather and scenario!="without_atmosphere_weather"
		scene.level.visible = original_world and scenario!="without_world_and_child_occluders"
		scene.level.ground_layer.visible = original_ground and scenario!="without_ground_layer"
		scene.level.set_ground_culling_reference(original_ground_reference or scenario=="without_ground_culling")
		scene.level.set_ground_partition_lab(scenario=="partitioned_ground_lab")
		scene.level.set_ground_overdraw_lab(scenario=="opaque_ground_overdraw_lab")
		scene.environment_system.visible = original_fixtures and scenario!="without_fixture_art"
		var measured: Dictionary = await _measure_static(rid)
		measured["scenario"] = scenario
		measured["ground_partition_lab"] = scene.level.ground_partition_lab
		measured["ground_overdraw_active"] = scene.level.ground_overdraw_active
		measured["ground_overdraw_saved_world_area"] = scene.level.ground_overdraw_saved_area
		if scenario=="baseline_before":
			baseline_image = root.get_texture().get_image()
		elif scenario in ["partitioned_ground_lab","opaque_ground_overdraw_lab"]:
			partition_image = root.get_texture().get_image()
			measured["visual_diff_sample"] = _image_difference(baseline_image,partition_image)
			if not partition_image.is_empty():
				partition_image.save_png("res://build/"+scenario+"_"+requested+".png")
		measured["ground_commands_considered"] = scene.level.ground_commands_considered
		measured["ground_commands_submitted"] = scene.level.ground_commands_submitted
		measured["compact_lights"] = compact_textures.size() if scenario=="compact_light_footprints" else 0
		measured["light_source_pixels"] = compact_source_pixels
		measured["light_compact_pixels"] = compact_result_pixels
		if scenario in ["baseline_before","compact_light_footprints","baseline_after"]:
			if scenario!="baseline_before":
				measured["visual_diff_sample"] = _image_difference(baseline_image,root.get_texture().get_image())
			var frame := root.get_texture().get_image()
			if not frame.is_empty():
				frame.save_png("res://build/light_footprint_"+requested+"_"+scenario+".png")
		isolation.append(measured)
		print("RENDERER_ISOLATION ",JSON.stringify(measured))
	var isolation_file := FileAccess.open("res://build/renderer_isolation_"+requested+".json",FileAccess.WRITE)
	if isolation_file==null:
		push_error("RENDERER LAB isolation report unavailable")
		quit(1)
		return
	isolation_file.store_string(JSON.stringify({"renderer":actual,"adapter":RenderingServer.get_video_adapter_name(),"note":"Same-scene diagnostic toggles only; costs are not additive; software CI does not predict Android GPU FPS.","rows":isolation},"  "))
	isolation_file.close()
	print("PASS 0.96.0 renderer isolation "+requested)
	for count in [0,16,64]:
		while actors.size()<count:
			var i := actors.size()
			var actor := Art.new()
			actor.kind = "brute" if i%4==0 else "predator"
			actor.position = scene.player.position+Vector2(-400.0+float(i%8)*100.0,-260.0+float(i/8)*70.0)
			actor.z_index = 2
			scene.add_child(actor)
			if not actor.uses_directional_atlas():
				push_error("RENDERER LAB missing atlas")
				quit(1)
				return
			if not scene.spatial_ambient_reference:
				actor.material = scene.spatial_ambient.material
			actor.animation_clock = 0.0
			actor.stride_phase = 0.0
			actors.append(actor)
		var frame_samples := PackedFloat64Array()
		var gpu_samples := PackedFloat64Array()
		var cpu_samples := PackedFloat64Array()
		var start := Time.get_ticks_usec()
		for step in range(WARMUP+SAMPLES):
			for actor in actors:
				actor.update_art(1.0/60.0,Vector2.RIGHT,Vector2.RIGHT)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if step>=WARMUP:
				frame_samples.append(float(now-start)/1000.0)
				var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
				var cpu := RenderingServer.viewport_get_measured_render_time_cpu(rid)
				if is_finite(gpu) and gpu>0.0:
					gpu_samples.append(gpu)
				if is_finite(cpu) and cpu>0.0:
					cpu_samples.append(cpu)
			start = now
			await process_frame
		var stats := Stats.summarize(frame_samples)
		var row := {"actors":count,"frames":stats,"gpu":Stats.summarize(gpu_samples),"render_cpu":Stats.summarize(cpu_samples),"draw_calls_snapshot":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
		rows.append(row)
		print("RENDERER_LAB ",JSON.stringify(row))
		var shot := root.get_texture().get_image()
		if shot.is_empty() or shot.save_png("res://build/renderer_"+requested+"_"+str(count)+".png")!=OK:
			push_error("RENDERER LAB capture failed")
			quit(1)
			return
	var out := FileAccess.open("res://build/renderer_"+requested+".json",FileAccess.WRITE)
	if out==null:
		quit(1)
		return
	out.store_string(JSON.stringify({"requested":requested,"actual":actual,"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"size":[root.size.x,root.size.y],"note":"Desktop isolated render test; CI software renderer is not Android GPU evidence. Not gameplay simulation.","rows":rows},"  "))
	out.close()
	RenderingServer.viewport_set_measure_render_time(rid,false)
	print("PASS 0.95.9 renderer lab "+requested)
	quit(0)

func _measure_static(rid: RID) -> Dictionary:
	var frames := PackedFloat64Array()
	var gpu_samples := PackedFloat64Array()
	var cpu_samples := PackedFloat64Array()
	var calls := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	for i in range(ISOLATION_WARMUP+ISOLATION_SAMPLES):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=ISOLATION_WARMUP:
			frames.append(float(now-start)/1000.0)
			var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
			var cpu := RenderingServer.viewport_get_measured_render_time_cpu(rid)
			if is_finite(gpu) and gpu>0.0:
				gpu_samples.append(gpu)
			if is_finite(cpu) and cpu>0.0:
				cpu_samples.append(cpu)
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		start = now
		await process_frame
	var call_sum := 0.0
	for value in calls:
		call_sum += value
	return {"frames":Stats.summarize(frames),"gpu":Stats.summarize(gpu_samples),"render_cpu":Stats.summarize(cpu_samples),"draw_calls_mean":call_sum/maxf(1.0,float(calls.size()))}

# Sample the entire frame at regular intervals; record rather than hide
# potential differences (UI and dynamic effects may also contribute).
func _image_difference(a: Image,b: Image) -> Dictionary:
	if a==null or b==null or a.is_empty() or b.is_empty() or a.get_size()!=b.get_size():
		return {"available":false}
	var count := 0
	var changed := 0
	var max_delta := 0.0
	var sum_delta := 0.0
	for y in range(0,a.get_height(),4):
		for x in range(0,a.get_width(),4):
			var first := a.get_pixel(x,y)
			var second := b.get_pixel(x,y)
			var delta := maxf(absf(first.r-second.r),maxf(absf(first.g-second.g),absf(first.b-second.b)))
			count += 1
			sum_delta += delta
			max_delta = maxf(max_delta,delta)
			if delta>1.0/255.0:
				changed += 1
	return {"available":true,"samples":count,"changed_over_one_byte":changed,"mean_max_channel_delta":sum_delta/maxi(count,1),"max_channel_delta":max_delta}
