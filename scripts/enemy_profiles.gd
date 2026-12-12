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

# Individual behavior contract: seconds, pixels and angular half-width in degrees.
const BEHAVIOR := {
	"common":{"lead":0.0,"flank":0.0,"hold":0.22,"cone":65.0,"repath":0.36,"separation":0.24},
	"runner":{"lead":0.38,"flank":28.0,"hold":0.16,"cone":48.0,"repath":0.24,"separation":0.46},
	"brute":{"lead":0.0,"flank":0.0,"hold":0.76,"cone":80.0,"repath":0.48,"separation":0.10},
	"limper":{"lead":0.10,"flank":12.0,"hold":0.30,"cone":58.0,"repath":0.40,"separation":0.27},
	"dragger":{"lead":0.0,"flank":0.0,"hold":0.42,"cone":72.0,"repath":0.46,"separation":0.18},
	"crawler":{"lead":0.20,"flank":42.0,"hold":0.28,"cone":52.0,"repath":0.32,"separation":0.39}
}

static func pursuit_goal(kind: String, origin: Vector2, target: Vector2, target_velocity: Vector2, side: float) -> Vector2:
	var profile: Dictionary = BEHAVIOR[kind]
	var weight := smoothstep(72.0,180.0,origin.distance_to(target))
	var lead := (target_velocity*float(profile["lead"])).limit_length(78.0)
	# Explicit screen-space handedness: +side turns RIGHT toward DOWN.
	var axis := origin.direction_to(target)
	var flank := Vector2(-axis.y,axis.x)*float(profile["flank"])*signf(side)
	return target+(lead+flank)*weight

static func attack_contains(kind: String, heading: Vector2, offset: Vector2) -> bool:
	if offset.length_squared()<1.0:
		return true
	return heading.normalized().dot(offset.normalized())>=cos(deg_to_rad(float(BEHAVIOR[kind]["cone"])))

static func separated_direction(direction: Vector2, separation: Vector2, kind: String) -> Vector2:
	if direction.is_zero_approx():
		return Vector2.ZERO
	var lateral := direction.orthogonal()
	var bias := clampf(separation.dot(lateral),-1.0,1.0)*float(BEHAVIOR[kind]["separation"])
	return (direction+lateral*bias).normalized()

# Authored strike clips end in extension; play them back into the ready pose.
# Short impact hold, then a smooth return over the remaining recovery lock.
static func recovery_phase(remaining: float, duration: float, hold: float) -> float:
	if hold<=0.0:
		return 0.0
	var elapsed := clampf(duration-remaining,0.0,hold)
	return 1.0-smoothstep(hold*0.22,hold,elapsed)

static func action_clip(family: String,action: String) -> String:
	if family=="common":
		return action
	if family=="crawler":
		return "crawl_"+action
	return family+"_"+action

static func validate_manifest(manifest: Dictionary) -> bool:
	if BEHAVIOR.size()!=PROFILES.size() or int(manifest.get("schema",0))!=2 or manifest.get("directions",[]).size()!=48:
		return false
	var clips: Dictionary = manifest.get("clips",{})
	for family in PROFILES:
		if not BEHAVIOR.has(family):
			return false
		var profile: Dictionary = PROFILES[family]
		if float(profile["stride"])<=0.0 or int(clips.get(profile["clip"],0))<10:
			return false
		for action in ["idle","attack","hit","death"]:
			var key: String = action_clip(str(family),action)
			if int(clips.get(key,0))<3:
				return false
	for row in manifest["directions"]:
		for clip in clips:
			if not row["clips"].has(clip):
				return false
	return true
