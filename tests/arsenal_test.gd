extends SceneTree
const Career = preload("res://systems/career.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const PATH := "user://arsenal_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var base := Career.read(PATH)
	if Arsenal.selected(base) != "PISTOLA" or not Arsenal.owned(base,"PISTOLA") or Career.craft_weapon("SMG",PATH)["ok"] or Career.equip_weapon("ESCOPETA",PATH)["ok"]:
		fail("starter and locked weapons")
		return
	Career.record(true,0,0,75,PATH,1,1250,{"scrap":425,"iron":210,"steel":43,"copper":22})
	var bench = load("res://scenes/arsenal.tscn").instantiate()
	bench.career_path = PATH
	root.add_child(bench)
	if bench.cards.size() != Arsenal.RECIPES.size() or bench.cards["ESCOPETA"]["action"].disabled or not bench.cards["SMG"]["action"].disabled:
		fail("crafting view eligibility")
		return
	bench.cards["ESCOPETA"]["action"].pressed.emit()
	var crafted := Career.read(PATH)
	if not Arsenal.owned(crafted,"ESCOPETA") or crafted["cash"] != 250 or crafted["loot_scrap"] != 50 or crafted["loot_iron"] != 30 or crafted["loot_steel"] != 5 or Career.craft_weapon("ESCOPETA",PATH)["ok"]:
		fail("atomic recipe deduction and duplicate unlock")
		return
	bench.cards["ESCOPETA"]["action"].pressed.emit()
	if Arsenal.selected(Career.read(PATH)) != "ESCOPETA":
		fail("persistent equipment")
		return
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	if runner.weapon != "ESCOPETA" or runner.ammo != 6 or runner.damage != 45.0:
		fail("initial combat loadout")
		return
	runner._equip_weapon("SMG")
	if runner.weapon != "SMG" or Arsenal.owned(Career.read(PATH),"SMG") or Arsenal.selected(Career.read(PATH)) != "ESCOPETA":
		fail("temporary weapon isolation")
		return
	Career.record(true,0,0,80,PATH,2,500,{"scrap":200,"iron":100,"copper":10})
	if not Career.craft_weapon("PISTOLA DUPLA",PATH)["ok"] or not Arsenal.owned(Career.read(PATH),"PISTOLA DUPLA"):
		fail("multiword ownership persistence")
		return
	if not Career.equip_weapon("PISTOLA DUPLA",PATH)["ok"] or Arsenal.selected(Career.read(PATH)) != "PISTOLA DUPLA":
		fail("dual loadout persistence")
		return
	DirAccess.remove_absolute(PATH)
	print("PASS permanent crafting, resource deductions, loadouts and temporary weapon isolation")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL arsenal: "+message)
	quit(1)
