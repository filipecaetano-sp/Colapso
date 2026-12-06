extends RefCounted
const FILE := "user://preferences.cfg"

static func read() -> Dictionary:
	var config := ConfigFile.new()
	config.load(FILE)
	return {"volume":clampf(float(config.get_value("audio","volume",0.8)),0,1),"shadows":bool(config.get_value("graphics","shadows",true))}

static func save(volume: float, shadows: bool) -> Error:
	var config := ConfigFile.new()
	config.set_value("audio","volume",clampf(volume,0,1))
	config.set_value("graphics","shadows",shadows)
	return config.save(FILE)

static func apply_audio(volume: float) -> void:
	AudioServer.set_bus_mute(0,volume <= 0.0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.001)))
