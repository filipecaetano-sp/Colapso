extends SceneTree
const State = preload("res://systems/coop_state.gd")
const Combat = preload("res://systems/coop_combat.gd")
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("COOP COMBAT FAILED "+reason)
	quit(1)
func _run() -> void:
	var sim := State.new()
	sim.reset([1,2])
	sim.combat.spawn_left = 100.0
	var start: Vector2 = sim.players[2]["position"]
	sim.combat.spawn(start+Vector2(100,0))
	if not sim.accept(2,1,Vector2.ZERO,Vector2.RIGHT,true) or sim.accept(2,2,Vector2.ZERO,Vector2(INF,0),true):
		_fail("invalid aim")
		return
	sim.step(0.05)
	if int(sim.combat.weapons[2]["mag"])!=11 or int(sim.combat.enemies[1]["hp"])!=20:
		_fail("server shot damage and ammo")
		return
	sim.step(0.05)
	if int(sim.combat.weapons[2]["mag"])!=11:
		_fail("fire cadence")
		return
	for i in range(5):
		sim.accept(2,i+3,Vector2.ZERO,Vector2.RIGHT,true)
		sim.step(0.05)
	if sim.combat.kills!=1 or int(sim.combat.weapons[2]["mag"])!=10:
		_fail("kill accounting")
		return
	sim.accept(2,9,Vector2.ZERO,Vector2.RIGHT,false,true)
	for i in range(14):
		sim.step(0.1)
	if int(sim.combat.weapons[2]["mag"])!=12 or int(sim.combat.weapons[2]["reserve"])!=94:
		_fail("reload conservation")
		return
	sim.combat.spawn(start)
	sim.step(0.05)
	if int(sim.combat.weapons[2]["hp"])!=92:
		_fail("enemy damage")
		return
	if not Combat.valid_snapshot(sim.combat.snapshot()):
		_fail("valid combat snapshot")
		return
	var invalid := sim.combat.snapshot()
	invalid["stats"][2][1] = 999
	if Combat.valid_snapshot(invalid):
		_fail("invalid combat snapshot accepted")
		return
	sim.combat.weapons[2]["hp"] = 0
	var stopped: Vector2 = sim.players[2]["position"]
	sim.accept(2,10,Vector2.RIGHT,Vector2.RIGHT,true)
	sim.step(0.1)
	if stopped!=sim.players[2]["position"]:
		_fail("downed movement")
		return
	sim.combat.weapons[1]["hp"] = 0
	sim.step(0.1)
	if sim.combat.result!=-1:
		_fail("squad defeat")
		return
	sim.reset([1,2])
	for wave in range(1,4):
		sim.combat.rest = 0.0
		sim.combat.spawned = sim.combat.quota
		sim.combat.enemies.clear()
		sim.step(0.05)
	if sim.combat.result!=1:
		_fail("three wave victory")
		return
	print("PASS 0.99.4 authoritative combat, ammo, cadence, damage, defeat and victory")
	sim.reset([1,2,3,4],"relay")
	sim.combat.spawn_left = 100.0
	if sim.combat.quota!=14:
		_fail("four player quota")
		return
	sim.remove(4)
	if sim.combat.quota!=12:
		_fail("disconnect quota adjustment")
		return
	sim.combat.weapons[2]["hp"] = 0
	sim.players[1]["position"] = sim.players[2]["position"]+Vector2(100,0)
	var seq := 0
	for i in range(35):
		seq += 1
		sim.accept(1,seq,Vector2.ZERO,Vector2.ZERO,false,false,true)
		sim.step(0.1)
	if sim.combat.weapons[2]["hp"]!=0:
		_fail("distant revive")
		return
	sim.players[1]["position"] = sim.players[2]["position"]
	for i in range(15):
		seq += 1
		sim.accept(1,seq,Vector2.ZERO,Vector2.ZERO,false,false,true)
		sim.step(0.1)
	if float(sim.combat.weapons[2]["revive_progress"])<1.4:
		_fail("revive progress")
		return
	for i in range(5):
		sim.step(0.1)
	if float(sim.combat.weapons[2]["revive_progress"])!=0.0:
		_fail("stale revive input")
		return
	for i in range(31):
		seq += 1
		sim.accept(1,seq,Vector2.ZERO,Vector2.ZERO,false,false,true)
		sim.step(0.1)
	if sim.combat.weapons[2]["hp"]!=40 or sim.combat.weapons[2]["revives"]!=1:
		_fail("revive completion")
		return
	sim.combat.weapons[2]["hp"] = 0
	for i in range(35):
		seq += 1
		sim.accept(1,seq,Vector2.ZERO,Vector2.ZERO,false,false,true)
		sim.step(0.1)
	if sim.combat.weapons[2]["hp"]!=0:
		_fail("revive limit")
		return
	sim.reset([1,2],"relay")
	for wave in range(1,4):
		sim.combat.rest = 0.0
		sim.combat.spawn_left = 100.0
		sim.combat.spawned = sim.combat.quota
		sim.combat.enemies.clear()
		sim.players[1]["position"] = Vector2(850,400)
		sim.players[2]["position"] = Vector2(850,400)
		sim.step(0.1)
		if sim.combat.wave!=wave or sim.combat.extracting:
			_fail("relay requires objective")
			return
		sim.players[1]["position"] = Combat.RELAYS[wave-1]
		for i in range(81):
			sim.step(0.1)
			if sim.combat.wave!=wave or sim.combat.extracting:
				break
	if not sim.combat.extracting or sim.combat.result!=0:
		_fail("relay extraction stage")
		return
	sim.players[1]["position"] = Combat.EXIT
	for i in range(51):
		sim.step(0.1)
	if sim.combat.result!=0:
		_fail("extraction requires whole living team")
		return
	sim.players[2]["position"] = Combat.EXIT
	for i in range(51):
		sim.step(0.1)
	if sim.combat.result!=1 or not Combat.valid_snapshot(sim.combat.snapshot()):
		_fail("shared extraction victory")
		return
	print("PASS 0.99.5 shared relay objectives, squad scaling, bounded revive and extraction")
	quit()
