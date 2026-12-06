extends SceneTree
const Weather = preload("res://systems/environment/weather.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var runner = load("res://scenes/runner.tscn").instantiate()
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.next_enemy = INF
	var weather = runner.weather
	weather.set_weather("rain")
	weather.advance(2.0,Vector3(0,0,-9))
	if not weather.rain.visible or weather.rain.multimesh.visible_instance_count != Weather.COUNT or weather.sun.light_energy >= 1.15 or weather.position.z != -9:
		fail("rain intensity and lighting")
		return
	var clock: float = weather.elapsed
	runner._pause_run()
	runner._physics_process(0.2)
	if weather.elapsed != clock:
		fail("weather pause")
		return
	runner._resume_run()
	weather.set_weather("wind")
	weather.advance(0.5,runner.player.position)
	if not weather.dust.visible or weather.rain.visible or weather.dust.multimesh.instance_count != Weather.DUST_COUNT:
		fail("wind pool")
		return
	weather.set_weather("clear")
	weather.advance(2.0,runner.player.position)
	if weather.rain.visible or weather.dust.visible or not is_equal_approx(weather.environment.fog_density,0.012) or weather.get_child_count() != 2:
		fail("clear weather and bounded nodes")
		return
	runner._spawn_enemy("crawler")
	var entry: Dictionary = runner.enemies.back()
	entry["node"].position = runner.player.position+Vector3(0,0,-4)
	runner.damage = 100.0
	runner._shoot()
	runner.combat_fx.advance(0.6,runner.player.position.z)
	if runner.combat_fx.bodies.size() != 1 or absf(runner.combat_fx.bodies[0]["node"].rotation.x) > 0.2:
		fail("crawler death pose")
		return
	print("PASS bounded dynamic weather and crawler death animation")
	quit(0)

func fail(message: String) -> void:
	paused = false
	push_error("FAIL weather: "+message)
	quit(1)
