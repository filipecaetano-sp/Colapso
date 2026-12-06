extends RefCounted
const PATH := "user://colapso_2d.cfg"
const SLOTS := ["helmet","vest","boots"]
const LABELS := {"helmet":"Capacete tático","vest":"Colete reforçado","boots":"Botas de combate"}
const PROTECTION := {"helmet":0.06,"vest":0.16,"boots":0.04}
static func read(path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var data := {}
	for key in ["runs","wins","kills","cash","xp"]:
		data[key] = maxi(0,int(cfg.get_value("career",key,0)))
	for slot in SLOTS:
		data["owned_"+slot] = bool(cfg.get_value("equipment","owned_"+slot,false))
		data["equip_"+slot] = data["owned_"+slot] and bool(cfg.get_value("equipment","equip_"+slot,true))
	return data
static func record(won: bool,kills: int,cash: int,path: String = PATH,loot: Array = []) -> Error:
	var data := read(path)
	data["runs"] += 1
	data["wins"] += int(won)
	data["kills"] += maxi(0,kills)
	data["cash"] += maxi(0,cash)
	data["xp"] += maxi(0,kills)*5+(100 if won else 0)
	if won:
		for slot in loot:
			if slot in SLOTS and not data["owned_"+slot]:
				data["owned_"+slot] = true
				data["equip_"+slot] = true
	return _save(data,path)
static func set_equipped(slot: String,enabled: bool,path: String = PATH) -> Error:
	if slot not in SLOTS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not data["owned_"+slot]:
		return ERR_UNAVAILABLE
	data["equip_"+slot] = enabled
	return _save(data,path)
static func _save(data: Dictionary,path: String) -> Error:
	var cfg := ConfigFile.new()
	for key in data:
		cfg.set_value("equipment" if key.begins_with("owned_") or key.begins_with("equip_") else "career",key,data[key])
	return cfg.save(path)
static func protection(gear: Dictionary) -> float:
	var total := 0.0
	for slot in SLOTS:
		if gear.get(slot,false):
			total += float(PROTECTION[slot])
	return total

