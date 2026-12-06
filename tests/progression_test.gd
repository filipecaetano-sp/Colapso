extends SceneTree
const Career = preload("res://systems/career.gd")
const Campaign = preload("res://systems/campaign.gd")
const PATH := "user://progression_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	if Career.purchase("damage",PATH)["ok"] or Career.read(PATH)["unlocked_stage"] != 1:
		fail("initial purchase or unlock")
		return
	var result := Career.record(true,100,10,75.0,PATH,1)
	if not result["unlocked"] or result["career"]["unlocked_stage"] != 2:
		fail("stage unlock")
		return
	Career.record(true,0,0,75,PATH,1)
	Career.record(false,0,0,20,PATH,2)
	if Career.read(PATH)["unlocked_stage"] != 2:
		fail("replay or loss unlocked stage")
		return
	var before: int = Career.read(PATH)["supplies"]
	var purchase := Career.purchase("damage",PATH)
	if not purchase["ok"] or purchase["career"]["supplies"] != before-60 or purchase["career"]["upgrade_damage"] != 1:
		fail("purchase persistence")
		return
	if Career.cost("damage",1) != 120 or Career.cost("damage",5) != -1 or Career.purchase("unknown",PATH)["ok"]:
		fail("price and cap")
		return
	var first := Career.stage_profile(1)
	var last := Career.stage_profile(5)
	if last["duration"] <= first["duration"] or last["enemy_health"] <= first["enemy_health"] or last["spawn_scale"] >= first["spawn_scale"]:
		fail("difficulty profile")
		return
	set_meta("colapso_stage",5)
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	if runner.stage != 2 or not is_equal_approx(runner.damage,21.0) or runner.run_duration != 80.0:
		fail("gameplay integration and locked-stage protection")
		return
	runner.queue_free()
	await process_frame
	# The second map remains locked until the final residential stage is won.
	Career.record(false,0,0,80,PATH,2)
	if Career.read(PATH)["unlocked_stage"] != 2:
		fail("campaign loss unlock")
		return
	for phase in range(2,6):
		Career.record(true,0,0,95,PATH,phase)
	if Career.read(PATH)["unlocked_stage"] != 6 or Campaign.map_index(6) != 2 or Campaign.phase(6) != 1 or not Campaign.boss_stage(10):
		fail("second map unlock")
		return
	set_meta("colapso_stage",10)
	var plaza = load("res://scenes/runner.tscn").instantiate()
	plaza.career_path = PATH
	root.add_child(plaza)
	plaza.set_physics_process(false)
	if plaza.stage != 6 or plaza.run_duration != 100.0 or not plaza.has_node("AbandonedSquare") or plaza.has_node("WeatheredSuburb"):
		fail("second map integration and locked-stage guard")
		return
	var plaza_world: Node3D = plaza.get_node("AbandonedSquare")
	var batches := 0
	for chunk in plaza_world.get_children():
		for node in chunk.get_children():
			if node is MultiMeshInstance3D:
				batches += 1
	if batches < 100:
		fail("plaza geometry")
		return
	plaza.queue_free()
	await process_frame
	print("PASS second campaign map unlock, geometry and phase progression")
	for phase in range(6,10):
		Career.record(true,0,0,100,PATH,phase)
	Career.record(false,0,0,100,PATH,10)
	if Career.read(PATH)["unlocked_stage"] != 10:
		fail("market remains locked on failed extraction")
		return
	Career.record(true,0,0,120,PATH,10)
	if Career.read(PATH)["unlocked_stage"] != 11 or Campaign.MAX_STAGE != 25 or Campaign.phase(11) != 1 or not Campaign.boss_stage(15):
		fail("market campaign progression")
		return
	set_meta("colapso_stage",15)
	var market = load("res://scenes/runner.tscn").instantiate()
	market.career_path = PATH
	root.add_child(market)
	market.set_physics_process(false)
	if market.stage != 11 or market.run_duration != 125.0 or not market.has_node("AbandonedMarket") or market.has_node("AbandonedSquare"):
		fail("market scene or locked-stage guard")
		return
	var market_world: Node3D = market.get_node("AbandonedMarket")
	var market_batches := 0
	var market_signs := 0
	for chunk in market_world.get_children():
		for node in chunk.get_children():
			if node is MultiMeshInstance3D:
				market_batches += 1
			elif node is Label3D:
				market_signs += 1
	if market_batches < 100 or market_signs < 3 or market.obstacles.is_empty():
		fail("market visual geometry and obstacles")
		return
	market.queue_free()
	await process_frame
	print("PASS third map unlock, market geometry and mission progression")
	for phase in range(11,15):
		Career.record(true,0,0,145,PATH,phase)
	Career.record(false,0,0,145,PATH,15)
	if Career.read(PATH)["unlocked_stage"] != 15:
		fail("avenue remains locked after failure")
		return
	Career.record(true,0,0,145,PATH,15)
	if Career.read(PATH)["unlocked_stage"] != 16 or Campaign.phase(16) != 1 or not Campaign.boss_stage(20):
		fail("avenue campaign progression")
		return
	set_meta("colapso_stage",20)
	var avenue = load("res://scenes/runner.tscn").instantiate()
	avenue.career_path = PATH
	root.add_child(avenue)
	avenue.set_physics_process(false)
	if avenue.stage != 16 or avenue.run_duration != 150.0 or not avenue.has_node("AbandonedAvenue"):
		fail("avenue scene or locked-stage guard")
		return
	var avenue_world: Node3D = avenue.get_node("AbandonedAvenue")
	var avenue_batches := 0
	var avenue_wheels := 0
	for chunk in avenue_world.get_children():
		for node in chunk.get_children():
			if node is MultiMeshInstance3D:
				avenue_batches += 1
				if node.multimesh.mesh is CylinderMesh:
					avenue_wheels += node.multimesh.instance_count
	if avenue_batches < 100 or avenue_wheels < 100 or avenue.obstacles.is_empty():
		fail("avenue geometry and road barriers")
		return
	avenue.queue_free()
	await process_frame
	for phase in range(16,20):
		Career.record(true,0,0,170,PATH,phase)
	var completion := Career.record(true,0,0,170,PATH,20)
	if not completion["region_completed"] or Career.record(true,0,0,170,PATH,20)["region_completed"] or Career.read(PATH)["completed_stage"] != 20 or Career.read(PATH)["unlocked_stage"] != 21:
		fail("campaign final stage cap")
		return
	print("PASS fourth map, avenue geometry and twenty-stage progression")
	# An existing completed Subúrbio save opens Rodovia automatically.
	var legacy_path := "user://legacy_region_test.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("career","unlocked_stage",20)
	legacy.set_value("career","completed_stage",20)
	legacy.set_value("career","cash",123)
	if legacy.save(legacy_path) != OK or Career.read(legacy_path)["unlocked_stage"] != 21 or Career.read(legacy_path)["cash"] != 123:
		fail("completed-region save migration")
		return
	DirAccess.remove_absolute(legacy_path)
	set_meta("colapso_stage",25)
	var highway = load("res://scenes/runner.tscn").instantiate()
	highway.career_path = PATH
	root.add_child(highway)
	highway.set_physics_process(false)
	if highway.stage != 21 or highway.run_duration != 100.0 or not highway.has_node("ClosedHighway") or highway.obstacles.is_empty():
		fail("highway integration")
		return
	highway._spawn_enemy("armored")
	var armored: Dictionary = highway.enemies.back()
	if armored["kind"] != "armored" or float(armored["hp"]) <= 82.0:
		fail("armored infected profile")
		return
	highway.queue_free()
	await process_frame
	print("PASS highway region, legacy save migration and armored infected")
	# Cross-map regression: recycling and boss rewards keep their old rules.
	Career.record(true,0,0,75,PATH,1,0,{"scrap":24,"iron":8})
	if not Career.recycle("iron",2,PATH)["ok"] or Career.recycle("iron",1,PATH)["ok"] or Career.recycle("blueprint",1,PATH)["ok"]:
		fail("recycling regression")
		return
	var recycled := Career.read(PATH)
	if recycled["loot_scrap"] != 0 or recycled["loot_iron"] != 14:
		fail("recycling resource deduction")
		return
	var remaining: int = Career.PROJECT_MILESTONE-int(recycled["colossus_extractions"])%Career.PROJECT_MILESTONE
	for i in range(remaining-1):
		if Career.record(true,0,0,95,PATH,5)["project_bonus"]:
			fail("early project milestone")
			return
	Career.record(false,0,0,95,PATH,5)
	if not Career.record(true,0,0,120,PATH,10)["project_bonus"] or Career.read(PATH)["loot_blueprint"] != 1:
		fail("cross-map guaranteed project milestone")
		return
	print("PASS cross-map recycling and guaranteed project reward")
	remove_meta("colapso_stage")
	DirAccess.remove_absolute(PATH)
	var shop = load("res://scenes/upgrades.tscn").instantiate()
	root.add_child(shop)
	if shop.buttons.size() != 4:
		fail("shop UI")
		return
	print("PASS progression purchases, stage unlocks and gameplay integration")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL progression: "+message)
	quit(1)
