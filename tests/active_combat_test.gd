extends SceneTree
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var runner = load("res://scenes/runner.tscn").instantiate()
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.next_enemy = INF
	runner.hud.focus_button.pressed.emit()
	if runner.focus_left != 4.0 or runner.focus_cooldown != 14.0 or not runner.hud.focus_button.disabled:
		fail("focus activation")
		return
	runner._physics_process(0.5)
	var remaining: float = runner.focus_left
	runner._activate_focus()
	if runner.focus_left != remaining:
		fail("focus cooldown")
		return
	runner._pause_run()
	runner._physics_process(0.5)
	if runner.focus_left != remaining:
		fail("focus pause")
		return
	runner._resume_run()
	runner._equip_weapon("ESCOPETA")
	for x in [0.0,1.0,-1.0,3.8]:
		runner._spawn_enemy("brute")
		var e: Dictionary = runner.enemies.back()
		e["node"].position = runner.player.position+Vector3(x,0,-7)
		e["hp"] = 100.0
	var initial: int = runner.ammo
	runner._shoot()
	var hits: int = 0
	for e in runner.enemies:
		if float(e["hp"]) < 100.0:
			hits += 1
	if hits != 3 or runner.ammo != initial-1:
		fail("shotgun spread and ammo")
		return
	runner._start_reload()
	if runner.reload_left <= 0.0:
		fail("manual reload")
		return
	runner._shoot()
	if runner.ammo != initial-1:
		fail("blocked firing during reload")
		return
	for e in runner.enemies:
		e["node"].queue_free()
	runner.enemies.clear()
	runner._physics_process(runner.reload_left+0.01)
	if runner.ammo != runner.capacity:
		fail("reload completion")
		return
	print("PASS manual focus, tactical reload and bounded shotgun spread")
	quit(0)

func fail(message: String) -> void:
	paused = false
	push_error("FAIL active combat: "+message)
	quit(1)
