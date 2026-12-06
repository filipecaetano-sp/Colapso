extends RefCounted
# Permanent experience for owned weapons only. Levels never reset.
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const MAX_LEVEL := 10

static func key(kind: String) -> String:
	return "xp_"+Arsenal.ownership_key(kind)

static func threshold(level: int) -> int:
	var n: int = clampi(level,1,MAX_LEVEL)-1
	return 100*n*n

static func level(xp: int) -> int:
	for rank in range(MAX_LEVEL,0,-1):
		if xp >= threshold(rank):
			return rank
	return 1

static func experience(kind: String) -> int:
	match kind:
		"boss": return 60
		"brute": return 12
		"armored": return 10
		"runner": return 7
		"crawler": return 4
		_: return 5

static func bonuses(xp: int) -> Dictionary:
	var n: int = level(xp)-1
	return {"damage":1.0+0.02*n,"rate":1.0+0.01*n,"reload":1.0+0.015*n}

static func progress(xp: int) -> float:
	var rank: int = level(xp)
	if rank >= MAX_LEVEL:
		return 1.0
	return clampf(float(xp-threshold(rank))/float(threshold(rank+1)-threshold(rank)),0.0,1.0)
