extends RefCounted
class_name LabArsenal

# Fictional gameplay balance, not real firearm specifications.
const ORDER := ["rifle","pistol","shotgun","knife"]
const PROFILES := {
	"rifle":{"label":"FUZIL","capacity":30,"reserve":90,"damage":24,"interval":0.135,"reload":1.65,"range":900.0,"pellets":1,"spread":0.0,"reward":30,"sound":"shot"},
	"pistol":{"label":"PISTOLA","capacity":12,"reserve":48,"damage":30,"interval":0.27,"reload":1.15,"range":620.0,"pellets":1,"spread":0.0,"reward":12,"sound":"pistol"},
	"shotgun":{"label":"ESPINGARDA","capacity":6,"reserve":24,"damage":18,"interval":0.75,"reload":2.1,"range":340.0,"pellets":5,"spread":0.30,"reward":6,"sound":"shotgun"},
	"knife":{"label":"FACA","capacity":0,"reserve":0,"damage":36,"interval":0.42,"reload":0.0,"range":73.0,"pellets":1,"spread":0.0,"reward":0,"sound":"knife"}
}
const GRENADE_COUNT := 3
const GRENADE_FUSE := 0.85
const GRENADE_THROW := 250.0
const GRENADE_RADIUS := 120.0
const GRENADE_DAMAGE := 96

static func profile(id: String) -> Dictionary:
	return PROFILES[id]

static func next_weapon(id: String) -> String:
	return ORDER[posmod(ORDER.find(id)+1,ORDER.size())]
