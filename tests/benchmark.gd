extends SceneTree
const Enemy = preload("res://systems/enemy.gd")
const SAMPLES := 180
const WARMUP := 30
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var output: Array = []
	for count in [8,32,64]:
		var scene = load("res://scenes/mission.tscn").instantiate()
		scene.profile_path = "user://benchmark_isolated.cfg"
		root.add_child(scene)
		scene.set_physics_process(false)
		scene.player.position = Vector2(570,640)
		scene.spawn_timer = INF
		scene.sound.set_paused(true)
		for i in range(count):
			var enemy := Enemy.new()
			enemy.kind = "brute" if i%4==0 else "predator"
			enemy.target = scene.player
			enemy.level = scene.level
			enemy.horde_slot = i
			enemy.horde_coordinator = scene.horde
			enemy.position = Vector2(160.0+float(i%8)*120.0,530.0+float(i/8)*70.0)
			scene.add_child(enemy)
			enemy.spit.connect(scene.projectiles.launch)
			enemy.primordial_cue.connect(scene._primordial_cue.bind(enemy.kind=="predator"))
			if not enemy.art.uses_directional_atlas():
				push_error("BENCHMARK FAILED missing live monster atlas")
				quit(1)
				return
			scene.enemies.append(enemy)
		await physics_frame
		var times: Array[float] = []
		for i in range(SAMPLES+WARMUP):
			await physics_frame
			scene.player.health = 100.0
			scene.state = "active"
			if i%8==0:
				scene.fx.blast(Vector2(570,510))
			if i%3==0:
				scene.fx.trace(Vector2(570,640),Vector2(890,640))
			if i%5==0:
				scene._refresh_render_window()
			var start := Time.get_ticks_usec()
			scene._physics_process(1.0/60.0)
			var cost := float(Time.get_ticks_usec()-start)/1000.0
			if i>=WARMUP:
				times.append(cost)
			if not is_finite(scene.horde.live_pressure) or scene.horde.live_pressure<0.779 or scene.horde.live_pressure>1.251:
				push_error("BENCHMARK FAILED live pacing bound")
				quit(1)
				return
			if not is_finite(scene.weather.world_intensity) or scene.weather.world_intensity<0.0 or scene.weather.world_intensity>1.001 or not is_finite(scene.weather.world_wind) or scene.weather.world_wind<0.0 or scene.weather.world_wind>1.001:
				push_error("BENCHMARK FAILED world climate bounds")
				quit(1)
				return
			if scene.fx.arcs.size()>12 or scene.fx.impact_marks.size()>96 or scene.environment_system.electrical_units.size()>18:
				push_error("BENCHMARK FAILED electrical and impact budgets")
				quit(1)
				return
			if scene.level.lit_surfaces.size()>4:
				push_error("BENCHMARK FAILED lit surface budget")
				quit(1)
				return
			if scene.fx.fires.size()>scene.fx.MAX_FIRES:
				push_error("BENCHMARK FAILED fire budget")
				quit(1)
				return
			if scene.fx.casings.size()>scene.fx.MAX_CASINGS:
				push_error("BENCHMARK FAILED casing budget")
				quit(1)
				return
			if scene.fx.smoke_clouds.size()>scene.fx.MAX_SMOKE or scene.fx.settled_fragments.size()>scene.fx.MAX_SETTLED or scene.atmosphere_layer.nearby_puddles.size()>36 or scene.atmosphere_layer.nearby_banks.size()>9:
				push_error("BENCHMARK FAILED advanced environment budget")
				quit(1)
				return
			if scene.drops.size()>24:
				push_error("BENCHMARK FAILED ground cash budget")
				quit(1)
				return
			if scene.selected_fixtures.size()>8 or scene.blast_lights.size()!=2 or scene.environment_system.fixtures.size()>140:
				push_error("BENCHMARK FAILED environment budget")
				quit(1)
				return
			if scene.level.route_cache.size()>scene.level.ROUTE_CACHE_LIMIT:
				push_error("BENCHMARK FAILED route cache capacity")
				quit(1)
				return
			for enemy in scene.enemies:
				if not enemy.recovery_heading.is_finite() or enemy.recovery_heading.length()>1.001 or enemy.recovery_time<0.0 or enemy.recovery_time>0.301:
					push_error("BENCHMARK FAILED recovery state")
					quit(1)
					return
				if enemy.behavior_role=="standard":
					push_error("BENCHMARK FAILED missing live personality")
					quit(1)
					return
				if not enemy.crowd_support.is_finite() or enemy.crowd_support.length()>1.001:
					push_error("BENCHMARK FAILED close support bound")
					quit(1)
					return
				if not is_finite(enemy.crowd_follow_factor) or enemy.crowd_follow_factor<0.319 or enemy.crowd_follow_factor>1.001:
					push_error("BENCHMARK FAILED queue factor bound")
					quit(1)
					return
			if scene.enemies.size()!=count or scene.fx.particles.size()>scene.fx.MAX_PARTICLES:
				push_error("BENCHMARK FAILED actor or effect budget")
				quit(1)
				return
		times.sort()
		var sum := 0.0
		for value in times:
			sum += value
		var row := {"enemies":count,"samples":SAMPLES,"cpu_tick_mean_ms":sum/float(SAMPLES),"cpu_tick_p50_ms":times[SAMPLES/2],"cpu_tick_p95_ms":times[ceili(SAMPLES*0.95)-1],"cpu_tick_max_ms":times.back(),"route_cache_hits":scene.level.route_cache_hits,"route_cache_misses":scene.level.route_cache_misses,"roster":"75% Predator / 25% Primordial","render_window_updates":scene.level.render_window_updates,"note":"Headless Linux CPU simulation with render-window updates, not Android FPS"}
		output.append(row)
		print("BENCHMARK ",JSON.stringify(row))
		scene.queue_free()
		await process_frame
		await physics_frame
	var file := FileAccess.open("res://build/benchmark.json",FileAccess.WRITE)
	if file==null:
		push_error("BENCHMARK FAILED cannot save output")
		quit(1)
		return
	file.store_string(JSON.stringify(output,"  "))
	file.close()
	print("PASS 0.67 load scenarios including 64 live monsters")
	print("PASS 0.15 bounded load benchmark")
	preload("res://systems/sound.gd").release_shared_clips()
	await process_frame
	quit(0)
