extends RefCounted
const MAX_ENEMIES := 20
const TYPES = {
	"crawler":{"hp":28.0,"speed":0.75,"damage":14.0,"lateral":0.42,"size":Vector3(1,1,1),"radius":0.95,"aim":0.34,"variant":0},
	"walker":{"hp":45.0,"speed":1.15,"damage":12.0,"lateral":0.48,"size":Vector3(1,1,1),"radius":0.8,"aim":1.1,"variant":0},
	"runner":{"hp":32.0,"speed":2.5,"damage":10.0,"lateral":0.80,"size":Vector3(0.84,1.02,0.84),"radius":0.75,"aim":1.1,"variant":1},
	"brute":{"hp":105.0,"speed":0.65,"damage":24.0,"lateral":0.28,"size":Vector3(1.40,1.20,1.35),"radius":1.0,"aim":1.3,"variant":2},
	"armored":{"hp":82.0,"speed":1.0,"damage":18.0,"lateral":0.38,"size":Vector3(1.13,1.07,1.13),"radius":0.9,"aim":1.2,"variant":2},
	"boss":{"hp":240.0,"speed":0.30,"damage":28.0,"lateral":0.95,"size":Vector3(1.75,1.65,1.65),"radius":1.25,"aim":1.8,"variant":2}
}

static func choose(rng: RandomNumberGenerator, stage: int, fast_chance: float) -> String:
	if stage >= 21 and rng.randf() < 0.16:
		return "armored"
	var roll: float = rng.randf()
	var brute_chance: float = minf(0.25,0.08+0.035*(stage-2))
	if stage >= 2 and roll < brute_chance:
		return "brute"
	if roll >= maxf(0.70,0.82-0.02*(stage-1)):
		return "crawler"
	if roll < clampf(fast_chance,0.0,0.7):
		return "runner"
	return "walker"

static func is_horde(elapsed: float, duration: float) -> bool:
	var progress: float = elapsed/maxf(duration,1.0)
	return (progress >= 0.30 and progress < 0.38) or (progress >= 0.65 and progress < 0.73)

static func profile(kind: String, health_scale: float) -> Dictionary:
	var data: Dictionary = TYPES.get(kind,TYPES["walker"]).duplicate()
	data["hp"] = float(data["hp"])*health_scale if kind != "boss" else float(data["hp"])
	return data
