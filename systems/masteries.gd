extends RefCounted
const Weapons = preload("res://systems/weapons.gd")
const TRACKS := ["pistol","smg","shotgun","rifle","precision","lmg","energy","elemental","launcher","knife","grenade","turret","armor","premium"]
const WEAPON_TRACKS := ["pistol","smg","shotgun","rifle","precision","lmg","energy","elemental","launcher"]
const CATEGORY_MAP := {"Pistolas":"pistol","Submetralhadoras":"smg","Escopetas":"shotgun","Rifles":"rifle","Precisão":"precision","Metralhadoras":"lmg","Energia":"energy","Elementais":"elemental","Lançadores":"launcher"}
const NAMES := {"pistol":"Pistolas","smg":"Submetralhadoras","shotgun":"Escopetas","rifle":"Rifles","precision":"Precisão","lmg":"Metralhadoras","energy":"Energia","elemental":"Elementais","launcher":"Lançadores","knife":"Faca","grenade":"Granadas","turret":"Torres","armor":"Armaduras","premium":"Munição premium"}
const THRESHOLDS := [0.0,500.0,2000.0,5000.0,10000.0,20000.0]
const ARMOR_THRESHOLDS := [0.0,100.0,300.0,700.0,1500.0,3000.0]
const MAX_POINTS := 10000000.0
const MAX_RUN_POINTS := 200000.0
const RANK_LEVELS := [1,5,10,20,35,50,75,100]
const RANK_NAMES := ["Recruta","Soldado","Cabo","Sargento","Tenente","Capitão","Major","Comandante"]

static func weapon_track(index: int) -> String:
	if index<0 or index>=Weapons.DATA.size():
		return ""
	return str(CATEGORY_MAP.get(Weapons.category(index),""))

static func thresholds(track: String) -> Array:
	return ARMOR_THRESHOLDS if track=="armor" else THRESHOLDS

static func clean_points(value: Variant,cap: float=MAX_POINTS) -> float:
	if not (value is int or value is float):
		return 0.0
	var amount := float(value)
	return clampf(amount,0.0,cap) if is_finite(amount) else 0.0

static func points(data: Dictionary,track: String) -> float:
	return clean_points(data.get("mastery_"+track,0.0)) if track in TRACKS else 0.0

static func rank_for(value: float,track: String) -> int:
	var rank := 0
	var limits: Array = thresholds(track)
	for i in range(1,limits.size()):
		if value>=float(limits[i]):
			rank = i
	return rank

static func rank(data: Dictionary,track: String) -> int:
	return rank_for(points(data,track),track)

static func next_threshold(data: Dictionary,track: String) -> float:
	var limits: Array = thresholds(track)
	return float(limits[mini(rank(data,track)+1,limits.size()-1)])

static func credit(usage: Dictionary,track: String,amount: float) -> void:
	if track not in TRACKS or not is_finite(amount) or amount<=0.0:
		return
	usage[track] = minf(MAX_RUN_POINTS,clean_points(usage.get(track,0.0),MAX_RUN_POINTS)+amount)

static func bank(data: Dictionary,usage: Dictionary) -> int:
	var reward := 0
	for track in TRACKS:
		var old := points(data,track)
		var added := clean_points(usage.get(track,0.0),MAX_RUN_POINTS)
		var total := minf(MAX_POINTS,old+added)
		data["mastery_"+track] = total
		reward += 2*maxi(0,rank_for(total,track)-rank_for(old,track))
	return reward

static func apply_weapon(spec: Dictionary,data: Dictionary,index: int) -> void:
	# Reload only, so category mastery does not distort base damage balance.
	spec["reload"] *= 1.0-0.02*rank(data,weapon_track(index))

static func damage_factor(data: Dictionary,track: String) -> float:
	return 1.0+0.03*rank(data,track) if track in ["knife","grenade","turret"] else 1.0

static func armor_factor(data: Dictionary) -> float:
	return 1.0+0.02*rank(data,"armor")

static func premium_factor(data: Dictionary) -> float:
	return 1.0+0.01*rank(data,"premium")

static func career_rank(level: int) -> String:
	var index := 0
	for i in range(RANK_LEVELS.size()):
		if level>=RANK_LEVELS[i]:
			index = i
	return RANK_NAMES[index]

static func bonus_text(track: String,level: int) -> String:
	if track in WEAPON_TRACKS:
		return "-%d%% tempo de recarga" % (2*level)
	if track=="armor":
		return "+%d%% proteção das peças equipadas" % (2*level)
	if track=="premium":
		return "+%d%% multiplicador da munição premium" % level
	return "+%d%% dano" % (3*level)
