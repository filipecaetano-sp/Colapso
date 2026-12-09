extends SceneTree
const Weapons = preload("res://systems/weapons.gd")
const Balance = preload("res://systems/balance.gd")
const Director = preload("res://systems/survival_director.gd")
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Challenges = preload("res://systems/challenges.gd")
const Daily = preload("res://systems/daily_challenge.gd")
const Events = preload("res://systems/events.gd")
func _initialize() -> void:
	call_deferred("_run")
func _fail(reason: String) -> void:
	push_error("BALANCE FAILED "+reason)
	quit(1)
func _run() -> void:
	var rows: Array = []
	var configs := 0
	for i in range(Weapons.DATA.size()):
		var base := Weapons.effective(i)
		var maxed := Weapons.effective(i,4,5)
		var base_dps := Weapons.sustained_dps(base)
		var top_dps := Weapons.sustained_dps(maxed)
		if base_dps<=0.0 or top_dps<=base_dps or top_dps/base_dps>2.5:
			_fail("base/max DPS bounds")
			return
		var distances := {}
		for distance in [80.0,250.0,500.0,750.0]:
			distances[str(int(distance))] = Weapons.sustained_dps(base,Weapons.centered_hit_fraction(base,distance))
		rows.append({"weapon":base["name"],"ideal_dps":base_dps,"maxed_ideal_dps":top_dps,"estimated_centered_dps":distances})
		for tier in range(5):
			for rank in range(6):
				for id in Weapons.MOD_IDS:
					for mod_rank in range(4):
						var spec := Weapons.effective(i,tier,rank)
						Weapons.apply_mod(spec,id,mod_rank)
						var dps := Weapons.sustained_dps(spec)
						if not is_finite(dps) or dps<=0.0 or dps/base_dps>2.8 or float(spec["reload"])<=0.0:
							_fail("weapon modifier bound")
							return
						configs += 1
	var expected_configs := Weapons.DATA.size()*5*6*Weapons.MOD_IDS.size()*4
	if configs!=expected_configs:
		_fail("weapon modifier matrix coverage: %d/%d" % [configs,expected_configs])
		return
	print("PASS dynamic weapon balance matrix: %d/%d" % [configs,expected_configs])
	var rng := RandomNumberGenerator.new()
	rng.seed = 250
	var waves: Array = []
	var prev_hp := 0.0
	var prev_damage := 0.0
	for wave in range(1,121):
		var hp := Balance.health_scale(wave)
		var damage := Balance.damage_scale(wave)
		if hp<prev_hp or damage<prev_damage or hp>Balance.HEALTH_CAP or damage>Balance.DAMAGE_CAP:
			_fail("nonmonotonic or unbounded wave curve")
			return
		prev_hp = hp
		prev_damage = damage
		var weights := Balance.composition(wave)
		if wave==1 and (weights["brute"]!=0.0 or weights["charger"]!=0.0):
			_fail("early elite gating")
			return
		if wave==2 and float(weights["brute"])/Balance.total_weight(weights)>0.15:
			_fail("early brute saturation")
			return
		if wave in [1,2,5,10,20,40,80,120]:
			var counts := {}
			for i in range(2000):
				var kind := Balance.choose(weights,rng.randf())
				counts[kind] = int(counts.get(kind,0))+1
			waves.append({"wave":wave,"health_multiplier":hp,"damage_multiplier":damage,"weights":weights,"sampled_counts":counts})
	var director := Director.new()
	director.track_damage(48.0)
	director.next_wave(100.0,10.0)
	if director.pressure>=1.0 or director.damage_taken!=0.0:
		_fail("healing must not hide received damage")
		return
	var difficulty_rows: Array = []
	for wave in range(1,121):
		var baseline := Director.new()
		baseline.wave = wave
		var previous_hp := 0.0
		var previous_damage := 0.0
		var previous_quota := 0
		for id in Difficulty.IDS:
			var tuned := Director.new()
			tuned.wave = wave
			tuned.difficulty_id = id
			if tuned.health_multiplier()<previous_hp or tuned.damage_multiplier()<previous_damage or tuned.quota()<previous_quota or tuned.quota()>180 or tuned.interval()<=0.0:
				_fail("difficulty scaling monotonicity and caps")
				return
			if id=="normal" and (tuned.quota()!=baseline.quota() or not is_equal_approx(tuned.health_multiplier(),Balance.health_scale(wave)) or not tuned.modifier().is_empty()):
				_fail("normal difficulty baseline unchanged")
				return
			if tuned.is_boss_wave() and not tuned.modifier().is_empty():
				_fail("boss wave cannot stack modifier")
				return
			previous_hp = tuned.health_multiplier()
			previous_damage = tuned.damage_multiplier()
			previous_quota = tuned.quota()
			if wave in [1,6,9,12,15,120]:
				difficulty_rows.append({"wave":wave,"difficulty":id,"health":previous_hp,"damage":previous_damage,"quota":previous_quota,"modifier":tuned.modifier()})
	print("PASS 0.98.7 difficulty matrix: 360 wave configurations, normal baseline and caps")
	var trial_path := "user://balance_challenge_0988.cfg"
	if FileAccess.file_exists(trial_path):
		DirAccess.remove_absolute(trial_path)
	for id in Challenges.IDS:
		var spec: Dictionary = Challenges.spec(id)
		var goal := int(spec["waves"])
		if Challenges.cleared(id,goal-1,100.0,100.0) or Challenges.cleared(id,goal,100.0,0.0) or not Challenges.cleared(id,goal,100.0,1.0):
			_fail("challenge completion guard")
			return
		for difficulty in Difficulty.IDS:
			for wave in range(1,goal+1):
				var trial := Director.new()
				trial.challenge_id = id
				trial.difficulty_id = difficulty
				trial.wave = wave
				if trial.quota()>180 or trial.interval()<=0.0:
					_fail("challenge horde bounds")
					return
			if Profile.record_challenge(id,difficulty,goal-1,100.0,100.0,true,trial_path)!=OK:
				_fail("challenge partial persistence")
				return
			var partial := Profile.read(trial_path)
			if int(partial[Challenges.record_key(id,difficulty,"wins")])!=0 or Profile.record_challenge(id,difficulty,goal,100.0,100.0,true,trial_path)!=OK:
				_fail("challenge false completion")
				return
			var first := Profile.read(trial_path)
			if int(first["cash"])-int(partial["cash"])!=int(spec["cash"])+Difficulty.bonus(difficulty,int(spec["cash"]),true) or int(first["best_wave"])!=0:
				_fail("challenge reward isolation")
				return
			if Profile.record_challenge(id,difficulty,goal,90.0,100.0,true,trial_path)!=OK:
				_fail("challenge repeat persistence")
				return
			var repeat_data := Profile.read(trial_path)
			if int(repeat_data["cash"])!=int(first["cash"]) or int(repeat_data["xp"])!=int(first["xp"]) or int(repeat_data["parts"])!=int(first["parts"]) or float(repeat_data[Challenges.record_key(id,difficulty,"time")])!=90.0:
				_fail("challenge repeat reward or personal best")
				return
	if Challenges.cleared("rush",3,241.0,100.0) or not Challenges.cleared("rush",3,240.0,100.0):
		_fail("challenge deadline boundary")
		return
	DirAccess.remove_absolute(trial_path)
	print("PASS 0.98.8 challenge goals, deadline, isolated records and first-clear rewards")
	var rotations := {}
	for day in range(12):
		var id := Daily.contract(day)
		var modifier := Daily.modifier(day)
		rotations[id+":"+modifier] = true
		for difficulty in Difficulty.IDS:
			for wave in range(1,121):
				var rotating := Director.new()
				rotating.daily_day = day
				rotating.challenge_id = id
				rotating.difficulty_id = difficulty
				rotating.wave = wave
				if rotating.quota()>180 or rotating.interval()<=0.0 or rotating.health_multiplier()<=0.0 or rotating.damage_multiplier()<=0.0:
					_fail("daily rotation bounds")
					return
	if rotations.size()!=12 or Daily.contract(0)!=Daily.contract(12) or Daily.modifier(0)!=Daily.modifier(12):
		_fail("daily 12-day unique rotation")
		return
	var daily_path := "user://balance_daily_0990.cfg"
	DirAccess.remove_absolute(daily_path)
	if Profile.record_daily(0,"normal",2,100.0,100.0,true,daily_path)!=OK or int(Profile.read(daily_path)["challenge_daily_claimed_day"])!=-1:
		_fail("daily incomplete cannot claim")
		return
	if Profile.record_daily(0,"normal",3,100.0,100.0,true,daily_path)!=OK:
		_fail("daily first claim")
		return
	var initial_daily := Profile.read(daily_path)
	if int(initial_daily["cash"])!=100 or int(initial_daily["challenge_daily_days"])!=1 or int(initial_daily["challenge_rush_normal_wins"])!=0:
		_fail("daily independent reward")
		return
	if Profile.record_daily(0,"hard",3,90.0,100.0,true,daily_path)!=OK:
		_fail("daily alternate difficulty replay")
		return
	var replay_daily := Profile.read(daily_path)
	if int(replay_daily["cash"])!=100 or float(replay_daily["challenge_daily_time_hard"])!=90.0 or int(replay_daily["challenge_daily_days"])!=1:
		_fail("daily duplicate claim")
		return
	if Profile.record_daily(1,"hard",5,100.0,100.0,true,daily_path)!=OK or Profile.record_daily(0,"nightmare",3,80.0,100.0,true,daily_path)!=OK:
		_fail("daily rollover save")
		return
	var next_daily := Profile.read(daily_path)
	if int(next_daily["cash"])!=220 or int(next_daily["challenge_daily_days"])!=2 or int(next_daily["challenge_daily_claimed_day"])!=1 or float(next_daily["challenge_daily_time_normal"])!=0.0 or float(next_daily["challenge_daily_time_nightmare"])!=0.0:
		_fail("daily rollover and rollback protection")
		return
	DirAccess.remove_absolute(daily_path)
	print("PASS 0.99.0 daily 12 rotations, 4320 bounded configurations and isolated daily claims")
	var event_path := "user://balance_events_0991.cfg"
	DirAccess.remove_absolute(event_path)
	var event_data := Profile.read(event_path)
	if Events.week(4)!=0 or Events.week(10)!=0 or Events.week(11)!=1 or Events.start_day(2)!=18:
		_fail("weekly Monday UTC boundaries")
		return
	for week_id in range(3):
		Events.advance(event_data,week_id,{})
		if Events.active(week_id).size()!=3:
			_fail("weekly task count")
			return
		for event_id in Events.active(week_id):
			if Events.claim(event_data,week_id,event_id):
				_fail("weekly early claim")
				return
			Events.advance(event_data,week_id,{event_id:100000})
			if int(event_data[Events.progress_key(event_id)])!=int(Events.TASKS[event_id]["goal"]) or not Events.claim(event_data,week_id,event_id) or Events.claim(event_data,week_id,event_id):
				_fail("weekly capped progress and single claim")
				return
		if int(event_data["event_weeks_completed"])!=week_id+1:
			_fail("weekly full completion counter")
			return
	Events.advance(event_data,1,{"kills":100})
	if int(event_data["event_week"])!=2 or Events.claim(event_data,1,"daily"):
		_fail("weekly rollback or stale claim")
		return
	event_data["wins"] = 25
	if not Events.claim_milestone(event_data,"veteran") or Events.claim_milestone(event_data,"veteran") or Events.claim_milestone(event_data,"slayer"):
		_fail("lifetime achievement guards")
		return
	var current_week := Events.week(Daily.today())
	if Profile.record(true,250,0,event_path,[],[],0,12,1,2,-1,100.0,100.0,[],{},"hard",3)!=OK:
		_fail("weekly integrated profile record")
		return
	var integrated := Profile.read(event_path)
	var metrics := {"kills":250,"extract":1,"waves":12,"contracts":3,"bosses":3,"daily":0,"hard_extract":1,"challenges":0}
	for event_id in Events.active(current_week):
		if int(integrated[Events.progress_key(event_id)])!=mini(int(metrics[event_id]),int(Events.TASKS[event_id]["goal"])):
			_fail("weekly actual run contribution")
			return
	if Profile.claim_milestone("first_extract",event_path)!=OK or Profile.claim_milestone("first_extract",event_path)==OK:
		_fail("lifetime persisted claim")
		return
	if int(Profile.read(event_path)["cash"])-int(integrated["cash"])!=75:
		_fail("lifetime persisted reward")
		return
	DirAccess.remove_absolute(event_path)
	print("PASS 0.99.1 weekly rotations, progress caps, monotonic weeks and lifetime rewards")
	var special_path := "user://balance_special_0992.cfg"
	DirAccess.remove_absolute(special_path)
	if Challenges.IDS.size()!=3 or Challenges.all_ids().size()!=6:
		_fail("daily pool preserved")
		return
	for id in Challenges.SPECIAL_IDS:
		var spec: Dictionary = Challenges.spec(id)
		for difficulty in Difficulty.IDS:
			for wave in range(1,int(spec["waves"])+1):
				var special := Director.new()
				special.challenge_id = id
				special.difficulty_id = difficulty
				special.wave = wave
				if special.quota()<1 or special.quota()>180 or special.interval()<=0.0 or (special.is_boss_wave() and not special.modifier().is_empty()):
					_fail("special wave bounds")
					return
				if id=="hunt" and special.boss_kind()!=str(spec["boss_waves"].get(wave,"")):
					_fail("special boss schedule")
					return
			if Profile.record_challenge(id,difficulty,int(spec["waves"]),120.0,70.0,true,special_path)!=OK:
				_fail("special challenge save")
				return
			var saved_special := Profile.read(special_path)
			if int(saved_special[Challenges.record_key(id,difficulty,"wins")])!=1 or int(saved_special["best_wave"])!=0:
				_fail("special record isolation")
				return
	DirAccess.remove_absolute(special_path)
	print("PASS 0.99.2 special boss schedule, 42 wave configurations and isolated records")
	var economy := []
	for completed in [0,1,2,5,10,20,40]:
		economy.append({"completed_waves":completed,"parts":Balance.wave_parts(completed),"boss_bonus_parts":floori(float(completed)/5.0)*3,"tokens":floori(float(completed)/3.0)})
	var costs := {"weapon_max_cash":0,"weapon_max_parts":0,"armor_max_cash":0,"armor_max_parts":0,"module_max_cash":0,"module_max_parts":0}
	for rank in range(5):
		var weapon := Weapons.upgrade_cost(rank)
		var armor := Profile.armor_cost(rank)
		costs["weapon_max_cash"] += int(weapon["cash"])
		costs["weapon_max_parts"] += int(weapon["parts"])
		costs["armor_max_cash"] += int(armor["cash"])
		costs["armor_max_parts"] += int(armor["parts"])
	for rank in range(3):
		var mod := Weapons.mod_cost(rank)
		costs["module_max_cash"] += int(mod["cash"])
		costs["module_max_parts"] += int(mod["parts"])
	var report := {"model":"60Hz ideal auto-reload DPS; geometric spread estimate, not actual gameplay hit rate; seeded wave sampling","weapon_configurations":configs,"weapons":rows,"waves":waves,"economy":economy,"difficulty":difficulty_rows,"upgrade_costs":costs}
	DirAccess.make_dir_recursive_absolute("res://build")
	var file := FileAccess.open("res://build/balance.json",FileAccess.WRITE)
	if file==null:
		_fail("report write")
		return
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("PASS 0.26 balance ",configs," configurations; 120 waves; 16000 seeded spawns")
	quit(0)
