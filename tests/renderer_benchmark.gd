extends SceneTree
# Real rendering (not headless); this desktop test isolates rendering and
# uses identical scripted art motion, fixed camera, fixed period and seed.
const Art = preload("res://systems/actor_art.gd")
const Stats = preload("res://systems/performance_stats.gd")
const WARMUP := 20
const SAMPLES := 60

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
