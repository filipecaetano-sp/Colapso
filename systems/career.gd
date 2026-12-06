extends RefCounted
const FILE := "user://career.cfg"

static func read(path: String = FILE) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var result: Dictionary = {}
	for key in ["runs","wins","kills","plates","supplies","best_seconds"]:
		result[key] = maxi(0,int(cfg.get_value("career",key,0)))
	return result

static func reward(won: bool, kills: int, plates: int, seconds: float) -> int:
	return (50 if won else 0)+maxi(0,kills)*2+maxi(0,plates)*3+floori(maxf(seconds,0)/5)

static func record(won: bool, kills: int, plates: int, seconds: float, path: String = FILE) -> Dictionary:
	var career: Dictionary = read(path)
	var earned: int = reward(won,kills,plates,seconds)
	career["runs"] += 1
	career["wins"] += 1 if won else 0
	career["kills"] += maxi(0,kills)
	career["plates"] += maxi(0,plates)
	career["supplies"] += earned
	career["best_seconds"] = maxi(int(career["best_seconds"]),floori(maxf(seconds,0)))
	var cfg := ConfigFile.new()
	for key in career:
		cfg.set_value("career",key,career[key])
	var error := cfg.save(path)
	return {"earned":earned,"career":career,"saved":error == OK}
