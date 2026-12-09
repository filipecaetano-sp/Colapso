extends SceneTree
const Progress = preload("res://systems/server_progress.gd")
const Clans = preload("res://systems/server_clans.gd")
var path := ""
func _initialize() -> void:
	call_deferred("_run")
func _clean() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
func _fail(reason: String) -> void:
	push_error("SERVER CLANS FAILED "+reason)
	_clean()
	quit(1)
func _run() -> void:
	path = "user://clans_test_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var old := FileAccess.open(path,FileAccess.WRITE)
	old.store_string(JSON.stringify({"schema":1,"profiles":{"alpha":Progress.fresh()},"ledger":[]}))
	old.close()
	var store := Progress.new()
	var names := ["alpha","bravo","charlie","delta"]
	if not store.open_store(path,names) or int(store.data["schema"])!=2 or not store.data["clans"].is_empty():
		_fail("schema migration")
		return
	if not store.action("alpha","clan_create","wolves") or store.action("bravo","clan_create","wolves") or store.action("alpha","clan_create","other"):
		_fail("unique clan and membership")
		return
	if store.action("bravo","clan_accept","wolves") or not store.action("alpha","clan_invite","bravo") or not store.action("bravo","clan_accept","wolves") or store.action("bravo","clan_invite","charlie"):
		_fail("consent and member permissions")
		return
	if not store.action("alpha","clan_promote","bravo") or not store.action("bravo","clan_invite","charlie") or not store.action("charlie","clan_accept","wolves") or store.action("bravo","clan_kick","alpha"):
		_fail("officer permissions")
		return
	if store.action("alpha","clan_leave","") or store.action("alpha","clan_disband","wolves"):
		_fail("leader protection")
		return
	if not store.action("alpha","clan_transfer","bravo") or store.action("alpha","clan_rank_on","") or not store.action("bravo","clan_rank_on",""):
		_fail("leadership transfer")
		return
	var match_id := "0123456789abcdef0123456789abcdef"
	if not store.settle(match_id,["alpha","bravo","charlie"],1,20,"relay") or not store.settle(match_id,["alpha","bravo","charlie"],1,20,"relay"):
		_fail("clan settlement")
		return
	if int(store.data["clans"]["wolves"]["score"])!=180 or int(store.data["clans"]["wolves"]["wins"])!=1:
		_fail("clan award once")
		return
	var view := store.view("delta")
	if not view["ranking"].is_empty() or not view["clans"]["clan"].is_empty() or view["clans"]["ranking"].size()!=1 or not Clans.valid_view(view["clans"],"delta"):
		_fail("private player XP and clan ranking")
		return
	if not store.settle("11111111111111111111111111111111",["alpha","delta"],1,20,"relay") or int(store.data["clans"]["wolves"]["wins"])!=1:
		_fail("requires two clan operators")
		return
	var reopened := Progress.new()
	if not reopened.open_store(path,names) or reopened.data["clans"]["wolves"]["members"]["bravo"]!="leader" or int(reopened.data["clans"]["wolves"]["score"])!=180:
		_fail("persistent reload")
		return
	if not reopened.action("bravo","clan_rank_off","") or not reopened.view("delta")["clans"]["ranking"].is_empty():
		_fail("clan privacy")
		return
	if not reopened.action("bravo","clan_kick","alpha") or not reopened.action("charlie","clan_leave","") or reopened.action("bravo","clan_disband","wrong") or not reopened.action("bravo","clan_disband","wolves"):
		_fail("safe dissolution")
		return
	_clean()
	print("PASS 1.0.0 clan migration, roles, consent, settlement, privacy and persistence")
	quit()
