extends RefCounted
# Campaign loot is independently rolled on every run; geometry keeps its seed.
const PISTOL_RESERVE := 48
const PERMANENT_CACHE_CHANCE := 0.0075
const PERMANENT_MINIBOSS_CHANCE := 0.01
const PERMANENT_BOSS_CHANCE := 0.035
const KNIFE_DAMAGE := 34.0
const KNIFE_REACH := 64.0
const KNIFE_COOLDOWN := 0.46
const WEAPON_WEIGHTS := [0,30,24,20,12,7,5,2]
const RARITY_WEIGHTS := [63,25,9,2.7,0.3]
const ENEMIES := ["walker","runner","brute","spitter","charger","shielded","bloater","regenerator","frostguard"]
const ENEMY_WEIGHTS := [
	[50,30,8,5,3,1,2,1,0],
	[35,25,10,8,6,5,5,4,2],
	[24,20,13,10,9,7,7,6,4]
]
static func weighted(rng: RandomNumberGenerator,weights: Array) -> int:
	var total := 0.0
	for value in weights:
		total += float(value)
	var roll := rng.randf()*total
	for i in range(weights.size()):
		roll -= float(weights[i])
		if roll<0.0:
			return i
	return weights.size()-1
static func roll_cache(rng: RandomNumberGenerator) -> Dictionary:
	var permanent := rng.randf()<PERMANENT_CACHE_CHANCE
	return {"weapon":weighted(rng,WEAPON_WEIGHTS),"tier":maxi(1,weighted(rng,RARITY_WEIGHTS)) if permanent else weighted(rng,RARITY_WEIGHTS),"permanent":permanent}
static func enemy_kind(rng: RandomNumberGenerator,stage: int,completed: int) -> String:
	return ENEMIES[weighted(rng,ENEMY_WEIGHTS[clampi(completed+int(stage>=2),0,2)])]
static func boss_role(completed: int,spawned: int,quota: int) -> String:
	if quota<=0 or spawned!=quota-1:
		return ""
	return "subchief" if completed==1 else ("final" if completed==2 else "")
