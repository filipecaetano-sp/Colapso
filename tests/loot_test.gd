extends SceneTree
const Loot = preload("res://systems/loot_catalog.gd")
const Pickups = preload("res://systems/runner/loot_pickups.gd")
const Career = preload("res://systems/career.gd")
const PATH := "user://loot_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 187
	var counts := Loot.empty()
	var empty_rolls := 0
	for i in range(20000):
		var drop := Loot.roll(rng,"walker",1)
		if drop.is_empty():
			empty_rolls += 1
		else:
			counts[drop["id"]] += 1
	if empty_rolls < 5400 or empty_rolls > 6200 or counts["scrap"] < 6500 or counts["scrap"] > 7500 or counts["blueprint"] <= 0:
		fail("weighted loot distribution")
		return
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.next_enemy = INF
	runner.loot.spawn("scrap",3,Vector3(0,0.18,-2))
	runner.loot.spawn("parts",1,Vector3(0,0.18,-3))
	runner.loot.spawn("iron",2,Vector3(3.5,0.18,-2))
	runner._physics_process(0.7)
	if runner.loot.bag["scrap"] != 3 or runner.loot.bag["parts"] != 1 or runner.loot.bag["iron"] != 0 or paused:
		fail("continuous loot pickup")
		return
	runner._spawn_enemy("boss")
	var entry: Dictionary = runner.enemies.back()
	entry["node"].position = runner.player.position+Vector3(0,0,-7)
	runner.damage = 300.0
	runner._shoot()
	var boss_drop := false
	for drop in runner.loot.drops:
		if drop["id"] == "military" and drop["count"] == 2:
			boss_drop = true
	if not boss_drop:
		fail("guaranteed boss drop")
		return
	runner.hp = 0.0
	runner._finish_run()
	runner._finish_run()
	var saved := Career.read(PATH)
	if saved["loot_scrap"] != 2 or saved["loot_parts"] != 1 or saved["loot_iron"] != 0 or saved["runs"] != 1:
		fail("retention and single reward")
		return
	Career.record(true,0,0,75.0,PATH,1,0,{"scrap":4,"iron":2})
	if Career.read(PATH)["loot_scrap"] != 6 or Career.read(PATH)["loot_iron"] != 2:
		fail("victory retention")
		return
	var inventory = load("res://scenes/inventory.tscn").instantiate()
	root.add_child(inventory)
	if inventory.quantities.size() != Loot.ITEMS.size():
		fail("inventory view")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS loot distribution, physical collection, boss rewards and persistent inventory")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL loot: "+message)
	quit(1)
