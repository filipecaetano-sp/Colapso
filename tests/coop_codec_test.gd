extends SceneTree
const State = preload("res://systems/coop_state.gd")
const Codec = preload("res://systems/coop_codec.gd")
const Link = preload("res://systems/coop_link.gd")
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("COOP CODEC FAILED "+reason)
	quit(1)
func _run() -> void:
	var sim := State.new()
	sim.reset([1,2,3,2147483647],"relay")
	sim.combat.quota = 24
	for i in range(State.Combat.CAP):
		sim.combat.spawn(Vector2(100.13+float(i)*17.33,160.37),i%2)
	sim.players[2]["position"] = Vector2(311.13,200.38)
	sim.combat.weapons[2]["reload"] = 1.25
	sim.combat.weapons[3]["revive_progress"] = 3.0
	sim.combat.held = 8.0
	sim.combat.extracted = 5.0
	sim.combat.rest = 3.0
	var positions := sim.snapshot()
	var combat := sim.combat.snapshot()
	var packet := Codec.encode(positions,combat)
	var decoded := Codec.decode(packet)
	if packet.size()!=240 or decoded.is_empty() or decoded["players"].size()!=4 or decoded["combat"]["enemies"].size()!=16:
		_fail("full capacity round trip")
		return
	for id in positions:
		if Vector2(decoded["players"][id][0]).distance_to(positions[id][0])>0.18 or Vector2(decoded["players"][id][1]).distance_to(positions[id][1])>0.001:
			_fail("position or direction precision")
			return
		if int(decoded["combat"]["stats"][id][0])!=int(combat["stats"][id][0]):
			_fail("health precision")
			return
	for size in range(packet.size()):
		if not Codec.decode(packet.slice(0,size)).is_empty():
			_fail("truncated packet")
			return
	var broken := packet.duplicate()
	broken[4] = 255
	if not Codec.decode(broken).is_empty():
		_fail("oversized count")
		return
	broken = packet.duplicate()
	broken[Codec.HEADER+12] = 255
	if not Codec.decode(broken).is_empty():
		_fail("invalid HP")
		return
	broken = packet.duplicate()
	broken.encode_u32(Codec.HEADER+Codec.PLAYER,broken.decode_u32(Codec.HEADER))
	if not Codec.decode(broken).is_empty():
		_fail("duplicate player")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9956
	for i in range(2000):
		broken = packet.duplicate()
		broken[rng.randi_range(0,broken.size()-1)] = rng.randi_range(0,255)
		var result := Codec.decode(broken)
		if not result.is_empty() and (not State.valid_snapshot(result["players"]) or not State.Combat.valid_snapshot(result["combat"])):
			_fail("mutation validation")
			return
	var link := Link.new()
	link.reset(1000)
	if not link.observe(1,240,1050) or not link.observe(4,240,1200) or link.observe(3,240,1300) or link.gaps!=2 or not is_equal_approx(link.gap_percent(),50.0):
		_fail("sequence gap accounting")
		return
	var stamp := link.start_ping(1200)
	if link.pong(stamp-1,1220) or not link.pong(stamp,1240) or link.ping_ms!=40.0 or link.pong(stamp,1241):
		_fail("ping validation")
		return
	if link.timed_out(9200) or not link.timed_out(9201):
		_fail("watchdog")
		return
	print("PASS 0.99.6 240-byte full snapshots, 2000 mutations, gap tracking and timeout")
	quit()
