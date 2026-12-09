extends SceneTree
const State = preload("res://systems/coop_state.gd")
var lobby
var host_mode := false
var phase := 0
var started := 0
var remote_id := 0
var initial := Vector2.ZERO
var shot_observed := false
var observed_ping := false
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("COOP FAILED "+reason)
	if is_instance_valid(lobby):
		lobby._close_peer()
	quit(1)
func _run() -> void:
	host_mode = OS.get_cmdline_user_args().has("host")
	var sim := State.new()
	sim.reset([1,2])
	if sim.accept(3,1,Vector2.RIGHT) or sim.accept(2,1,Vector2(INF,0)) or not sim.accept(2,1,Vector2(100,0)) or sim.accept(2,1,Vector2.LEFT):
		_fail("input validation")
		return
	var before: Vector2 = sim.players[2]["position"]
	sim.step(0.05)
	if not is_equal_approx(sim.players[2]["position"].x-before.x,10.0):
		_fail("authoritative speed")
		return
	for i in range(10):
		sim.step(0.1)
	var stopped: Vector2 = sim.players[2]["position"]
	sim.step(0.1)
	if stopped!=sim.players[2]["position"] or not State.valid_snapshot(sim.snapshot()):
		_fail("stale input or snapshot")
		return
	lobby = load("res://scenes/multiplayer.tscn").instantiate()
	root.add_child(lobby)
	started = Time.get_ticks_msec()
	if host_mode:
		lobby._host()
		if lobby.peer==null:
			_fail("cannot host")
			return
		print("COOP HOST LISTENING")
	else:
		lobby.address.text = "127.0.0.1"
		lobby._join()
	process_frame.connect(_tick)
func _tick() -> void:
	if Time.get_ticks_msec()-started>18000:
		_fail("network timeout phase "+str(phase))
		return
	if host_mode:
		if phase==0 and lobby.members.size()==2:
			for id in lobby.members:
				if id!=1:
					remote_id = id
			if not bool(lobby.members[1]):
				lobby._toggle_ready()
			if lobby._can_start():
				lobby._start_room()
				initial = lobby.net_state.players[remote_id]["position"]
				lobby.net_state.combat.spawn_left = 10.0
				lobby.net_state.combat.spawn(initial+Vector2(140,0),0)
				phase = 1
		elif phase==1 and lobby.room_active:
			var at: Vector2 = lobby.net_state.players[remote_id]["position"]
			if at.x>initial.x+45.0 and lobby.net_state.combat.kills>=1 and int(lobby.net_state.combat.weapons[remote_id]["mag"])<State.Combat.MAG:
				phase = 4
		elif phase==4 and lobby.room_active:
			if Time.get_ticks_msec()-started>3000:
				lobby._stop_room()
				phase = 2
		elif phase==2 and lobby.members.size()==1:
			print("PASS cooperative ENet host authority, remote movement, room end and disconnect")
			lobby._close_peer()
			quit()
	else:
		if phase==0 and not lobby.connecting and lobby.members.size()==2:
			lobby._toggle_ready()
			phase = 1
		elif phase==1 and lobby.room_active:
			var id: int = lobby.multiplayer.get_unique_id()
			initial = lobby.room.targets[id][0]
			lobby.room.controls.left_id = 0
			lobby.room.controls.movement = Vector2.RIGHT
			lobby.room.controls.right_id = 1
			lobby.room.controls.aim = Vector2.RIGHT
			lobby.room.controls.aiming = true
			phase = 2
		elif phase==2:
			if lobby.room_active:
				var id: int = lobby.multiplayer.get_unique_id()
				lobby.room.controls.movement = Vector2.ZERO if Vector2(lobby.room.targets[id][0]).x>initial.x+55.0 else Vector2.RIGHT
				lobby.room.controls.aim = Vector2.RIGHT
				lobby.room.controls.aiming = true
				if not lobby.room.combat_data.is_empty() and int(lobby.room.combat_data["kills"])>=1 and int(lobby.room.combat_data["stats"][id][1])<State.Combat.MAG and Vector2(lobby.room.targets[id][0]).x>initial.x+10.0:
					phase = 3
			else:
				_fail("room stopped before snapshot observed")
		elif phase==3 and lobby.room_active:
			observed_ping = observed_ping or lobby.link.ping_ms>=0.0
		elif phase==3 and not lobby.room_active:
			if not observed_ping:
				_fail("missing ping echo")
				return
			print("PASS 0.99.6 real compact transport and ping echo")
			print("PASS cooperative ENet client handshake, snapshot and return to lobby")
			lobby._disconnect()
			quit()
