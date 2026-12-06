extends RefCounted
const Loot = preload("res://systems/loot_catalog.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const Mastery = preload("res://systems/mastery.gd")
const Recycling = preload("res://systems/recycling_catalog.gd")
const Campaign = preload("res://systems/campaign.gd")
const PROJECT_MILESTONE := 12
const FILE := "user://career.cfg"
const MAX_STAGE := Campaign.MAX_STAGE
const MAX_LEVEL := 5
const UPGRADES = {
	"damage":{"title":"Potência","description":"+5% de dano inicial por nível","base_cost":60},
	"rate":{"title":"Cadência","description":"+4% de cadência inicial por nível","base_cost":65},
	"reload":{"title":"Recarga","description":"+6% de velocidade de recarga por nível","base_cost":55},
	"armor":{"title":"Proteção","description":"−4% de dano de contato e colisão por nível","base_cost":75}
}

static func read(path: String = FILE) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var result: Dictionary = {}
	for key in ["runs","wins","kills","plates","supplies","best_seconds","cash","colossus_extractions"]:
		result[key] = maxi(0,int(cfg.get_value("career",key,0)))
	result["unlocked_stage"] = clampi(int(cfg.get_value("career","unlocked_stage",1)),1,MAX_STAGE)
	result["completed_stage"] = clampi(int(cfg.get_value("career","completed_stage",int(result["unlocked_stage"])-1)),0,int(result["unlocked_stage"]))
	result["unlocked_stage"] = mini(MAX_STAGE,maxi(int(result["unlocked_stage"]),int(result["completed_stage"])+1))
	for key in UPGRADES:
		result["upgrade_"+key] = clampi(int(cfg.get_value("career","upgrade_"+key,0)),0,MAX_LEVEL)
	for key in Loot.ITEMS:
		result["loot_"+key] = maxi(0,int(cfg.get_value("career","loot_"+key,0)))
	for kind in Arsenal.RECIPES:
		result[Arsenal.ownership_key(kind)] = kind == Arsenal.STARTER or bool(cfg.get_value("career",Arsenal.ownership_key(kind),false))
		result[Mastery.key(kind)] = clampi(int(cfg.get_value("career",Mastery.key(kind),0)),0,Mastery.threshold(Mastery.MAX_LEVEL))
	result["selected_weapon"] = str(cfg.get_value("career","selected_weapon",Arsenal.STARTER))
	result["selected_weapon"] = Arsenal.selected(result)
	return result

static func _save(career: Dictionary, path: String) -> Error:
	var cfg := ConfigFile.new()
	for key in career:
		cfg.set_value("career",key,career[key])
	return cfg.save(path)

static func cost(key: String, level: int) -> int:
	if not UPGRADES.has(key) or level < 0 or level >= MAX_LEVEL:
		return -1
	return int(UPGRADES[key]["base_cost"])*(level+1)

static func purchase(key: String, path: String = FILE) -> Dictionary:
	var career := read(path)
	if not UPGRADES.has(key):
		return {"ok":false,"message":"Melhoria inválida.","career":career}
	var field := "upgrade_"+key
	var level: int = int(career[field])
	var price: int = cost(key,level)
	if price < 0:
		return {"ok":false,"message":"Nível máximo.","career":career}
	if int(career["supplies"]) < price:
		return {"ok":false,"message":"Suprimentos insuficientes.","career":career}
	career["supplies"] -= price
	career[field] += 1
	if _save(career,path) != OK:
		return {"ok":false,"message":"Não foi possível salvar.","career":read(path)}
	return {"ok":true,"message":"Melhoria adquirida.","career":career}

static func stage_profile(stage: int) -> Dictionary:
	return Campaign.difficulty(stage)

static func reward(won: bool, kills: int, plates: int, seconds: float) -> int:
	return (50 if won else 0)+maxi(0,kills)*2+maxi(0,plates)*3+floori(maxf(seconds,0)/5)

static func record(won: bool, kills: int, plates: int, seconds: float, path: String = FILE, stage: int = 1, cash: int = 0, bag: Dictionary = {}, mastery_xp: Dictionary = {}) -> Dictionary:
	var career: Dictionary = read(path)
	var earned: int = reward(won,kills,plates,seconds)
	career["runs"] += 1
	career["wins"] += 1 if won else 0
	career["kills"] += maxi(0,kills)
	career["plates"] += maxi(0,plates)
	career["supplies"] += earned
	career["cash"] += maxi(0,cash)
	var retained: Dictionary = Loot.retained(bag,won)
	var project_bonus := false
	if won and stage <= int(career["unlocked_stage"]) and Campaign.boss_stage(stage):
		career["colossus_extractions"] += 1
		if int(career["colossus_extractions"])%PROJECT_MILESTONE == 0:
			retained["blueprint"] += 1
			project_bonus = true
	for key in Loot.ITEMS:
		career["loot_"+key] += int(retained[key])
	career["best_seconds"] = maxi(int(career["best_seconds"]),floori(maxf(seconds,0)))
	var region_completed: bool = won and Campaign.region_end(stage) and stage <= int(career["unlocked_stage"]) and int(career["completed_stage"]) < stage
	if won and stage >= 1 and stage <= int(career["unlocked_stage"]):
		career["completed_stage"] = maxi(int(career["completed_stage"]),stage)
	var unlocked: bool = won and stage == int(career["unlocked_stage"]) and stage < MAX_STAGE
	if unlocked:
		career["unlocked_stage"] = stage+1
	var gained: Dictionary = {}
	var level_ups: Dictionary = {}
	for kind in Arsenal.RECIPES:
		if not Arsenal.owned(career,kind):
			continue
		var field: String = Mastery.key(kind)
		var before: int = int(career[field])
		var after: int = mini(Mastery.threshold(Mastery.MAX_LEVEL),before+clampi(int(mastery_xp.get(kind,0)),0,Mastery.threshold(Mastery.MAX_LEVEL)))
		career[field] = after
		if after > before:
			gained[kind] = after-before
			if Mastery.level(after) > Mastery.level(before):
				level_ups[kind] = Mastery.level(after)
	var error := _save(career,path)
	return {"region_name":Campaign.map_spec(stage)["region"],"region_completed":region_completed and error == OK,"project_bonus":project_bonus and error == OK,"mastery_earned":gained if error == OK else {},"mastery_levels":level_ups if error == OK else {},"earned":earned,"cash_earned":maxi(0,cash),"loot_earned":retained,"career":career,"saved":error == OK,"unlocked":unlocked and error == OK}

static func craft_weapon(kind: String,path: String = FILE) -> Dictionary:
	var career := read(path)
	if not Arsenal.can_craft(career,kind):
		return {"ok":false,"message":"Arma indisponível, já fabricada ou recursos insuficientes.","career":career}
	var recipe: Dictionary = Arsenal.RECIPES[kind]
	career["cash"] -= int(recipe["cash"])
	for key in recipe["materials"]:
		career["loot_"+key] -= int(recipe["materials"][key])
	career[Arsenal.ownership_key(kind)] = true
	if _save(career,path) != OK:
		return {"ok":false,"message":"Não foi possível salvar.","career":read(path)}
	return {"ok":true,"message":"Arma fabricada permanentemente.","career":career}

static func equip_weapon(kind: String,path: String = FILE) -> Dictionary:
	var career := read(path)
	if not Arsenal.owned(career,kind):
		return {"ok":false,"message":"Fabrique a arma primeiro.","career":career}
	career["selected_weapon"] = kind
	if _save(career,path) != OK:
		return {"ok":false,"message":"Não foi possível salvar.","career":read(path)}
	return {"ok":true,"message":"Arma inicial selecionada.","career":career}

static func recycle(id: String,batches: int = 1,path: String = FILE) -> Dictionary:
	var career := read(path)
	if not Recycling.can_exchange(career,id,batches):
		return {"ok":false,"message":"Reciclagem indisponível ou materiais insuficientes.","career":career}
	var recipe: Dictionary = Recycling.RECIPES[id]
	for key in recipe["cost"]:
		career["loot_"+key] -= int(recipe["cost"][key])*batches
	career["loot_"+id] += int(recipe["output"])*batches
	if _save(career,path) != OK:
		return {"ok":false,"message":"Não foi possível salvar.","career":read(path)}
	return {"ok":true,"message":"Materiais reciclados.","career":career}
