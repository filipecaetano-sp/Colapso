extends RefCounted
const LIMIT := 192
const ArmorModels = preload("res://systems/armor_models.gd")
const WEAPON_TRAITS := ["damage","reload","accuracy"]
const ARMOR_TRAITS := ["protection","mobility","handling","blast_resist","chemical_resist","thermal_resist"]
const TRAIT_LABELS := {"damage":"Impacto","reload":"Recarga","accuracy":"Precisão","protection":"Blindagem","mobility":"Mobilidade","handling":"Manuseio","blast_resist":"Resistência explosiva","chemical_resist":"Resistência química","thermal_resist":"Resistência térmica"}
const SLOTS := ["helmet","vest","boots","gloves","pants"]

static func category(item: Dictionary) -> String:
	if item.get("type","")=="weapon":
		return "weapon_"+str(item.get("index",-1))
	return "armor_"+str(item.get("slot",""))

static func normalize(raw: Variant,weapon_count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen := {}
	if not raw is Array:
		return result
	for entry in raw:
		if not entry is Dictionary or result.size()>=LIMIT:
			continue
		var id := int(entry.get("id",0))
		var kind := str(entry.get("type",""))
		var trait_id: String = str(entry.get("trait",""))
		if id<=0 or seen.has(id) or kind not in ["weapon","armor"]:
			continue
		var index := int(entry.get("index",-1))
		var slot := str(entry.get("slot",""))
		if kind=="weapon" and (index<0 or index>=weapon_count or trait_id not in WEAPON_TRAITS):
			continue
		if kind=="armor" and (slot not in SLOTS or trait_id not in ARMOR_TRAITS):
			continue
		seen[id] = true
		var normalized := {"id":id,"type":kind,"index":index,"slot":slot,"tier":clampi(int(entry.get("tier",1)),1,4),"grade":clampi(int(entry.get("grade",1)),1,10),"trait":trait_id}
		normalized["favorite"] = bool(entry.get("favorite",false))
		var origin := str(entry.get("origin","standard"))
		normalized["origin"] = origin if origin in ["standard","arsenal","armor","elite"] else "standard"
		if kind=="armor":
			normalized["model"] = ArmorModels.normalized_model(entry.get("model","standard"))
		result.append(normalized)
	return result

static func make(reward: Dictionary,id: int,box_grade: int,rng: RandomNumberGenerator) -> Dictionary:
	var kind := str(reward["type"])
	var trait_ids: Array = WEAPON_TRAITS if kind=="weapon" else ARMOR_TRAITS
	var grade := clampi(box_grade+1+rng.randi_range(0,3),1,10)
	var item := {"id":id,"type":kind,"index":int(reward.get("index",-1)),"slot":str(reward.get("slot","")),"tier":int(reward["tier"]),"grade":grade,"trait":trait_ids[rng.randi_range(0,trait_ids.size()-1)]}
	item["favorite"] = false
	item["origin"] = "standard"
	if kind=="armor":
		item["model"] = ArmorModels.choose_model(id,box_grade)
	return item

static func selected(data: Dictionary,key: String) -> Dictionary:
	var choices = data.get("item_selected",{})
	if not choices is Dictionary:
		return {}
	var id := int(choices.get(key,0))
	if id<=0:
		return {}
	for item in data.get("item_inventory",[]):
		if int(item["id"])==id and category(item)==key:
			return item
	return {}

static func weapon_tier(data: Dictionary,index: int) -> int:
	var item := selected(data,"weapon_"+str(index))
	return int(item["tier"]) if not item.is_empty() else int(data.get("weapon_tier_"+str(index),0))

static func armor_tier(data: Dictionary,slot: String) -> int:
	var item := selected(data,"armor_"+slot)
	return int(item["tier"]) if not item.is_empty() else int(data.get("armor_tier_"+slot,0))

static func bonus(item: Dictionary) -> float:
	if item.is_empty():
		return 0.0
	var grade := clampi(int(item.get("grade",1)),1,10)
	match str(item.get("trait","")):
		"mobility","handling":
			return 0.002*grade
		_:
			return 0.01*grade

static func description(item: Dictionary) -> String:
	if item.is_empty():
		return "Configuração padrão"
	var sign_text := "−" if item["trait"] in ["reload","accuracy","handling"] else "+"
	var multiplier := 2.0 if item.get("trait","") in ["blast_resist","chemical_resist","thermal_resist"] else 1.0
	return "G%d/10 · %s %s%.1f%%" % [item["grade"],TRAIT_LABELS.get(item["trait"],""),sign_text,bonus(item)*100.0*multiplier]

static func apply_weapon(spec: Dictionary,item: Dictionary) -> void:
	var value := bonus(item)
	match str(item.get("trait","")):
		"damage": spec["damage"] *= 1.0+value
		"reload": spec["reload"] *= 1.0-value
		"accuracy": spec["spread"] *= 1.0-value

static func salvage_value(item: Dictionary) -> int:
	return 1+int(item["tier"])+floori(float(item["grade"])/3.0)

static func protected_item(data: Dictionary,item: Dictionary) -> bool:
	return bool(item.get("favorite",false)) or int(data.get("item_selected",{}).get(category(item),0))==int(item.get("id",0))
