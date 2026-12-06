extends RefCounted
const PATH := "user://colapso_2d.cfg"
static func read(path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var data := {}
	for key in ["runs","wins","kills","cash","xp"]:
		data[key] = maxi(0,int(cfg.get_value("career",key,0)))
	return data
static func record(won: bool,kills: int,cash: int,path: String = PATH) -> Error:
	var data := read(path)
	data["runs"] += 1
	data["wins"] += int(won)
	data["kills"] += maxi(0,kills)
	data["cash"] += maxi(0,cash)
	data["xp"] += maxi(0,kills)*5+(100 if won else 0)
	var cfg := ConfigFile.new()
	for key in data:
		cfg.set_value("career",key,data[key])
	return cfg.save(path)
