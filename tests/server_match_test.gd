extends SceneTree
const Identity = preload("res://systems/server_identity.gd")
const Rooms = preload("res://systems/server_rooms.gd")
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("SERVER MATCH FAILED "+reason)
	quit(1)
func _run() -> void:
	var auth := Identity.new()
	var key := Crypto.new().generate_random_bytes(32)
	if not auth.configure({"alpha":key.hex_encode(),"bravo":Crypto.new().generate_random_bytes(32).hex_encode()}):
		_fail("account configuration")
		return
	var nonce := auth.begin(22,"alpha","relay",100)
	var response := Identity.proof(key,nonce,"alpha",22,"relay",6,"client")
	var accepted := auth.verify(22,response,200,6)
	if accepted.is_empty() or not Crypto.new().constant_time_compare(accepted["proof"],Identity.proof(key,nonce,"alpha",22,"relay",6,"server")) or not auth.verify(22,response,201,6).is_empty() or not auth.begin(23,"alpha","relay",201).is_empty():
		_fail("challenge replay or duplicate session")
		return
	auth.remove(22)
	nonce = auth.begin(23,"alpha","relay",300)
	if not auth.verify(23,response,400,6).is_empty():
		_fail("replayed proof for new peer")
		return
	nonce = auth.begin(23,"alpha","relay",500)
	if not auth.verify(23,Identity.proof(key,nonce,"alpha",23,"relay",6,"client"),7000,6).is_empty():
		_fail("expired proof")
		return
	var rooms := Rooms.new()
	var a := rooms.join(10,"relay",0)
	var b := rooms.join(11,"survival",0)
	if a==0 or b==0 or a==b or rooms.join(12,"relay",0)!=a or rooms.join(13,"survival",0)!=b:
		_fail("mission partition")
		return
	for id in [10,11,12,13]:
		rooms.ready(id,true)
	if not rooms.start(a,100) or not rooms.start(b,100):
		_fail("two room starts")
		return
	var ga: Dictionary = rooms.rooms[a]
	var gb: Dictionary = rooms.rooms[b]
	if rooms.accepts(10,gb["generation"]) or not rooms.accepts(10,ga["generation"]) or ga["state"].players.has(11) or gb["state"].players.has(10):
		_fail("cross room input or snapshot")
		return
	if rooms.join(14,"relay",200)==a:
		_fail("late join active room")
		return
	rooms.remove(10)
	if ga["state"].players.has(10) or not gb["state"].players.has(11):
		_fail("disconnect isolation")
		return
	rooms.stop(a,300)
	if not gb["active"] or ga["active"]:
		_fail("room lifecycle isolation")
		return
	print("PASS 0.99.8 challenge proof, replay rejection, duplicate identity and room isolation")
	quit()
