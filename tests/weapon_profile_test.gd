extends SceneTree
const Weapons = preload("res://systems/runner/weapon_profiles.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/runner.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._apply_gate({"stat":"damage","amount":10,"category":0,"label":"DANO","cost":0})
	scene._apply_gate({"stat":"rate","amount":20,"category":0,"label":"CADÊNCIA","cost":0})
	scene._equip_weapon("ESCOPETA")
	if not is_equal_approx(scene.damage,49.5) or not is_equal_approx(scene.rate,1.92) or scene.ammo != 6:
		fail("shotgun or upgrade carryover")
		return
	scene._equip_weapon("SMG")
	if not is_equal_approx(scene.damage,16.5) or not is_equal_approx(scene.rate,6.0) or scene.ammo != 25:
		fail("SMG or upgrade carryover")
		return
	scene._equip_weapon("PISTOLA DUPLA")
	if not is_equal_approx(scene.damage,22.0) or not is_equal_approx(scene.rate,4.8) or scene.ammo != 24:
		fail("dual pistol or upgrade carryover")
		return
	scene._equip_weapon("PISTOLA")
	if not is_equal_approx(scene.damage,22.0) or not is_equal_approx(scene.rate,3.6) or scene.ammo != 12:
		fail("weapon swap stacking")
		return
	var bounded: Dictionary = Weapons.stats("ESCOPETA",1000.0,1000.0)
	if bounded["damage"] > 90 or bounded["rate"] > 9:
		fail("stat bounds")
		return
	var panel_text: String = scene._gate_text({"category":0,"amount":10,"label":"DANO"})
	if panel_text != "+10%\nDANO":
		fail("gate label formatting")
		return
	print("PASS weapon profiles, upgrade persistence and gate labels")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL weapon profile: "+message)
	quit(1)
