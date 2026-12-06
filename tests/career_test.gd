extends SceneTree
const Career = preload("res://systems/career.gd")
const TEST_PATH := "user://career_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.career_path = TEST_PATH
	scene._pause_run()
	var start: Vector3 = scene.player.position
	scene._physics_process(0.5)
	if not paused or not scene.overlay.visible or scene.player.position != start or scene.elapsed != 0.0:
		fail("pause freezes simulation")
		return
	scene._resume_run()
	if paused or scene.overlay.visible:
		fail("resume state")
		return
	scene.elapsed = 75.0
	scene.kills = 10
	scene.collected = 5
	scene._finish_run()
	scene._finish_run()
	var profile := Career.read(TEST_PATH)
	if profile["runs"] != 1 or profile["wins"] != 1 or profile["supplies"] != 100 or not scene.overlay.visible:
		fail("completion rewards or duplicate record")
		return
	var loss := Career.record(false,2,1,10.0,TEST_PATH)
	if loss["earned"] != 9 or loss["career"]["runs"] != 2 or loss["career"]["wins"] != 1:
		fail("loss reward")
		return
	DirAccess.remove_absolute(TEST_PATH)
	print("PASS pause, resume, results and single career reward")
	quit(0)

func fail(message: String) -> void:
	paused = false
	push_error("FAIL career: "+message)
	quit(1)
