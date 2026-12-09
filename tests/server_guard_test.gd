extends SceneTree
const Guard = preload("res://systems/server_guard.gd")
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("SERVER GUARD FAILED "+reason)
	quit(1)
func _run() -> void:
	var guard := Guard.new()
	for id in range(2,14):
		if not guard.admit(id,"127.0.0.1",0):
			_fail("admission")
			return
		guard.remove(id)
	if guard.admit(14,"127.0.0.1",100) or not guard.admit(14,"127.0.0.1",60000):
		_fail("IP budget")
		return
	for i in range(80):
		if not guard.charge(14,"input",60000):
			_fail("normal RPC budget")
			return
	for i in range(16):
		if guard.charge(14,"input",60000):
			_fail("flood allowed")
			return
	if not guard.should_drop(14) or guard.charge(99,"input",60000):
		_fail("kick threshold or unknown identity")
		return
	guard.remove(14)
	if not guard.admit(15,"127.0.0.2",61000):
		_fail("independent source")
		return
	for i in range(8):
		if not guard.charge(15,"social",61000):
			_fail("normal social budget")
			return
	if guard.charge(15,"social",61000) or not guard.charge(15,"social",62000) or not guard.idle(15,242001):
		_fail("social limit or idle")
		return
	print("PASS 1.0.1 bounded admission, RPC flood, social limits and idle cleanup")
	quit()
