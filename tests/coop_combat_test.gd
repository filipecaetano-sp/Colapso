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
	quit()
