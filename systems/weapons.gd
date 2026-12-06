extends RefCounted
const DATA = [
	{"name":"Pistola","damage":26.0,"capacity":12,"interval":0.28,"reload":1.15,"range":650.0,"pellets":1,"spread":0.035,"reserve":96,"sound":"pistol","impact_force":155.0,"recoil":3.8,"kick":14.0,"muzzle":32.0,"trace_width":1.6},
	{"name":"Submetralhadora","damage":15.0,"capacity":30,"interval":0.09,"reload":1.65,"range":540.0,"pellets":1,"spread":0.11,"reserve":180,"sound":"smg","impact_force":95.0,"recoil":2.6,"kick":9.0,"muzzle":38.0,"trace_width":1.3},
	{"name":"Escopeta","damage":16.0,"capacity":6,"interval":0.72,"reload":2.0,"range":380.0,"pellets":7,"spread":0.24,"reserve":48,"sound":"shotgun","impact_force":85.0,"recoil":8.0,"kick":48.0,"muzzle":42.0,"trace_width":2.0}
]

const TIERS := ["Comum","Incomum","Raro","Épico","Lendário"]
const COLORS := [Color("#d0d3c5"),Color("#85c38c"),Color("#82b7ec"),Color("#c39ae9"),Color("#e7ba69")]
const MAX_UPGRADE := 5
static func effective(index: int,tier: int=0,rank: int=0) -> Dictionary:
	var spec: Dictionary = DATA[clampi(index,0,DATA.size()-1)].duplicate()
	tier = clampi(tier,0,TIERS.size()-1)
	rank = clampi(rank,0,MAX_UPGRADE)
	spec["damage"] *= 1.0+0.09*tier+0.06*rank
	spec["reload"] *= maxf(0.65,1.0-0.035*tier-0.04*rank)
	spec["interval"] *= maxf(0.75,1.0-0.015*tier-0.02*rank)
	spec["tier"] = tier
	spec["rank"] = rank
	return spec
static func upgrade_cost(rank: int) -> Dictionary:
	var next_rank := clampi(rank,0,MAX_UPGRADE)+1
	return {"cash":65*next_rank,"parts":2*next_rank}
static func roll_tier(rng: RandomNumberGenerator,sector: int) -> int:
	# Each recovered weapon has at least uncommon quality.
	var roll := rng.randf()
	var bonus := clampi(sector,0,2)*0.025
	if roll < 0.015+bonus*0.25:
		return 4
	if roll < 0.08+bonus:
		return 3
	if roll < 0.32+bonus:
		return 2
	return 1
