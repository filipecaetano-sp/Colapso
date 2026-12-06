extends RefCounted

# Prototype game balance; values are not real-world weapon specifications.
const PROFILES = {
	"PISTOLA":{"damage":20.0,"rate":3.0,"capacity":12,"reload":1.4,"range":18.0,"lateral":2.5,"muzzle":-0.245},
	"ESCOPETA":{"damage":45.0,"rate":1.6,"capacity":6,"reload":1.8,"range":12.0,"lateral":2.8,"muzzle":-0.81},
	"SMG":{"damage":15.0,"rate":5.0,"capacity":25,"reload":1.6,"range":16.0,"lateral":2.3,"muzzle":-0.54},
	"PISTOLA DUPLA":{"damage":20.0,"rate":4.0,"capacity":24,"reload":1.75,"range":18.0,"lateral":2.5,"muzzle":-0.245},
	"FUZIL":{"damage":32.0,"rate":3.8,"capacity":20,"reload":2.0,"range":22.0,"lateral":2.4,"muzzle":-0.79},
	"RIFLE DE PRECISÃO":{"damage":80.0,"rate":1.1,"capacity":5,"reload":2.4,"range":28.0,"lateral":1.8,"muzzle":-0.98}
}

static func get_profile(kind: String) -> Dictionary:
	return PROFILES.get(kind,PROFILES["PISTOLA"]).duplicate()

static func stats(kind: String, damage_multiplier: float, rate_multiplier: float) -> Dictionary:
	var result: Dictionary = get_profile(kind)
	result["damage"] = clampf(float(result["damage"])*damage_multiplier,5,90)
	result["rate"] = clampf(float(result["rate"])*rate_multiplier,1,9)
	return result
