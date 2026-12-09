extends CharacterBody2D
const Art = preload("res://systems/actor_art.gd")
const Weapons = preload("res://systems/weapons.gd")
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
const Items = preload("res://systems/items.gd")
const RunRules = preload("res://systems/run_rules.gd")
var weapon_items: Array[Dictionary] = []
var armor_items: Dictionary = {}
const ArmorModels = preload("res://systems/armor_models.gd")
const Masteries = preload("res://systems/masteries.gd")
var mastery_profile: Dictionary = {}
var mastery_usage: Dictionary = {}
var armor_calibrations: Dictionary = {}
var armor_resistance_cache: Dictionary = {}
var equipped_mobility := 0.0
var equipped_handling := 0.0
var art
var class_id := "assault"
var passive_rank := 0
var active_rank := 0
var mastery_rank := 0
var handling_rank := 0
var logistics_rank := 0
var resilience_rank := 0
var specialist_rank := 0
var ability_cooldown := 0.0
var ability_left := 0.0
const Abilities = preload("res://systems/class_abilities.gd")
var ability_energy := Abilities.MAX_ENERGY
var energy_regen_delay := 0.0
var secondary_ranks := {"tactical":0,"support":0}
var secondary_cooldowns := {"tactical":0.0,"support":0.0}
var secondary_left := {"tactical":0.0,"support":0.0}
var cached_focus_rank := 0
var health := 100.0
signal damaged(amount: float)
const BASE_MOVE_SPEED := 200.0
var speed := BASE_MOVE_SPEED
var weapon := 0
var weapon_tiers: Array[int] = []
var weapon_ranks: Array[int] = []
var magazines: Array[int] = []
var reserves: Array[int] = []
var available_weapons: Array[bool] = []
var cached_specs: Array[Dictionary] = []
var cached_rapid_fire := false
var weapon_mods: Array[String] = []
var weapon_mod_ranks: Array[int] = []
var weapon_loadouts: Array[Dictionary] = []
var armor_tiers: Dictionary = {}
var cooldown := 0.0
var reload_left := 0.0
var reload_duration := 0.0
var hit_guard := 0.0
var kick := Vector2.ZERO
var facing := Vector2.RIGHT
var step_timer := 0.0
var grenades := 3
var equipment: Dictionary = {"helmet":false,"vest":false,"boots":false}
var armor_ranks: Dictionary = {"helmet":0,"vest":0,"boots":0}

func configure_armor(data: Dictionary) -> void:
	for track in Masteries.TRACKS:
		mastery_profile["mastery_"+str(track)] = Masteries.points(data,track)
	for slot in Profile.SLOTS:
		armor_ranks[slot] = clampi(int(data.get("armor_rank_"+slot,0)),0,Profile.ARMOR_MAX_RANK)
		armor_tiers[slot] = Items.armor_tier(data,slot)
		armor_items[slot] = Items.selected(data,"armor_"+slot).duplicate()
		for kind in ArmorModels.SPECIALIZATIONS:
			var key: String = ArmorModels.calibration_key(slot,kind)
			armor_calibrations[key] = clampi(int(data.get(key,0)),0,ArmorModels.MAX_CALIBRATION)
	_refresh_armor_traits()
	if is_instance_valid(art):
		art.configure_identity(class_id,armor_ranks)
func configure_class(data: Dictionary) -> void:
	class_id = Classes.valid(str(data.get("class_id","assault")))
	passive_rank = Classes.rank(data,class_id,"passive")
	active_rank = Classes.rank(data,class_id,"active")
	mastery_rank = Classes.rank(data,class_id,"mastery")
	handling_rank = Classes.rank(data,class_id,"handling")
	logistics_rank = Classes.rank(data,class_id,"logistics")
	resilience_rank = Classes.rank(data,class_id,"resilience")
	specialist_rank = Classes.rank(data,class_id,"specialist")
	grenades = grenade_capacity()
	if is_instance_valid(art):
		art.configure_identity(class_id,armor_ranks)
	ability_left = 0.0
	ability_cooldown = 0.0
	ability_energy = Abilities.MAX_ENERGY
	energy_regen_delay = 0.0
	for slot in Abilities.SLOTS:
		secondary_ranks[slot] = Classes.rank(data,class_id,slot)
		secondary_cooldowns[slot] = 0.0
		secondary_left[slot] = 0.0
	cached_specs.clear()

func can_activate_ability() -> bool:
	return health>0.0 and ability_energy>=Abilities.PRIMARY_COST and ability_cooldown<=0.0 and ability_left<=0.0 and (class_id!="medic" or health<100.0)

func _spend_energy(cost: float) -> void:
	ability_energy = maxf(0.0,ability_energy-cost)
	energy_regen_delay = Abilities.REGEN_DELAY

func activate_ability() -> bool:
	if not can_activate_ability():
		return false
	match class_id:
		"medic":
			if health>=100.0:
				return false
			health = minf(100.0,health+30.0+active_rank*5.0)
		"heavy":
			ability_left = 7.0+active_rank*0.8
		_:
			ability_left = 6.0+active_rank*0.8
	ability_cooldown = float(Classes.DATA[class_id]["cooldown"])*(1.0-0.05*mastery_rank if class_id=="medic" else 1.0)
	if class_id in ["assault","medic"]:
		ability_cooldown *= 1.0-0.03*specialist_rank
	_spend_energy(Abilities.PRIMARY_COST)
	art.ability_glow = 0.9
	art.queue_redraw()
	return true

func can_activate_secondary(slot: String) -> bool:
	if slot not in Abilities.SLOTS or health<=0.0 or int(secondary_ranks[slot])<=0:
		return false
	var spec: Dictionary = Abilities.spec(class_id,slot)
	return ability_energy>=float(spec["cost"]) and float(secondary_cooldowns[slot])<=0.0 and float(secondary_left[slot])<=0.0 and (spec["effect"]!="regen" or health<100.0)

func activate_secondary(slot: String,area_validated: bool=false) -> bool:
	if not can_activate_secondary(slot):
		return false
	var spec: Dictionary = Abilities.spec(class_id,slot)
	if spec["effect"] in ["slow","shock"] and not area_validated:
		return false
	_spend_energy(float(spec["cost"]))
	secondary_cooldowns[slot] = float(spec["cooldown"])
	secondary_left[slot] = Abilities.duration(class_id,slot,int(secondary_ranks[slot]))
	art.ability_glow = 0.9
	art.queue_redraw()
	return true

func active_secondary_rank(slot: String) -> int:
	return int(secondary_ranks.get(slot,0)) if float(secondary_left.get(slot,0.0))>0.0 else 0

func advance_abilities(delta: float) -> void:
	var step := maxf(0.0,delta)
	var regen_time := maxf(0.0,step-energy_regen_delay)
	energy_regen_delay = maxf(0.0,energy_regen_delay-step)
	ability_energy = minf(Abilities.MAX_ENERGY,ability_energy+regen_time*Abilities.REGEN)
	ability_cooldown = maxf(0.0,ability_cooldown-step)
	ability_left = maxf(0.0,ability_left-step)
	if class_id=="medic" and active_secondary_rank("tactical")>0 and health>0.0:
		var healing_time := minf(step,float(secondary_left["tactical"]))
		health = minf(100.0,health+healing_time*Abilities.heal_rate(int(secondary_ranks["tactical"])))
	for slot in Abilities.SLOTS:
		secondary_cooldowns[slot] = maxf(0.0,float(secondary_cooldowns[slot])-step)
		secondary_left[slot] = maxf(0.0,float(secondary_left[slot])-step)

func movement_ability_factor() -> float:
	if class_id=="assault" and active_secondary_rank("tactical")>0:
		return 1.20+0.03*active_secondary_rank("tactical")
	if class_id=="heavy" and active_secondary_rank("support")>0:
		return 0.82
	return 1.0

func slot_protection(slot: String,kind: String="physical") -> float:
	if not equipment.get(slot,false):
		return 0.0
	var item: Dictionary = armor_items.get(slot,{})
	var calibration: int = int(armor_calibrations.get(ArmorModels.calibration_key(slot,kind),0))
	return Profile.armor_slot_resistance(slot,int(armor_ranks.get(slot,0)),int(armor_tiers.get(slot,0)),item,kind,calibration)*Masteries.armor_factor(mastery_profile)

func damage_reduction(kind: String="physical",include_equipment: bool=true) -> float:
	# Cache only equipment contributions; class buffs still evaluated live.
	var key := kind if kind in ArmorModels.DAMAGE_TYPES else "physical"
	var armor: float = float(armor_resistance_cache.get(key,0.0)) if include_equipment else 0.0
	armor += 0.01*resilience_rank
	if class_id=="heavy":
		armor += 0.03*passive_rank+0.02*mastery_rank
		if ability_left>0.0:
			armor = 1.0-(1.0-armor)*(0.55-0.02*specialist_rank)
	if class_id=="heavy" and key in ["physical","blast"] and active_secondary_rank("support")>0:
		armor = 1.0-(1.0-armor)*(0.80-0.025*active_secondary_rank("support"))
	return clampf(armor,0.0,0.85)

func configure_weaponry(data: Dictionary) -> void:
	for track in Masteries.TRACKS:
		mastery_profile["mastery_"+str(track)] = Masteries.points(data,track)
	_refresh_armor_traits()
	reload_left = 0.0
	reload_duration = 0.0
	art.clear_weapon_animation()
	weapon_tiers.clear()
	weapon_ranks.clear()
	magazines.clear()
	reserves.clear()
	available_weapons.clear()
	weapon_mods.clear()
	weapon_mod_ranks.clear()
	weapon_loadouts.clear()
	weapon_items.clear()
	for i in range(Weapons.DATA.size()):
		weapon_items.append(Items.selected(data,"weapon_"+str(i)).duplicate())
		var loadout := {}
		for installed in Weapons.mod_selection(data,i):
			loadout[installed] = Weapons.mod_rank(data,i,installed)
		weapon_loadouts.append(loadout)
		var mod := Weapons.mod_choice(data,i)
		weapon_mods.append(mod)
		weapon_mod_ranks.append(Weapons.mod_rank(data,i,mod))
		weapon_tiers.append(clampi(Items.weapon_tier(data,i),0,4))
		weapon_ranks.append(clampi(int(data.get("weapon_rank_"+str(i),0)),0,Weapons.MAX_UPGRADE))
		var owned := Weapons.unlocked(i,data)
		available_weapons.append(owned)
		magazines.append(int(Weapons.DATA[i]["capacity"]) if owned else 0)
		reserves.append(int(Weapons.DATA[i]["reserve"]) if owned else 0)
	weapon = clampi(int(data.get("weapon_start",0)),0,Weapons.DATA.size()-1)
	if not available_weapons[weapon]:
		weapon = 0
	cached_specs.clear()
	art.weapon = weapon
	art.weapon_tier = weapon_tiers[weapon]

# Two deliberately equipped permanent guns may join the starter pistol.
# Other owned weapons stay in the collection, not in the temporary inventory.
func begin_campaign_run(data: Dictionary) -> void:
	reload_left = 0.0
	reload_duration = 0.0
	art.clear_weapon_animation()
	var chosen := clampi(int(data.get("weapon_start",0)),0,Weapons.DATA.size()-1)
	var permanent := chosen>0 and Items.weapon_tier(data,chosen)>0
	var second := clampi(int(data.get("weapon_secondary",0)),0,Weapons.DATA.size()-1)
	var second_permanent := second>0 and second!=chosen and Items.weapon_tier(data,second)>0
	for i in range(Weapons.DATA.size()):
		var allowed := i==0 or (permanent and i==chosen) or (second_permanent and i==second)
		available_weapons[i] = allowed
		magazines[i] = int(Weapons.DATA[i]["capacity"]) if allowed else 0
		reserves[i] = RunRules.PISTOL_RESERVE if i==0 else (int(Weapons.DATA[i]["capacity"])*2 if allowed else 0)
		if not allowed:
			weapon_tiers[i] = 0
			weapon_ranks[i] = 0
			weapon_items[i] = {}
			weapon_loadouts[i] = {}
			weapon_mods[i] = ""
			weapon_mod_ranks[i] = 0
	weapon = 0
	grenades = 0
	cached_specs.clear()
	art.weapon = weapon
	art.weapon_tier = weapon_tiers[weapon]

func grant_run_weapon(index: int,tier: int) -> void:
	if index<0 or index>=Weapons.DATA.size():
		return
	var capacity := int(Weapons.DATA[index]["capacity"])
	if not available_weapons[index]:
		available_weapons[index] = true
		magazines[index] = capacity
		reserves[index] = capacity*2
	else:
		reserves[index] = mini(int(Weapons.DATA[index]["reserve"])*2,reserves[index]+capacity*2)
	if tier>weapon_tiers[index]:
		weapon_items[index] = {}
	weapon_tiers[index] = maxi(weapon_tiers[index],clampi(tier,0,4))
	cached_specs.clear()
	if index==weapon:
		art.weapon_tier = weapon_tiers[index]

func grenade_capacity() -> int:
	return 3+floori(float(logistics_rank)/2.0) if class_id=="heavy" else 3

func checkpoint_heal(amount: float) -> void:
	if health>0.0:
		health = minf(100.0,health+amount+(2.0*logistics_rank if class_id=="medic" else 0.0))

func resupply(multiplier: int) -> void:
	for i in range(Weapons.DATA.size()):
		if available_weapons[i]:
			var amount := int(Weapons.DATA[i]["capacity"])*multiplier
			if class_id=="assault":
				amount = roundi(float(amount)*(1.0+0.08*logistics_rank))
			reserves[i] = mini(int(Weapons.DATA[i]["reserve"])*2,reserves[i]+amount)
func weapon_spec(index: int=-1) -> Dictionary:
	var i := weapon if index<0 else clampi(index,0,Weapons.DATA.size()-1)
	var rapid := class_id=="assault" and ability_left>0.0
	var focus_rank := active_secondary_rank("support") if class_id=="assault" else 0
	if cached_specs.size()!=Weapons.DATA.size() or cached_rapid_fire!=rapid or cached_focus_rank!=focus_rank:
		cached_rapid_fire = rapid
		cached_focus_rank = focus_rank
		cached_specs.clear()
		for j in range(Weapons.DATA.size()):
			var spec := Weapons.effective(j,weapon_tiers[j],weapon_ranks[j])
			for id in weapon_loadouts[j]:
				Weapons.apply_mod(spec,id,int(weapon_loadouts[j][id]))
			Items.apply_weapon(spec,weapon_items[j])
			Masteries.apply_weapon(spec,mastery_profile,j)
			spec["reload"] *= 1.0-equipped_handling
			if class_id=="assault":
				spec["damage"] *= 1.0+0.04*passive_rank
				spec["spread"] *= 1.0-0.04*handling_rank
				if rapid:
					spec["interval"] *= 0.70
				if focus_rank>0:
					spec["spread"] *= 0.80-0.03*focus_rank
					# Avoid multiplying both fire-rate boosts.
					if not rapid:
						spec["interval"] *= 0.95-0.01*focus_rank
			elif class_id=="medic":
				spec["reload"] *= (1.0-0.03*passive_rank)*(1.0-0.02*handling_rank)
			elif class_id=="heavy":
				spec["recoil"] *= 1.0-0.04*handling_rank
				spec["kick"] *= 1.0-0.04*handling_rank
			cached_specs.append(spec)
	return cached_specs[i]
func set_rarity(index: int,tier: int) -> void:
	if index<0 or index>=Weapons.DATA.size():
		return
	if tier>weapon_tiers[index]:
		weapon_items[index] = {}
	weapon_tiers[index] = maxi(weapon_tiers[index],clampi(tier,0,4))
	if weapon_tiers[index]>0 and not available_weapons[index]:
		available_weapons[index] = true
		magazines[index] = int(Weapons.DATA[index]["capacity"])
		reserves[index] = int(Weapons.DATA[index]["reserve"])
	cached_specs.clear()
	if index==weapon:
		art.weapon_tier = weapon_tiers[index]
func set_equipment(slot: String,enabled: bool) -> void:
	if slot not in Profile.SLOTS:
		return
	equipment[slot] = enabled
	_refresh_armor_traits()
	if is_instance_valid(art):
		art.equipment = equipment.duplicate()
		art.queue_redraw()
func _refresh_armor_traits() -> void:
	equipped_mobility = 0.0
	equipped_handling = 0.0
	for slot in Profile.SLOTS:
		if not equipment.get(slot,false):
			continue
		var item: Dictionary = armor_items.get(slot,{})
		var model_spec: Dictionary = ArmorModels.spec(item)
		equipped_mobility += float(model_spec["mobility"])
		equipped_handling += float(model_spec["handling"])
		if item.get("trait","")=="mobility":
			equipped_mobility += Items.bonus(item)
		elif item.get("trait","")=="handling":
			equipped_handling += Items.bonus(item)
	equipped_mobility = clampf(equipped_mobility,-0.16,0.10)
	equipped_handling = clampf(equipped_handling,-0.10,0.10)
	armor_resistance_cache.clear()
	for kind in ArmorModels.DAMAGE_TYPES:
		var total := 0.0
		for slot in Profile.SLOTS:
			total += slot_protection(slot,kind)
		armor_resistance_cache[kind] = total
	cached_specs.clear()

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1|4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 17.0
	shape.shape = circle
	add_child(shape)
	art = Art.new()
	art.operator_enabled = true
	add_child(art)
	art.equipment = equipment.duplicate()
	configure_weaponry({})
func take_damage(amount: float) -> void:
	take_typed_damage(amount,"physical")

func take_typed_damage(amount: float,kind: String) -> void:
	if hit_guard<=0.0 and amount>0.0 and health>0.0:
		var before := health
		var unarmored_loss := minf(before,amount*(1.0-damage_reduction(kind,false)))
		health = maxf(0.0,health-maxf(0.0,amount)*(1.0-damage_reduction(kind)))
		Masteries.credit(mastery_usage,"armor",maxf(0.0,unarmored_loss-(before-health)))
		hit_guard = 0.16
		art.hurt = 0.16
		art.react_to_hit(-facing*75.0)
		if health<=0.0:
			mark_downed()
		damaged.emit(before-health)
func mark_downed() -> void:
	if health>0.0:
		return
	velocity = Vector2.ZERO
	kick = Vector2.ZERO
	reload_left = 0.0
	reload_duration = 0.0
	art.clear_weapon_animation()
	art.begin_operator_knockdown()

func restore_after_revive() -> void:
	velocity = Vector2.ZERO
	kick = Vector2.ZERO
	reload_left = 0.0
	reload_duration = 0.0
	art.reset_operator_knockdown()

func _process(delta: float) -> void:
	# Mission physics stops when the revival/result overlay opens. Finish
	# the visual fall independently without advancing gameplay or timers.
	if health<=0.0 and is_instance_valid(art) and art.dead and art.fall<1.0:
		art.update_art(delta,Vector2.ZERO,Vector2.ZERO)

func reload() -> bool:
	if health<=0.0:
		return false
	var spec := weapon_spec()
	if reload_left>0.0 or magazines[weapon]>=int(spec["capacity"]) or reserves[weapon]<=0:
		return false
	reload_duration = float(spec["reload"])
	reload_left = reload_duration
	art.begin_reload()
	return true
func select_weapon(index: int) -> bool:
	if health<=0.0 or index<0 or index>=available_weapons.size() or not available_weapons[index]:
		return false
	weapon = index
	reload_left = 0.0
	reload_duration = 0.0
	art.clear_weapon_animation()
	cooldown = maxf(cooldown,0.15)
	art.weapon = weapon
	art.weapon_tier = weapon_tiers[weapon]
	return true

func switch_weapon(direction: int=1) -> void:
	var step_sign := -1 if direction<0 else 1
	for step in range(1,Weapons.DATA.size()+1):
		var candidate := posmod(weapon+step*step_sign,Weapons.DATA.size())
		if select_weapon(candidate):
			return
func advance(delta: float,movement: Vector2,aim: Vector2) -> void:
	if health<=0.0:
		mark_downed()
		return
	advance_abilities(delta)
	hit_guard = maxf(0.0,hit_guard-delta)
	cooldown = maxf(0.0,cooldown-delta)
	velocity = movement.limit_length()*speed*(1.06 if equipment["boots"] else 1.0)*(1.0+equipped_mobility)*(1.0+0.03*mastery_rank if class_id=="assault" else 1.0)*movement_ability_factor()+kick
	kick = kick.move_toward(Vector2.ZERO,delta*520.0)
	move_and_slide()
	if aim.length_squared()>0.025:
		facing = aim.normalized()
	if reload_left>0.0:
		reload_left -= delta
		if reload_left<=0.0:
			var count: int = mini(int(weapon_spec()["capacity"])-magazines[weapon],reserves[weapon])
			magazines[weapon] += count
			reserves[weapon] -= count
			reload_left = 0.0
			reload_duration = 0.0
			art.end_reload()
	art.reload_pose = clampf(1.0-reload_left/maxf(0.01,reload_duration),0.0,1.0) if reload_left>0.0 else 0.0
	if ability_left>0.0 or active_secondary_rank("tactical")>0 or active_secondary_rank("support")>0:
		art.ability_glow = maxf(art.ability_glow,0.50)
	art.update_art(delta,get_real_velocity()/maxf(speed,1.0),facing)
func consume_shot() -> bool:
	if health<=0.0 or art.knife_pose_active() or not available_weapons[weapon] or cooldown>0.0 or reload_left>0.0 or magazines[weapon]<=0:
		return false
	magazines[weapon] -= 1
	cooldown = float(weapon_spec()["interval"])
	var spec := weapon_spec()
	art.recoil = float(spec["recoil"])
	art.flash = 0.06
	art.begin_shot(float(spec["interval"]))
	kick = -facing*float(spec["kick"])
	return true
