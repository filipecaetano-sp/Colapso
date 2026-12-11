extends RefCounted
class_name EnemyProfiles

# Each family declares a movement and art contract, not merely a tint.
const PROFILES := {
	"common":{"clip":"walk","stride":60.8,"speed":94.0,"accel":1350.0,"brake":1800.0,"reverse":2700.0,"turn":16.0,"low":false},
	"runner":{"clip":"run","stride":101.0,"speed":158.0,"accel":1350.0,"brake":1800.0,"reverse":2700.0,"turn":18.0,"low":false},
	"brute":{"clip":"brute_walk","stride":44.6,"speed":64.0,"accel":1050.0,"brake":1500.0,"reverse":2100.0,"turn":11.0,"low":false},
	"limper":{"clip":"limp","stride":45.6,"speed":72.0,"accel":1200.0,"brake":1800.0,"reverse":2400.0,"turn":14.0,"low":false},
	"dragger":{"clip":"drag","stride":32.4,"speed":54.0,"accel":1050.0,"brake":1600.0,"reverse":2200.0,"turn":12.0,"low":false},
	"crawler":{"clip":"crawl","stride":40.0,"speed":48.0,"accel":1100.0,"brake":1700.0,"reverse":2400.0,"turn":15.0,"low":true}
}

static func validate_manifest(manifest: Dictionary) -> bool:
	if int(manifest.get("schema",0))!=2 or manifest.get("directions",[]).size()!=48:
		return false
	var clips: Dictionary = manifest.get("clips",{})
	for family in PROFILES:
		var profile: Dictionary = PROFILES[family]
		if float(profile["stride"])<=0.0 or int(clips.get(profile["clip"],0))<10:
			return false
		for action in ["idle","attack","hit","death"]:
			var key: String = ("crawl_"+action) if profile["low"] else (("brute_"+action) if family=="brute" else action)
			if int(clips.get(key,0))<3:
				return false
	for row in manifest["directions"]:
		for clip in clips:
			if not row["clips"].has(clip):
				return false
	return true
