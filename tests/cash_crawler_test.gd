extends SceneTree
const Cash = preload("res://systems/runner/cash_pickups.gd")
const Career = preload("res://systems/career.gd")
const Enemies = preload("res://systems/runner/enemy_profiles.gd")
const PATH := "user://cash_crawler_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.next_enemy = INF
	if runner.cash.pickups.size() != 18:
		fail("cash trail count")
		return
	var cash = Cash.new()
	root.add_child(cash)
	cash.spawn(Vector3(0,0.15,-3),5)
	cash.spawn(Vector3(3,0.15,-3),5)
	if cash.advance(Vector3.ZERO,Vector3(0,0,-6),1.0) != 5 or cash.advance(Vector3(0,0,-6),Vector3(0,0,-7),1.1) != 0 or cash.collected != 5:
		fail("swept collection or duplicate payment")
		return
	runner.cash.spawn(Vector3(0,0.15,-0.5),5)
	runner._physics_process(0.2)
	if runner.cash.collected != 5 or paused or runner.elapsed <= 0.0 or runner.hud.cash_label.text != "$ 5":
		fail("seamless collection")
		return
	runner._spawn_enemy("crawler")
	var entry: Dictionary = runner.enemies.back()
	if entry["aim"] > 0.5 or not entry["rig"].has("body") or entry["speed"] >= Enemies.TYPES["walker"]["speed"]:
		fail("crawler profile or rig")
		return
	var node: Node3D = entry["node"]
	node.position = runner.player.position+Vector3(0,0,-5)
	runner.damage = 100.0
	runner._shoot()
	if runner.enemies.size() != 0 or runner.kills != 1:
		fail("crawler hit detection")
		return
	runner.elapsed = runner.run_duration
	runner._finish_run()
	runner._finish_run()
	if Career.read(PATH)["cash"] != 5:
		fail("persistent cash")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS seamless cash pickups, persistent wallet and crawler combat")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL cash crawler: "+message)
	quit(1)
