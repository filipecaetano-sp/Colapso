extends SceneTree
const Career = preload("res://systems/career.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const Loot = preload("res://systems/loot_catalog.gd")
const Recycling = preload("res://systems/recycling_catalog.gd")
const Enemy = preload("res://systems/runner/enemy_profiles.gd")
const PATH := "user://economy_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	Career.record(true,0,0,75,PATH,1,100,{"scrap":24,"iron":8})
	if Career.recycle("steel",1,PATH)["ok"] or Career.recycle("iron",0,PATH)["ok"] or Career.recycle("blueprint",1,PATH)["ok"]:
		fail("invalid or locked exchange")
		return
	if not Career.recycle("iron",2,PATH)["ok"]:
		fail("valid exchange")
		return
	var after := Career.read(PATH)
	if after["loot_scrap"] != 0 or after["loot_iron"] != 14 or after["cash"] != 100 or Career.recycle("iron",1,PATH)["ok"]:
		fail("resource deduction")
		return
	for stage in range(2,5):
		Career.record(true,0,0,95,PATH,stage)
	var inventory = load("res://scenes/inventory.tscn").instantiate()
	inventory.career_path = PATH
	root.add_child(inventory)
	if inventory.exchange_buttons["steel"].disabled:
		fail("exchange availability in UI")
		return
	inventory.exchange_buttons["steel"].pressed.emit()
	if Career.read(PATH)["loot_steel"] != 2 or Career.read(PATH)["loot_iron"] != 6:
		fail("UI exchange persistence")
		return
	for i in range(Career.PROJECT_MILESTONE-1):
		if Career.record(true,0,0,95,PATH,5)["project_bonus"]:
			fail("early guaranteed fragment")
			return
	Career.record(false,0,0,95,PATH,5)
	var bonus := Career.record(true,0,0,95,PATH,5)
	if not bonus["project_bonus"] or Career.read(PATH)["loot_blueprint"] != 1:
		fail("guaranteed fragment milestone")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS recycling validation, inventory integration and project milestone")
	for profile in [[18,0.45,0.55,0.4],[32,0.65,0.75,0.65],[48,0.8,0.9,0.85]]:
		var samples: Array = []
		for seed in range(24):
			var hours: Array = simulate(seed,profile)
			if hours.size() != Arsenal.RECIPES.size()-1:
				fail("economy completion")
				return
			samples.append(hours)
		var medians: Array = []
		for i in range(Arsenal.RECIPES.size()-1):
			var values: Array = []
			for sample in samples:
				values.append(sample[i])
			values.sort()
			medians.append(snappedf(float(values[12]),0.01))
		print("ECONOMY assumed profile ",profile," cumulative hours (no recycling): ",medians)
	print("PASS economy simulation across 72 seeded careers")
	quit(0)

func simulate(seed_value: int, profile: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+1000
	var bag := Loot.empty()
	var stage := 1
	var cash := 0
	var boss_wins := 0
	var seconds := 0.0
	var times: Array = []
	var order: Array = Arsenal.RECIPES.keys()
	order.erase(Arsenal.STARTER)
	for run in range(3000):
		var duration: float = float(Career.stage_profile(stage)["duration"])
		var won: bool = rng.randf() < float(profile[2])
		var fraction: float = 1.0 if won else 0.65
		var played: float = duration*fraction
		seconds += played+15.0
		var run_bag := Loot.empty()
		for i in range(roundi(float(profile[0])*fraction)):
			var kind: String = Enemy.choose(rng,stage,float(Career.stage_profile(stage)["fast_chance"]))
			var drop := Loot.roll(rng,kind,stage)
			if not drop.is_empty() and rng.randf() < float(profile[1]):
				run_bag[drop["id"]] += int(drop["count"])
		if stage == 5 and won:
			if rng.randf() < float(profile[1]):
				run_bag["military"] += 2
			boss_wins += 1
			if boss_wins%Career.PROJECT_MILESTONE == 0:
				run_bag["blueprint"] += 1
		var retained := Loot.retained(run_bag,won)
		for key in bag:
			bag[key] += int(retained[key])
		var t := 6.0
		while t < duration-5.0 and t < played:
			for i in range(3):
				if t+0.45*i < played and rng.randf() < float(profile[3]):
					cash += 5
			t += 11.0
		if won:
			stage = mini(5,stage+1)
		while times.size() < order.size():
			var recipe: Dictionary = Arsenal.RECIPES[order[times.size()]]
			var affordable: bool = cash >= int(recipe["cash"]) and stage >= int(recipe["stage"])
			for key in recipe["materials"]:
				affordable = affordable and int(bag[key]) >= int(recipe["materials"][key])
			if not affordable:
				break
			cash -= int(recipe["cash"])
			for key in recipe["materials"]:
				bag[key] -= int(recipe["materials"][key])
			times.append(seconds/3600.0)
		if times.size() == order.size():
			break
	return times

func fail(message: String) -> void:
	push_error("FAIL economy: "+message)
	quit(1)
