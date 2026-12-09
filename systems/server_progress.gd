extends RefCounted
# Single-writer private-server persistent data; never loads local player saves.
const Identity = preload("res://systems/server_identity.gd")
const Clans = preload("res://systems/server_clans.gd")
const MAX_VALUE := 1000000000
const MAX_PROFILES := 1024
const MAX_LINKS := 32
const MAX_LEDGER := 1024
const COUNTERS := ["xp","credits","wins","losses","team_kills"]
var path := ""
var data: Dictionary = {"schema":2,"profiles":{},"ledger":[],"clans":{}}
var allowed: Dictionary = {}
static func fresh() -> Dictionary:
	return {"xp":0,"credits":0,"wins":0,"losses":0,"team_kills":0,"ranked":false,"friends":[],"incoming":[]}
static func valid_counter(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and float(value)<=MAX_VALUE and float(value)==floorf(float(value))
static func valid_match_id(value: String) -> bool:
	if value.length()!=32:
		return false
	for c in value:
		if not c in "0123456789abcdef":
			return false
	return true
static func valid_links(values: Variant,owner: String) -> bool:
	if not values is Array or values.size()>MAX_LINKS:
		return false
	var seen := {}
	for name in values:
		if not name is String or not Identity.valid_name(name) or name==owner or seen.has(name):
			return false
		seen[name] = true
	return true
static func valid_data(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema",0)!=2 or not value.get("profiles") is Dictionary or not value.get("ledger") is Array:
		return false
	var profiles: Dictionary = value["profiles"]
	if profiles.size()>MAX_PROFILES or value["ledger"].size()>MAX_LEDGER:
		return false
	var seen := {}
	for key in value["ledger"]:
		if not key is String or not valid_match_id(key) or seen.has(key):
			return false
		seen[key] = true
	for name in profiles:
		if not name is String or not Identity.valid_name(name):
			return false
		var item = profiles[name]
		if not item is Dictionary or not item.get("ranked") is bool:
			return false
		for counter in COUNTERS:
			if not valid_counter(item.get(counter,-1)):
				return false
		if not valid_links(item.get("friends"),name) or not valid_links(item.get("incoming"),name):
			return false
		for other in item["friends"]:
			if not profiles.has(other) or not profiles[other] is Dictionary or not profiles[other].get("friends") is Array or not profiles[other]["friends"].has(name):
				return false
		for other in item["incoming"]:
			if not profiles.has(other) or item["friends"].has(other):
				return false
	return Clans.valid(value.get("clans"),profiles)
func open_store(filename: String,accounts: Array) -> bool:
	if filename.is_empty() or accounts.is_empty() or accounts.size()>256:
		return false
	path = filename
	allowed.clear()
	data = {"schema":2,"profiles":{},"ledger":[],"clans":{}}
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path,FileAccess.READ)
		if file==null or file.get_length()>2097152:
			return false
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary and parsed.get("schema",0)==1 and not parsed.has("clans"):
			parsed["schema"] = 2
			parsed["clans"] = {}
		if not valid_data(parsed):
			return false
		data = parsed
	var next := data.duplicate(true)
	for name in accounts:
		if not name is String or not Identity.valid_name(name):
			return false
		allowed[name] = true
		if not next["profiles"].has(name):
			next["profiles"][name] = fresh()
	return _commit(next)
func _commit(next: Dictionary) -> bool:
	if not valid_data(next):
		return false
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(JSON.stringify(next))
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	data = next
	return true
func settle(match_id: String,names: Array,result: int,kills: int,mission: String) -> bool:
	if result not in [-1,1] or not valid_match_id(match_id) or kills<0 or kills>72 or mission not in ["survival","relay"] or names.size()<2 or names.size()>4:
		return false
	if data["ledger"].has(match_id):
		return true
	var unique := {}
	for name in names:
		if not allowed.has(name) or unique.has(name):
			return false
		unique[name] = true
	var next := data.duplicate(true)
	for name in names:
		var row: Dictionary = next["profiles"][name]
		var field := "wins" if result==1 else "losses"
		row[field] = mini(MAX_VALUE,int(row[field])+1)
		row["team_kills"] = mini(MAX_VALUE,int(row["team_kills"])+kills)
		if result==1:
			row["xp"] = mini(MAX_VALUE,int(row["xp"])+100+mini(kills,72)*2+(40 if mission=="relay" else 0))
			row["credits"] = mini(MAX_VALUE,int(row["credits"])+50+kills)
	if result==1:
		Clans.award(next["clans"],names,kills,mission)
	next["ledger"].append(match_id)
	if next["ledger"].size()>MAX_LEDGER:
		next["ledger"].pop_front()
	return _commit(next)
func action(owner: String,verb: String,target: String) -> bool:
	if not allowed.has(owner):
		return false
	var next := data.duplicate(true)
	var mine: Dictionary = next["profiles"][owner]
	if verb.begins_with("clan_"):
		return Clans.action(next["clans"],allowed,owner,verb,target) and _commit(next)
	if verb=="rank_on" or verb=="rank_off":
		mine["ranked"] = verb=="rank_on"
		return _commit(next)
	if owner==target or not allowed.has(target):
		return false
	var other: Dictionary = next["profiles"][target]
	match verb:
		"request":
			if mine["friends"].has(target) or other["incoming"].has(owner) or other["incoming"].size()>=MAX_LINKS:
				return false
			other["incoming"].append(owner)
		"accept":
			if not mine["incoming"].has(target) or mine["friends"].size()>=MAX_LINKS or other["friends"].size()>=MAX_LINKS:
				return false
			mine["incoming"].erase(target)
			other["incoming"].erase(owner)
			mine["friends"].append(target)
			other["friends"].append(owner)
		"decline":
			if not mine["incoming"].has(target):
				return false
			mine["incoming"].erase(target)
		"remove":
			if not mine["friends"].has(target):
				return false
			mine["friends"].erase(target)
			other["friends"].erase(owner)
		_:
			return false
	return _commit(next)
func view(owner: String) -> Dictionary:
	if not allowed.has(owner):
		return {}
	var mine: Dictionary = data["profiles"][owner].duplicate(true)
	var ranking: Array = []
	for name in allowed:
		var row: Dictionary = data["profiles"][name]
		if row["ranked"]:
			ranking.append({"name":name,"xp":int(row["xp"]),"wins":int(row["wins"])})
	ranking.sort_custom(func(a,b): return a["name"]<b["name"] if a["xp"]==b["xp"] else a["xp"]>b["xp"])
	if ranking.size()>20:
		ranking.resize(20)
	return {"profile":mine,"ranking":ranking,"clans":Clans.view(data["clans"],owner)}
