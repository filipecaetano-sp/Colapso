extends RefCounted
const Weapons = preload("res://systems/weapons.gd")
const Classes = preload("res://systems/classes.gd")
const Campaign = preload("res://systems/campaign.gd")
const Balance = preload("res://systems/balance.gd")
const Loot = preload("res://systems/loot.gd")
const Items = preload("res://systems/items.gd")
const ArmorModels = preload("res://systems/armor_models.gd")
const Masteries = preload("res://systems/masteries.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Challenges = preload("res://systems/challenges.gd")
const Daily = preload("res://systems/daily_challenge.gd")
const Events = preload("res://systems/events.gd")
const PATH := "user://colapso_2d.cfg"
const SLOTS := ["helmet","vest","boots","gloves","pants"]
const LABELS := {"helmet":"Capacete tático","vest":"Colete reforçado","boots":"Botas de combate","gloves":"Luvas blindadas","pants":"Calça tática"}
const PROTECTION := {"helmet":0.06,"vest":0.16,"boots":0.04,"gloves":0.02,"pants":0.04}
const ARMOR_MAX_RANK := 5
const ARMOR_STEP := {"helmet":0.01,"vest":0.02,"boots":0.01,"gloves":0.004,"pants":0.006}
static func read(path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var data := {}
	for key in ["runs","wins","kills","cash","xp","parts","tokens","best_wave","boss_kills","survival_bosses"]:
		data[key] = maxi(0,int(cfg.get_value("career",key,0)))
	data["difficulty_id"] = Difficulty.valid(cfg.get_value("career","difficulty_id","normal"))
	for id in Difficulty.IDS:
		var record_key := "best_wave_"+str(id)
		data[record_key] = maxi(0,int(cfg.get_value("career",record_key,data["best_wave"] if id=="normal" else 0)))
	data["challenge_daily_claimed_day"] = maxi(-1,int(cfg.get_value("challenges","challenge_daily_claimed_day",-1)))
	data["challenge_daily_days"] = maxi(0,int(cfg.get_value("challenges","challenge_daily_days",0)))
	for id in Difficulty.IDS:
		var daily_key := "challenge_daily_time_"+str(id)
		var stored_time := float(cfg.get_value("challenges",daily_key,0.0))
		data[daily_key] = maxf(0.0,stored_time) if is_finite(stored_time) else 0.0
	data["event_week"] = maxi(-1,int(cfg.get_value("events","event_week",-1)))
	data["event_weeks_completed"] = maxi(0,int(cfg.get_value("events","event_weeks_completed",0)))
	for event_id in Events.TASKS:
		var progress_key := Events.progress_key(event_id)
		var claim_key := Events.claim_key(event_id)
		data[progress_key] = clampi(int(cfg.get_value("events",progress_key,0)),0,int(Events.TASKS[event_id]["goal"]))
		data[claim_key] = bool(cfg.get_value("events",claim_key,false))
	for event_id in Events.MILESTONES:
		var milestone_key := Events.milestone_key(event_id)
		data[milestone_key] = bool(cfg.get_value("events",milestone_key,false))
	for challenge in Challenges.all_ids():
		for id in Difficulty.IDS:
			for field in ["waves","wins","time"]:
				var key := Challenges.record_key(challenge,id,field)
				var stored := float(cfg.get_value("challenges",key,0.0))
				data[key] = maxf(0.0,stored) if is_finite(stored) else 0.0
	for track in Masteries.TRACKS:
		var key := "mastery_"+str(track)
		data[key] = Masteries.clean_points(cfg.get_value("masteries",key,0.0))
	for slot in SLOTS:
		data["owned_"+slot] = bool(cfg.get_value("equipment","owned_"+slot,false))
		data["equip_"+slot] = data["owned_"+slot] and bool(cfg.get_value("equipment","equip_"+slot,true))
		data["armor_rank_"+slot] = clampi(int(cfg.get_value("equipment","armor_rank_"+slot,0)),0,ARMOR_MAX_RANK) if data["owned_"+slot] else 0
		data["armor_tier_"+slot] = clampi(int(cfg.get_value("equipment","armor_tier_"+slot,0)),0,4) if data["owned_"+slot] else 0
		for kind in ArmorModels.SPECIALIZATIONS:
			var calibration_key: String = ArmorModels.calibration_key(slot,kind)
			data[calibration_key] = clampi(int(cfg.get_value("equipment",calibration_key,0)),0,ArmorModels.MAX_CALIBRATION) if data["owned_"+slot] else 0
	data["box_nonce"] = maxi(0,int(cfg.get_value("loot","box_nonce",0)))
	data["box_keys"] = clampi(int(cfg.get_value("loot","box_keys",0)),0,Loot.KEY_CAP)
	for i in range(Loot.GRADES.size()):
		var key := "box_grade_"+str(i)
		data[key] = clampi(int(cfg.get_value("loot",key,0)),0,Loot.MAX_BANK)
	data["weapon_start"] = clampi(int(cfg.get_value("weapons","weapon_start",0)),0,Weapons.DATA.size()-1)
	data["weapon_secondary"] = clampi(int(cfg.get_value("weapons","weapon_secondary",0)),0,Weapons.DATA.size()-1)
	for i in range(Weapons.DATA.size()):
		data["weapon_tier_"+str(i)] = clampi(int(cfg.get_value("weapons","weapon_tier_"+str(i),0)),0,4)
		data["weapon_rank_"+str(i)] = clampi(int(cfg.get_value("weapons","weapon_rank_"+str(i),0)),0,Weapons.MAX_UPGRADE)
		for id in Weapons.MOD_IDS:
			var mod_key: String = "weapon_mod_"+str(i)+"_"+id
			data[mod_key] = clampi(int(cfg.get_value("weapons",mod_key,0)),0,Weapons.MOD_MAX)
		var selected_key := "weapon_mod_selected_"+str(i)
		data[selected_key] = str(cfg.get_value("weapons",selected_key,""))
		var slots_key := "weapon_mod_slots_"+str(i)
		data[slots_key] = cfg.get_value("weapons",slots_key,[data[selected_key]])
		data[slots_key] = Weapons.mod_selection(data,i)
		data[selected_key] = Weapons.mod_choice(data,i)
	if not Weapons.unlocked(int(data["weapon_start"]),data):
		data["weapon_start"] = 0
	data["class_id"] = Classes.valid(str(cfg.get_value("training","class_id","assault")))
	for id in Classes.IDS:
		for skill in Classes.SKILLS:
			var key: String = "skill_"+id+"_"+skill
			data[key] = clampi(int(cfg.get_value("training",key,0)),0,Classes.MAX_RANK)
	for i in range(Campaign.STAGES.size()):
		var stars_key := "campaign_stars_"+str(i)
		var time_key := "campaign_time_"+str(i)
		data[stars_key] = clampi(int(cfg.get_value("campaign",stars_key,0)),0,3)
		data[time_key] = maxf(0.0,float(cfg.get_value("campaign",time_key,0.0)))
		for id in Difficulty.IDS:
			var difficulty_key := "campaign_"+str(id)+"_stars_"+str(i)
			data[difficulty_key] = clampi(int(cfg.get_value("campaign",difficulty_key,data[stars_key] if id=="normal" else 0)),0,3)
	data["item_inventory"] = Items.normalize(cfg.get_value("items","item_inventory",[]),Weapons.DATA.size())
	data["item_selected"] = {}
	var choices = cfg.get_value("items","item_selected",{})
	if choices is Dictionary:
		data["item_selected"] = choices.duplicate()
		for category in data["item_selected"].keys():
			if Items.selected(data,str(category)).is_empty():
				data["item_selected"].erase(category)
	for item in data["item_inventory"]:
		data["box_nonce"] = maxi(int(data["box_nonce"]),int(item["id"]))
	var secondary: int = data["weapon_secondary"]
	if secondary==data["weapon_start"] or (secondary>0 and Items.weapon_tier(data,secondary)<=0):
		data["weapon_secondary"] = 0
	return data
static func select_class(id: String,path: String=PATH) -> Error:
	if id not in Classes.IDS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	data["class_id"] = id
	return _save(data,path)
static func train(id: String,skill: String,path: String=PATH) -> Error:
	if id not in Classes.IDS or skill not in Classes.SKILLS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	var key := "skill_"+id+"_"+skill
	if not Classes.can_train(data,id,skill):
		return ERR_UNAVAILABLE
	data[key] += 1
	return _save(data,path)
static func reset_training(id: String,path: String=PATH) -> Error:
	if id not in Classes.IDS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	for skill in Classes.SKILLS:
		data["skill_"+id+"_"+skill] = 0
	return _save(data,path)

static func record(won: bool,kills: int,cash: int,path: String = PATH,loot: Array = [],weapon_loot: Array = [],tokens: int=0,completed_waves: int=0,bosses: int=0,survival_elites: int=0,campaign_stage: int=-1,mission_seconds: float=0.0,remaining_health: float=0.0,boxes: Array=[],mastery_usage: Dictionary={},difficulty_id: String="normal",field_contract_count: int=0) -> Error:
	var data := read(path)
	var run_difficulty := Difficulty.valid(difficulty_id)
	data["runs"] += 1
	data["wins"] += int(won)
	data["kills"] += maxi(0,kills)
	data["cash"] += maxi(0,cash)
	var base_xp := maxi(0,kills)*5+(100 if won else 0)
	data["xp"] += base_xp
	var bonus_eligible := won or completed_waves>0
	data["cash"] += Difficulty.bonus(run_difficulty,cash,bonus_eligible)
	data["xp"] += Difficulty.bonus(run_difficulty,base_xp,bonus_eligible)
	# Bank usage and milestone rewards in the same save as the run.
	data["parts"] += Masteries.bank(data,mastery_usage)
	var first_clear := false
	if won and Campaign.unlocked(data,campaign_stage):
		var stars_key := "campaign_stars_"+str(campaign_stage)
		var time_key := "campaign_time_"+str(campaign_stage)
		var spec: Dictionary = Campaign.STAGES[campaign_stage]
		if int(data[stars_key])==0:
			first_clear = true
			data["cash"] += int(spec["cash"])
			data["xp"] += int(spec["xp"])
			data["parts"] += int(spec["parts"])
		data[stars_key] = maxi(int(data[stars_key]),Campaign.stars(campaign_stage,mission_seconds,remaining_health))
		var difficulty_key := "campaign_"+run_difficulty+"_stars_"+str(campaign_stage)
		data[difficulty_key] = maxi(int(data[difficulty_key]),Campaign.stars(campaign_stage,mission_seconds,remaining_health))
		if mission_seconds>0.0 and (float(data[time_key])<=0.0 or mission_seconds<float(data[time_key])):
			data[time_key] = mission_seconds
	if won and bosses>0:
		# One authored boss per successful operation.
		data["boss_kills"] += 1
		data["cash"] += 150
		data["xp"] += 150
		data["parts"] += 5
	var banked_elites := clampi(survival_elites,0,maxi(0,floori(float(completed_waves)/5.0)))
	data["survival_bosses"] += banked_elites
	data["box_keys"] = mini(Loot.KEY_CAP,Loot.keys(data)+Loot.earned_keys(first_clear,won,bosses,banked_elites))
	data["parts"] += 3*banked_elites+Balance.wave_parts(completed_waves)
	data["xp"] += 100*banked_elites
	data["tokens"] += clampi(tokens,0,maxi(0,floori(float(completed_waves)/3.0)))
	data["best_wave"] = maxi(int(data["best_wave"]),maxi(0,completed_waves))
	var record_key := "best_wave_"+run_difficulty
	data[record_key] = maxi(int(data[record_key]),maxi(0,completed_waves))
	if won:
		for grade in boxes.slice(0,Loot.MAX_SESSION):
			if grade is int and grade>=0 and grade<Loot.GRADES.size():
				var key := "box_grade_"+str(grade)
				data[key] = mini(Loot.MAX_BANK,int(data[key])+1)
		for slot in loot:
			if slot in SLOTS and not data["owned_"+slot]:
				data["owned_"+slot] = true
				data["equip_"+slot] = true
	if won:
		data["parts"] += maxi(0,floori(float(kills)/8.0))
		var valid: Array[Array] = []
		for i in range(Weapons.DATA.size()):
			valid.append([])
		for item in weapon_loot:
			if not item is Dictionary:
				continue
			var index := int(item.get("weapon",-1))
			var tier := int(item.get("tier",-1))
			if index<0 or index>=Weapons.DATA.size() or tier<1 or tier>4:
				continue
			valid[index].append(tier)
		for i in range(Weapons.DATA.size()):
			var found: Array = valid[i]
			found.sort()
			found.reverse()
			var key := "weapon_tier_"+str(i)
			for tier in found:
				if tier>int(data[key]):
					data[key] = tier
				else:
					data["parts"] += 1+int(tier)
	Events.advance(data,Events.week(Daily.today()),{"kills":maxi(0,kills),"extract":int(won),"waves":maxi(0,completed_waves),"contracts":clampi(field_contract_count,0,3) if won else 0,"bosses":int(won and bosses>0)+banked_elites,"hard_extract":int(won and run_difficulty!="normal")})
	return _save(data,path)
static func spend_revive(path: String=PATH) -> Error:
	var data := read(path)
	if data["tokens"]<1:
		return ERR_UNAVAILABLE
	data["tokens"] -= 1
	return _save(data,path)
static func set_start_weapon(index: int,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size():
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not Weapons.unlocked(index,data):
		return ERR_UNAVAILABLE
	data["weapon_start"] = index
	if data["weapon_secondary"]==index:
		data["weapon_secondary"] = 0
	return _save(data,path)

static func set_secondary_weapon(index: int,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size():
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if index>0 and (index==data["weapon_start"] or Items.weapon_tier(data,index)<=0):
		return ERR_UNAVAILABLE
	data["weapon_secondary"] = index
	return _save(data,path)

static func upgrade_weapon(index: int,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size():
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not Weapons.unlocked(index,data):
		return ERR_UNAVAILABLE
	var key := "weapon_rank_"+str(index)
	var rank: int = data[key]
	if rank>=Weapons.MAX_UPGRADE:
		return ERR_UNAVAILABLE
	var cost := Weapons.upgrade_cost(rank)
	if data["cash"]<cost["cash"] or data["parts"]<cost["parts"]:
		return ERR_UNAVAILABLE
	data["cash"] -= cost["cash"]
	data["parts"] -= cost["parts"]
	data[key] = rank+1
	return _save(data,path)
static func upgrade_mod(index: int,id: String,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size() or id not in Weapons.MOD_IDS or not Weapons.mod_compatible(index,id):
		return ERR_INVALID_PARAMETER
	var data := read(path)
	var rank := Weapons.mod_rank(data,index,id)
	if not Weapons.unlocked(index,data) or rank>=Weapons.MOD_MAX:
		return ERR_UNAVAILABLE
	var cost := Weapons.mod_cost(rank)
	if data["cash"]<cost["cash"] or data["parts"]<cost["parts"]:
		return ERR_UNAVAILABLE
	data["cash"] -= cost["cash"]
	data["parts"] -= cost["parts"]
	data["weapon_mod_"+str(index)+"_"+id] = rank+1
	return _save(data,path)
static func select_mod(index: int,id: String,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size() or (id!="" and (id not in Weapons.MOD_IDS or not Weapons.mod_compatible(index,id))):
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not Weapons.unlocked(index,data) or (id!="" and Weapons.mod_rank(data,index,id)<=0):
		return ERR_UNAVAILABLE
	data["weapon_mod_selected_"+str(index)] = id
	data["weapon_mod_slots_"+str(index)] = [] if id=="" else [id]
	return _save(data,path)

static func toggle_mod(index: int,id: String,path: String=PATH) -> Error:
	if index<0 or index>=Weapons.DATA.size() or id not in Weapons.MOD_IDS or not Weapons.mod_compatible(index,id):
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not Weapons.unlocked(index,data) or Weapons.mod_rank(data,index,id)<=0:
		return ERR_UNAVAILABLE
	var selected := Weapons.mod_selection(data,index)
	if id in selected:
		selected.erase(id)
	else:
		if selected.size()>=Weapons.slot_limit(int(data["weapon_tier_"+str(index)])):
			return ERR_UNAVAILABLE
		if id in ["fire","frost"] and ("fire" in selected or "frost" in selected):
			return ERR_UNAVAILABLE
		selected.append(id)
	data["weapon_mod_slots_"+str(index)] = selected
	data["weapon_mod_selected_"+str(index)] = selected[0] if not selected.is_empty() else ""
	return _save(data,path)

static func _grant_box(data: Dictionary,grade: int,origin: String="standard") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var salt := 0 if origin=="standard" else (Loot.SPECIAL_IDS.find(origin)+1)*9973
	# Preserve the original seed for ordinary boxes; special requests use a separate stream.
	rng.seed = int(data["box_nonce"])*7919+grade*1031+1723+salt
	var forced := "" if origin=="standard" else str(Loot.SPECIAL[origin]["type"])
	var reward := Loot.roll(grade,rng,forced)
	var tier := int(reward["tier"])
	if reward["type"]=="weapon":
		var index := int(reward["index"])
		var item_key := "weapon_tier_"+str(index)
		data[item_key] = maxi(int(data[item_key]),tier)
	else:
		var slot := str(reward["slot"])
		var item_key := "armor_tier_"+slot
		if not data["owned_"+slot]:
			data["owned_"+slot] = true
			data["equip_"+slot] = true
		data[item_key] = maxi(int(data[item_key]),tier)
		reward["name"] = LABELS[slot]
	var item := Items.make(reward,int(data["box_nonce"])+1,grade,rng)
	item["origin"] = origin
	data["item_inventory"].append(item)
	reward["item"] = item
	reward["parts"] = 0
	data["box_nonce"] += 1
	return reward

static func open_boxes(grade: int,requested: int,path: String=PATH) -> Array[Dictionary]:
	var rewards: Array[Dictionary] = []
	if grade<0 or grade>=Loot.GRADES.size() or requested<1 or requested>5:
		return rewards
	var data := read(path)
	var key := "box_grade_"+str(grade)
	var count := mini(requested,mini(int(data[key]),Items.LIMIT-data["item_inventory"].size()))
	if count<=0:
		return rewards
	for i in range(count):
		rewards.append(_grant_box(data,grade))
	data[key] -= count
	if _save(data,path)!=OK:
		rewards.clear()
	return rewards

static func open_box(grade: int,path: String=PATH) -> Dictionary:
	var rewards := open_boxes(grade,1,path)
	return rewards[0] if not rewards.is_empty() else {}

static func open_special(id: String,path: String=PATH) -> Dictionary:
	var data := read(path)
	if not Loot.can_open_special(data,id):
		return {}
	var spec: Dictionary = Loot.SPECIAL[id]
	var reward := _grant_box(data,int(spec["grade"]),id)
	data["box_keys"] -= int(spec["cost"])
	if _save(data,path)!=OK:
		return {}
	return reward

static func set_favorite(id: int,enabled: bool,path: String=PATH) -> Error:
	var data := read(path)
	for item in data["item_inventory"]:
		if int(item["id"])==id:
			item["favorite"] = enabled
			return _save(data,path)
	return ERR_INVALID_PARAMETER

static func select_item(id: int,path: String=PATH) -> Error:
	var data := read(path)
	for item in data["item_inventory"]:
		if int(item["id"])==id:
			var key := Items.category(item)
			if int(data["item_selected"].get(key,0))==id:
				data["item_selected"].erase(key)
			else:
				data["item_selected"][key] = id
			return _save(data,path)
	return ERR_INVALID_PARAMETER

static func salvage_items(ids: Array,path: String=PATH) -> Error:
	if ids.is_empty() or ids.size()>Items.LIMIT:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	var wanted := {}
	for id in ids:
		if not id is int or id<=0 or wanted.has(id):
			return ERR_INVALID_PARAMETER
		wanted[id] = true
	var parts := 0
	var remaining: Array[Dictionary] = []
	var found := 0
	for item in data["item_inventory"]:
		if wanted.has(int(item["id"])):
			if Items.protected_item(data,item):
				return ERR_UNAVAILABLE
			parts += Items.salvage_value(item)
			found += 1
		else:
			remaining.append(item)
	if found!=wanted.size():
		return ERR_INVALID_PARAMETER
	data["parts"] += parts
	data["item_inventory"] = remaining
	return _save(data,path)

static func salvage_item(id: int,path: String=PATH) -> Error:
	return salvage_items([id],path)

static func armor_protection(slot: String,rank: int=0,tier: int=0) -> float:
	if slot not in SLOTS:
		return 0.0
	return (float(PROTECTION[slot])+float(ARMOR_STEP[slot])*clampi(rank,0,ARMOR_MAX_RANK))*(1.0+0.08*clampi(tier,0,4))
static func armor_slot_resistance(slot: String,rank: int,tier: int,item: Dictionary,kind: String,calibration: int=0) -> float:
	return ArmorModels.resistance(armor_protection(slot,rank,tier),item,kind,Items.bonus(item),calibration)

static func calibrate_armor(slot: String,kind: String,path: String=PATH) -> Error:
	if slot not in SLOTS or kind not in ArmorModels.SPECIALIZATIONS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	var key: String = ArmorModels.calibration_key(slot,kind)
	var rank: int = data[key]
	if not data["owned_"+slot] or rank>=ArmorModels.MAX_CALIBRATION:
		return ERR_UNAVAILABLE
	var cost: Dictionary = ArmorModels.cost(rank)
	if data["cash"]<cost["cash"] or data["parts"]<cost["parts"]:
		return ERR_UNAVAILABLE
	data["cash"] -= cost["cash"]
	data["parts"] -= cost["parts"]
	data[key] = rank+1
	return _save(data,path)

static func armor_cost(rank: int) -> Dictionary:
	var next_rank := clampi(rank,0,ARMOR_MAX_RANK)+1
	return {"cash":80*next_rank,"parts":3*next_rank}
static func upgrade_armor(slot: String,path: String=PATH) -> Error:
	if slot not in SLOTS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	var key := "armor_rank_"+slot
	var rank: int = data[key]
	if not data["owned_"+slot] or rank>=ARMOR_MAX_RANK:
		return ERR_UNAVAILABLE
	var cost := armor_cost(rank)
	if data["cash"]<cost["cash"] or data["parts"]<cost["parts"]:
		return ERR_UNAVAILABLE
	data["cash"] -= cost["cash"]
	data["parts"] -= cost["parts"]
	data[key] = rank+1
	return _save(data,path)
static func set_equipped(slot: String,enabled: bool,path: String = PATH) -> Error:
	if slot not in SLOTS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	if not data["owned_"+slot]:
		return ERR_UNAVAILABLE
	data["equip_"+slot] = enabled
	return _save(data,path)
static func set_difficulty(id: String,path: String=PATH) -> Error:
	if id not in Difficulty.IDS:
		return ERR_INVALID_PARAMETER
	var data := read(path)
	data["difficulty_id"] = id
	return _save(data,path)

# Challenge records and first-clear awards are deliberately isolated from endless.
static func record_challenge(id: String,difficulty: String,waves: int,seconds: float,health: float,won: bool,path: String=PATH) -> Error:
	if Challenges.valid(id).is_empty() or difficulty not in Difficulty.IDS or not is_finite(seconds) or seconds<0.0 or not is_finite(health):
		return ERR_INVALID_PARAMETER
	var spec: Dictionary = Challenges.spec(id)
	var success := won and Challenges.cleared(id,waves,seconds,health)
	var data := read(path)
	var waves_key := Challenges.record_key(id,difficulty,"waves")
	var wins_key := Challenges.record_key(id,difficulty,"wins")
	var time_key := Challenges.record_key(id,difficulty,"time")
	data[waves_key] = maxi(int(data[waves_key]),clampi(waves,0,int(spec["waves"])))
	if success:
		if int(data[wins_key])==0:
			for currency in ["cash","xp","parts"]:
				var base := int(spec[currency])
				data[currency] += base+Difficulty.bonus(difficulty,base,true)
		data[wins_key] = int(data[wins_key])+1
		if float(data[time_key])<=0.0 or seconds<float(data[time_key]):
			data[time_key] = seconds
		Events.advance(data,Events.week(Daily.today()),{"challenges":1})
	return _save(data,path)
# One daily reward across all difficulties; never touches standard challenge records.
static func record_daily(day: int,difficulty: String,waves: int,seconds: float,health: float,won: bool,path: String=PATH) -> Error:
	if day<0 or difficulty not in Difficulty.IDS or not is_finite(seconds) or not is_finite(health) or seconds<0.0:
		return ERR_INVALID_PARAMETER
	if not won or not Challenges.cleared(Daily.contract(day),waves,seconds,health):
		return OK
	var data := read(path)
	var last := int(data["challenge_daily_claimed_day"])
	if day<last:
		return OK
	if Daily.claimable(day,last):
		data["challenge_daily_claimed_day"] = day
		data["challenge_daily_days"] += 1
		Events.advance(data,Events.week(day),{"daily":1})
		for id in Difficulty.IDS:
			data["challenge_daily_time_"+str(id)] = 0.0
		for currency in Daily.REWARD:
			var base := int(Daily.REWARD[currency])
			data[currency] += base+Difficulty.bonus(difficulty,base,true)
	var time_key := "challenge_daily_time_"+difficulty
	if float(data[time_key])<=0.0 or seconds<float(data[time_key]):
		data[time_key] = seconds
	return _save(data,path)
static func claim_event(id: String,path: String=PATH,day: int=-1) -> Error:
	var data := read(path)
	var week_id := Events.week(Daily.today() if day<0 else day)
	if not Events.claim(data,week_id,id):
		return ERR_UNAVAILABLE
	return _save(data,path)
static func claim_milestone(id: String,path: String=PATH) -> Error:
	var data := read(path)
	if not Events.claim_milestone(data,id):
		return ERR_UNAVAILABLE
	return _save(data,path)
static func _save(data: Dictionary,path: String) -> Error:
	var cfg := ConfigFile.new()
	for key in data:
		var section := "weapons" if key.begins_with("weapon_") else ("equipment" if key.begins_with("owned_") or key.begins_with("equip_") or key.begins_with("armor_rank_") or key.begins_with("armor_tier_") or key.begins_with("armor_calibration_") else "career")
		if key=="class_id" or key.begins_with("skill_"):
			section = "training"
		if key.begins_with("campaign_"):
			section = "campaign"
		if key.begins_with("box_"):
			section = "loot"
		if key.begins_with("item_"):
			section = "items"
		if key.begins_with("mastery_"):
			section = "masteries"
		if key.begins_with("challenge_"):
			section = "challenges"
		if key.begins_with("event_"):
			section = "events"
		cfg.set_value(section,key,data[key])
	return cfg.save(path)
static func protection(gear: Dictionary) -> float:
	var total := 0.0
	for slot in SLOTS:
		if gear.get(slot,false):
			total += float(PROTECTION[slot])
	return total

