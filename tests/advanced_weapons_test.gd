extends SceneTree
const Career = preload("res://systems/career.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const Weapons = preload("res://systems/runner/weapon_profiles.gd")
const Generator = preload("res://systems/gates/gate_generator.gd")
const PATH := "user://advanced_weapons_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	for kind in Arsenal.RECIPES:
		if not Weapons.PROFILES.has(kind):
			fail("recipe without combat profile")
			return
	var generator = Generator.new(38129)
	var found_rifle := false
	var found_precision := false
	for phase in range(1,6):
		for i in range(400):
			for gate in generator.generate(1,phase):
				if gate["id"] == "rifle":
					if phase < 3:
						fail("early rifle gate")
						return
					found_rifle = true
				if gate["id"] == "precision":
					if phase < 5:
						fail("early precision gate")
						return
					found_precision = true
	if not found_rifle or not found_precision:
		fail("advanced gates not generated")
		return
	for phase in range(1,5):
		Career.record(true,0,0,75,PATH,phase)
	Career.record(true,0,0,95,PATH,5,15000,{"scrap":5400,"iron":2700,"steel":980,"copper":200,"parts":220,"military":30,"blueprint":2})
	if not Career.craft_weapon("FUZIL",PATH)["ok"] or not Career.craft_weapon("RIFLE DE PRECISÃO",PATH)["ok"] or not Career.equip_weapon("RIFLE DE PRECISÃO",PATH)["ok"]:
		fail("advanced crafting and equipment")
		return
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	if runner.weapon != "RIFLE DE PRECISÃO" or runner.ammo != 5:
		fail("precision starting weapon")
		return
	for pos in [Vector3(0,0,-8),Vector3(0.2,0,-12),Vector3(0.1,0,-16),Vector3(2.8,0,-10)]:
		runner._spawn_enemy("brute")
		var entry: Dictionary = runner.enemies.back()
		entry["node"].position = runner.player.position+pos
		entry["hp"] = 200.0
	runner._shoot()
	if runner.ammo != 4 or not is_equal_approx(float(runner.enemies[0]["hp"]),120.0) or not is_equal_approx(float(runner.enemies[1]["hp"]),152.0) or float(runner.enemies[2]["hp"]) != 200.0 or float(runner.enemies[3]["hp"]) != 200.0:
		fail("precision bounded secondary target")
		return
	runner._equip_weapon("FUZIL")
	runner._shoot()
	if runner.ammo != 19 or not is_equal_approx(float(runner.enemies[0]["hp"]),81.6):
		fail("rifle elite bonus")
		return
	if Arsenal.selected(Career.read(PATH)) != "RIFLE DE PRECISÃO":
		fail("persistent selection isolation")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS advanced weapon recipes, gate availability and combat mechanics")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL advanced weapons: "+message)
	quit(1)
