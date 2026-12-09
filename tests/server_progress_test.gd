extends SceneTree
const Progress = preload("res://systems/server_progress.gd")
var path := ""
func _initialize() -> void:
	call_deferred("_run")
func _fail(message: String) -> void:
	push_error("SERVER PROGRESS FAILED "+message)
	_clean()
	quit(1)
func _clean() -> void:
	if not path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
func _run() -> void:
	path = "user://progress_test_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var store := Progress.new()
	var accounts := ["alpha","bravo","charlie"]
	if not store.open_store(path,accounts):
		_fail("initialize")
		return
	var match_id := "0123456789abcdef0123456789abcdef"
	if not store.settle(match_id,["alpha","bravo"],1,20,"relay") or not store.settle(match_id,["alpha","bravo"],1,20,"relay"):
		_fail("settlement")
		return
	if int(store.view("alpha")["profile"]["xp"])!=180 or int(store.view("alpha")["profile"]["credits"])!=70 or int(store.view("alpha")["profile"]["wins"])!=1 or int(store.view("charlie")["profile"]["xp"])!=0:
		_fail("idempotent rewards")
		return
	if store.settle("11111111111111111111111111111111",["alpha","alpha"],1,2,"relay") or store.settle("22222222222222222222222222222222",["alpha","bravo"],0,0,"relay"):
		_fail("invalid/aborted settlement")
		return
	if not store.action("alpha","rank_on","") or store.view("bravo")["ranking"].size()!=1:
		_fail("opt-in ranking")
		return
	if store.action("bravo","accept","alpha") or not store.action("alpha","request","bravo") or not store.action("bravo","accept","alpha"):
		_fail("friend consent")
		return
	var reopened := Progress.new()
	if not reopened.open_store(path,accounts) or int(reopened.view("alpha")["profile"]["xp"])!=180 or not reopened.view("bravo")["profile"]["friends"].has("alpha"):
		_fail("persistent reload")
		return
	if not reopened.settle(match_id,["alpha","bravo"],1,20,"relay") or int(reopened.view("alpha")["profile"]["wins"])!=1:
		_fail("persistent replay protection")
		return
	if not reopened.action("bravo","remove","alpha") or not reopened.view("alpha")["profile"]["friends"].is_empty():
		_fail("reciprocal removal")
		return
	if not reopened.action("alpha","rank_off","") or not reopened.view("bravo")["ranking"].is_empty():
		_fail("ranking privacy")
		return
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("invalid")
	file.close()
	var invalid := Progress.new()
	if invalid.open_store(path,accounts):
		_fail("corrupt storage accepted")
		return
	_clean()
	print("PASS 0.99.9 persistent rewards, idempotency, private ranking and mutual friends")
	quit()
