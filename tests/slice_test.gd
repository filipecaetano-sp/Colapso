extends SceneTree
const Profile = preload("res://systems/profile.gd")
const PATH := "user://slice_test.cfg"
func _initialize() -> void:
	call_deferred("_run")
func fail(message: String) -> void:
	push_error("FAIL slice: "+message)
	quit(1)
func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	root.size = Vector2i(1280,720)
	var scene = load("res://scenes/mission.tscn").instantiate()
	scene.profile_path = PATH
	root.add_child(scene)
	scene.set_physics_process(false)
	await physics_frame
	if scene.level.doors.size()!=2 or scene.level.path_between(Vector2(115,640),Vector2(1080,550)).is_empty():
		fail("level and navigation")
		return
	if not scene.level.path_between(Vector2(115,640),Vector2(1300,640)).is_empty():
		fail("closed sector boundary")
		return
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = Vector2(110,600)
	scene.controls._unhandled_input(touch)
	touch.index = 2
	touch.position = Vector2(1160,600)
	scene.controls._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(176,600)
	scene.controls._unhandled_input(drag)
	drag.index = 2
	drag.position = Vector2(1160,534)
	scene.controls._unhandled_input(drag)
	if scene.controls.movement.x<0.9 or scene.controls.aim.y> -0.9 or not scene.controls.aiming:
		fail("independent multitouch axes")
		return
	touch.pressed = false
	scene.controls._input(touch)
	if scene.controls.aiming or scene.controls.movement.x<0.9:
		fail("independent touch release")
		return
	scene.controls.reset()
	var before: Vector2 = scene.player.position
	scene.player.advance(0.016,Vector2.RIGHT,Vector2.UP)
	if scene.player.position.x<=before.x or scene.player.facing!=Vector2.UP:
		fail("independent movement and aim")
		return
	scene.player.position = Vector2(115,640)
	scene.spawn_enemy("walker")
	var enemy = scene.enemies[0]
	enemy.position = Vector2(250,640)
	await physics_frame
	scene.player.facing = Vector2.RIGHT
	scene.rng.seed = 700
	if not scene.shoot() or scene.player.magazines[0]!=11 or enemy.health>=54.0 or scene.shoot():
		fail("hit detection, ammo and cooldown")
		return
	scene.player.cooldown = 0
	if not scene.player.reload():
		fail("reload initiation")
		return
	scene.player.advance(2.0,Vector2.ZERO,Vector2.RIGHT)
	if scene.player.magazines[0]!=12 or scene.player.reserves[0]!=95:
		fail("reload conservation")
		return
	scene.player.switch_weapon()
	if scene.player.weapon!=1 or scene.player.magazines[1]!=30:
		fail("independent magazines")
		return
	scene._damage(enemy,1000)
	if scene.kills!=1 or scene.enemies.size()!=0 or scene.drops.size()!=1:
		fail("death and reward")
		return
	scene.player.position = scene.drops[0]["at"]
	scene._collect()
	if scene.cash!=4:
		fail("physical pickup")
		return
	scene.toggle_pause()
	var elapsed: float = scene.elapsed
	scene._physics_process(1.0)
	if scene.state!="paused" or scene.elapsed!=elapsed:
		fail("pause")
		return
	scene.toggle_pause()
	scene.spawn_timer = INF
	for sector in range(3):
		scene.sector_kills = scene.QUOTAS[sector]
		scene.sector_spawned = scene.QUOTAS[sector]
		scene._physics_process(0.016)
		if not scene.sector_clear:
			fail("sector completion")
			return
		if sector<2:
			if scene.level.doors.has(sector) or scene.level.path_between(Vector2(1100+1200*sector,640),Vector2(1300+1200*sector,640)).is_empty():
				fail("door and route unlock")
				return
			scene.player.position = Vector2(1260+1200*sector,640)
			scene._physics_process(0.016)
			scene.spawn_timer = INF
			if scene.sector!=sector+1:
				fail("sector transition")
				return
	scene.player.position = Vector2(3480,640)
	scene._physics_process(0.016)
	scene.finish(true)
	var saved := Profile.read(PATH)
	if scene.state!="finished" or saved["runs"]!=1 or saved["wins"]!=1 or saved["cash"]!=4:
		fail("extraction and single save")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS 2D slice movement, multitouch, combat, reload, navigation, sectors and persistence")
	scene.sound.stop_all()
	scene.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	quit(0)
