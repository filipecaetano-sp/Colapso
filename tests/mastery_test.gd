extends SceneTree
const Career = preload("res://systems/career.gd")
const Mastery = preload("res://systems/mastery.gd")
const PATH := "user://mastery_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	if Mastery.level(99) != 1 or Mastery.level(100) != 2 or Mastery.level(400) != 3 or Mastery.threshold(10) != 8100:
		fail("level curve")
		return
	Career.record(false,0,0,1,PATH,1,0,{},{"PISTOLA":95,"SMG":9000})
	var before := Career.read(PATH)
	if before[Mastery.key("PISTOLA")] != 95 or before[Mastery.key("SMG")] != 0:
		fail("owned-only XP")
		return
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.next_enemy = INF
	runner._spawn_enemy("walker")
	var entry: Dictionary = runner.enemies.back()
	entry["node"].position = runner.player.position+Vector3(0,0,-6)
	runner.damage = 100.0
	runner._shoot()
	if runner.mastery_earned.get("PISTOLA",0) != 5:
		fail("kill experience")
		return
	runner._equip_weapon("SMG")
	runner._spawn_enemy("crawler")
	entry = runner.enemies.back()
	entry["node"].position = runner.player.position+Vector3(0,0,-6)
	runner.damage = 100.0
	runner._shoot()
	if runner.mastery_earned.has("SMG"):
		fail("locked temporary weapon XP")
		return
	runner.hp = 0.0
	runner._finish_run()
	runner._finish_run()
	var saved := Career.read(PATH)
	if saved[Mastery.key("PISTOLA")] != 100 or saved[Mastery.key("SMG")] != 0:
		fail("XP retention and single reward")
		return
	var next_runner = load("res://scenes/runner.tscn").instantiate()
	next_runner.career_path = PATH
	root.add_child(next_runner)
	next_runner.set_physics_process(false)
	if not is_equal_approx(next_runner.damage,20.4) or not is_equal_approx(next_runner.rate,3.03):
		fail("permanent mastery bonuses")
		return
	next_runner.ammo = 1
	next_runner._start_reload()
	if not is_equal_approx(next_runner.reload_left,1.4/1.015):
		fail("mastery reload")
		return
	var bench = load("res://scenes/arsenal.tscn").instantiate()
	bench.career_path = PATH
	root.add_child(bench)
	if not bench.cards["PISTOLA"]["mastery"].text.contains("02 / 10") or bench.cards["SMG"]["mastery"].visible:
		fail("mastery display")
		return
	Career.record(true,0,0,75,PATH,1,0,{},{"PISTOLA":999999})
	if Career.read(PATH)[Mastery.key("PISTOLA")] != 8100 or Mastery.level(8100) != 10:
		fail("maximum XP")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS mastery curve, owned weapon experience, persistence and permanent bonuses")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL mastery: "+message)
	quit(1)
