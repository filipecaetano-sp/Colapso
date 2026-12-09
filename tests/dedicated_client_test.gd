extends SceneTree
var lobby
var started := 0
var phase := 0
var initial := Vector2.ZERO
var match_seen := 0
var own_id := 0
var movement_seen := false
var peer_seen := false
var ping_seen := false
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("DEDICATED FAILED "+reason)
	if is_instance_valid(lobby):
		lobby._close_peer()
	quit(1)
func _run() -> void:
	lobby = load("res://scenes/multiplayer.tscn").instantiate()
	root.add_child(lobby)
	lobby.address.text = "wss://localhost" if OS.get_environment("COLAPSO_TEST_WSS")=="1" else "127.0.0.1"
	lobby.server_port.value = 24562 if OS.get_environment("COLAPSO_TEST_WSS")=="1" else 24561
	lobby.account_name.text = OS.get_environment("COLAPSO_TEST_ACCOUNT")
	lobby.account_key.text = OS.get_environment("COLAPSO_TEST_KEY")
	lobby.mission_picker.select(1 if OS.get_environment("COLAPSO_TEST_MISSION")=="relay" else 0)
	started = Time.get_ticks_msec()
	lobby._join_dedicated()
	process_frame.connect(_tick)
func _tick() -> void:
	var now := Time.get_ticks_msec()
	if now-started>18000:
		_fail("timeout phase "+str(phase))
		return
	if phase==0 and not lobby.connecting and lobby.members.size()==2:
		if lobby.members.has(1) or not lobby.dedicated_remote or not lobby.auth_confirmed or lobby.display_names.size()!=2 or lobby.progress_view.get("profile",{}).is_empty():
			_fail("server counted as operator")
			return
		lobby._toggle_ready()
		phase = 1
	elif phase==1 and lobby.room_active:
		own_id = lobby.multiplayer.get_unique_id()
		if lobby.room.targets.size()!=2 or lobby.room.targets.has(1) or not lobby.room.targets.has(own_id):
			_fail("incorrect dedicated roster")
			return
		if lobby.room.combat_data.get("mode","")!=OS.get_environment("COLAPSO_TEST_MISSION"):
			_fail("wrong mission / room isolation")
			return
		initial = lobby.room.targets[own_id][0]
		match_seen = now
		lobby.room.controls.left_id = 0
		lobby.room.controls.movement = Vector2.RIGHT
		phase = 2
	elif phase==2:
		if not lobby.room_active:
			if movement_seen and peer_seen and ping_seen:
				_finish()
			else:
				_fail("ended before validation")
			return
		var point: Vector2 = lobby.room.targets[own_id][0]
		if point.x>initial.x+35.0:
			movement_seen = true
			lobby.room.controls.movement = Vector2.ZERO
		peer_seen = peer_seen or (lobby.room.combat_data.get("stats",{}).size()==2 and not lobby.room.combat_data.get("stats",{}).has(1))
		ping_seen = ping_seen or lobby.link.ping_ms>=0.0
		if movement_seen and peer_seen and ping_seen and now-match_seen>2500:
			_finish()
func _finish() -> void:
	print("PASS dedicated independent authority, two real clients, movement and ping")
	lobby._disconnect()
	quit()
