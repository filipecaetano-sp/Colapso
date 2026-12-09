extends RefCounted
# Pure simulation: no scene, sockets, file access or client-trusted damage.
const CAP := 16
const MAG := 12
const RESERVE := 96
const SHOT_INTERVAL := 0.22
const RELOAD := 1.25
const RANGE := 430.0
const ENEMY_RADIUS := 19.0
const WAVES := 3
const MODES := ["survival","relay"]
const REVIVE_RADIUS := 65.0
const REVIVE_SECONDS := 3.0
const REVIVE_HP := 40
const REVIVE_LIMIT := 1
const HOLD_SECONDS := 8.0
const HOLD_RADIUS := 95.0
const EXTRACT_SECONDS := 5.0
const RELAYS := [Vector2(180,225),Vector2(450,115),Vector2(720,225)]
const EXIT := Vector2(450,350)
var mode := "survival"
var held := 0.0
var extracting := false
var extracted := 0.0
const WORLD := Rect2(0,0,900,450)
const ENTRY := [Vector2(55,55),Vector2(845,395),Vector2(845,55),Vector2(55,395)]
var enemies: Dictionary = {}
var weapons: Dictionary = {}
var wave := 1
var kills := 0
var spawned := 0
var quota := 0
var next_id := 1
var spawn_left := 0.6
var rest := 0.0
var result := 0
func reset(ids: Array,mission: String="survival") -> void:
	mode = mission if mission in MODES else "survival"
	held = 0.0
	extracting = false
	extracted = 0.0
	enemies.clear()
	weapons.clear()
	for id in ids:
		weapons[id] = {"hp":100,"mag":MAG,"reserve":RESERVE,"cooldown":0.0,"reload":0.0,"aim":Vector2.DOWN,"fire":false,"shot":0,"revives":0,"revive_progress":0.0,"interact":false}
	wave = 1
	kills = 0
	spawned = 0
	quota = wave_quota(ids.size(),wave)
	next_id = 1
	spawn_left = 0.6
	rest = 0.0
	result = 0
static func wave_quota(count: int,index: int) -> int:
	return clampi(4+clampi(count,1,4)*2+index*2,1,24)
func remove(id: int) -> void:
	weapons.erase(id)
	# Recalculate only the unspawned quota. Never discard existing enemies.
	quota = maxi(spawned,wave_quota(weapons.size(),wave))
func living(id: int) -> bool:
	return weapons.has(id) and int(weapons[id]["hp"])>0
func input(id: int,aim: Vector2,fire: bool,reload: bool,interact: bool=false) -> void:
	if not living(id) or not aim.is_finite() or result!=0:
		return
	var item: Dictionary = weapons[id]
	if aim.length_squared()>0.001:
		item["aim"] = aim.normalized()
	item["interact"] = interact
	item["fire"] = fire and not interact and aim.length_squared()>0.001
	if reload:
		begin_reload(id)
func begin_reload(id: int) -> void:
	if not living(id):
		return
	var item: Dictionary = weapons[id]
	if int(item["mag"])<MAG and int(item["reserve"])>0 and float(item["reload"])<=0.0:
		item["reload"] = RELOAD
func spawn(point: Vector2,kind: int=0) -> bool:
	if enemies.size()>=CAP or not point.is_finite() or not WORLD.has_point(point):
		return false
	var hp := 45 if kind==0 else 30
	enemies[next_id] = {"at":point,"hp":hp,"kind":clampi(kind,0,1),"attack":0.0}
	next_id += 1
	spawned += 1
	return true
func _shoot(id: int,point: Vector2) -> void:
	var item: Dictionary = weapons[id]
	if int(item["mag"])<=0 or float(item["reload"])>0.0 or float(item["cooldown"])>0.0:
		return
	item["mag"] -= 1
	item["cooldown"] = SHOT_INTERVAL
	item["shot"] += 1
	var aim: Vector2 = item["aim"]
	var closest := RANGE+1.0
	var hit := -1
	for enemy_id in enemies:
		var offset: Vector2 = enemies[enemy_id]["at"]-point
		var along := offset.dot(aim)
		if along>=0.0 and along<=RANGE and along<closest and absf(offset.cross(aim))<=ENEMY_RADIUS:
			closest = along
			hit = enemy_id
	if hit>=0:
		enemies[hit]["hp"] -= 25
		if int(enemies[hit]["hp"])<=0:
			enemies.erase(hit)
			kills += 1
func _revive_step(dt: float,players: Dictionary,clock: float,timeout: float) -> void:
	for target in weapons:
		var down: Dictionary = weapons[target]
		if living(target) or int(down["revives"])>=REVIVE_LIMIT or not players.has(target):
			down["revive_progress"] = 0.0
			continue
		var point: Vector2 = players[target]["position"]
		var helper := false
		for id in weapons:
			if id==target or not living(id) or not players.has(id):
				continue
			if clock-float(players[id]["received"])<=timeout and bool(weapons[id]["interact"]) and point.distance_squared_to(players[id]["position"])<=REVIVE_RADIUS*REVIVE_RADIUS:
				helper = true
				break
		down["revive_progress"] = minf(REVIVE_SECONDS,float(down["revive_progress"])+dt) if helper else 0.0
		if float(down["revive_progress"])>=REVIVE_SECONDS-0.00001:
			down["hp"] = REVIVE_HP
			down["revives"] += 1
			down["revive_progress"] = 0.0
			down["fire"] = false
			down["interact"] = false
			down["reload"] = 0.0
			players[target]["direction"] = Vector2.ZERO
			players[target]["received"] = -100.0
func objective_point() -> Vector2:
	return EXIT if extracting else RELAYS[clampi(wave-1,0,RELAYS.size()-1)]
func _hold_step(dt: float,players: Dictionary) -> void:
	if mode!="relay":
		return
	var point := objective_point()
	var living_count := 0
	var nearby := 0
	for id in weapons:
		if living(id) and players.has(id):
			living_count += 1
			if point.distance_squared_to(players[id]["position"])<=HOLD_RADIUS*HOLD_RADIUS:
				nearby += 1
	if extracting:
		extracted = minf(EXTRACT_SECONDS,extracted+dt) if living_count>0 and nearby==living_count else 0.0
		if extracted>=EXTRACT_SECONDS-0.00001:
			result = 1
	elif nearby>0:
		held = minf(HOLD_SECONDS,held+dt)
func step(delta: float,players: Dictionary,clock: float,timeout: float) -> void:
	if result!=0 or weapons.is_empty():
		return
	var dt := clampf(delta,0.0,0.1)
	var alive := 0
	for id in weapons:
		if not living(id) or not players.has(id):
			continue
		alive += 1
		var item: Dictionary = weapons[id]
		item["cooldown"] = maxf(0.0,float(item["cooldown"])-dt)
		if float(item["reload"])>0.0:
			item["reload"] = maxf(0.0,float(item["reload"])-dt)
			if float(item["reload"])<=0.0:
				var transfer := mini(MAG-int(item["mag"]),int(item["reserve"]))
				item["mag"] += transfer
				item["reserve"] -= transfer
		if clock-float(players[id]["received"])<=timeout and bool(item["fire"]):
			if int(item["mag"])<=0:
				begin_reload(id)
			else:
				_shoot(id,players[id]["position"])
	if alive==0:
		result = -1
		return
	_revive_step(dt,players,clock,timeout)
	if extracting:
		_hold_step(dt,players)
		return
	if rest>0.0:
		rest = maxf(0.0,rest-dt)
		return
	_hold_step(dt,players)
	spawn_left -= dt
	if spawn_left<=0.0 and spawned<quota and enemies.size()<CAP:
		var kind := int(spawned%3==2)
		if spawn(ENTRY[posmod(spawned+wave,ENTRY.size())],kind):
			spawn_left = 0.55
	for enemy_id in enemies:
		var enemy: Dictionary = enemies[enemy_id]
		var at: Vector2 = enemy["at"]
		var target := -1
		var nearest := INF
		for id in weapons:
			if living(id) and players.has(id):
				var distance := at.distance_squared_to(players[id]["position"])
				if distance<nearest:
					nearest = distance
					target = id
		if target<0:
			continue
		enemy["attack"] = maxf(0.0,float(enemy["attack"])-dt)
		var target_at: Vector2 = players[target]["position"]
		if nearest>33.0*33.0:
			enemy["at"] = at.move_toward(target_at,(108.0 if int(enemy["kind"])==1 else 72.0)*dt)
		elif float(enemy["attack"])<=0.0:
			weapons[target]["hp"] = maxi(0,int(weapons[target]["hp"])-8)
			enemy["attack"] = 0.85
	# All-down is a loss even if the last enemy died this tick.
	var any_alive := false
	for id in weapons:
		if living(id):
			any_alive = true
			break
	if not any_alive:
		result = -1
		return
	if spawned>=quota and enemies.is_empty() and (mode!="relay" or held>=HOLD_SECONDS-0.00001):
		if wave>=WAVES:
			if mode=="relay":
				extracting = true
			else:
				result = 1
		else:
			wave += 1
			held = 0.0
			spawned = 0
			quota = wave_quota(weapons.size(),wave)
			rest = 3.0
			for id in weapons:
				if living(id):
					weapons[id]["hp"] = mini(100,int(weapons[id]["hp"])+12)
					weapons[id]["reserve"] = mini(RESERVE,int(weapons[id]["reserve"])+24)
func snapshot() -> Dictionary:
	var actors := {}
	for id in enemies:
		var e: Dictionary = enemies[id]
		actors[id] = [e["at"],e["hp"],e["kind"]]
	var stats := {}
	for id in weapons:
		var w: Dictionary = weapons[id]
		stats[id] = [w["hp"],w["mag"],w["reserve"],w["reload"],w["aim"],w["shot"],w["revives"],w["revive_progress"]]
	return {"enemies":actors,"stats":stats,"wave":wave,"kills":kills,"result":result,"rest":rest,"mode":mode,"held":held,"extracting":extracting,"extracted":extracted,"quota":quota,"spawned":spawned}
static func valid_snapshot(data: Dictionary) -> bool:
	for key in ["enemies","stats","wave","kills","result","rest","mode","held","extracting","extracted","quota","spawned"]:
		if not data.has(key):
			return false
	if not data["enemies"] is Dictionary or not data["stats"] is Dictionary or data["enemies"].size()>CAP or data["stats"].size()>4:
		return false
	if not data["wave"] is int or data["wave"]<1 or data["wave"]>WAVES or not data["kills"] is int or data["kills"]<0 or data["kills"]>72 or not data["result"] is int or data["result"] not in [-1,0,1]:
		return false
	if not data["rest"] is float or not is_finite(data["rest"]) or data["rest"]<0.0 or data["rest"]>3.0:
		return false
	if not data["mode"] is String or data["mode"] not in MODES or not data["extracting"] is bool:
		return false
	if not data["held"] is float or not is_finite(data["held"]) or data["held"]<0.0 or data["held"]>HOLD_SECONDS or not data["extracted"] is float or not is_finite(data["extracted"]) or data["extracted"]<0.0 or data["extracted"]>EXTRACT_SECONDS:
		return false
	if not data["quota"] is int or not data["spawned"] is int or data["quota"]<1 or data["quota"]>24 or data["spawned"]<0 or data["spawned"]>data["quota"]:
		return false
	for id in data["enemies"]:
		var e = data["enemies"][id]
		if not id is int or id<=0 or not e is Array or e.size()!=3 or not e[0] is Vector2 or not e[0].is_finite() or not WORLD.has_point(e[0]) or not e[1] is int or e[1]<=0 or e[1]>45 or not e[2] is int or e[2] not in [0,1]:
			return false
	for id in data["stats"]:
		var w = data["stats"][id]
		if not id is int or id<=0 or not w is Array or w.size()!=8:
			return false
		if not w[0] is int or w[0]<0 or w[0]>100 or not w[1] is int or w[1]<0 or w[1]>MAG or not w[2] is int or w[2]<0 or w[2]>RESERVE:
			return false
		if not w[3] is float or not is_finite(w[3]) or w[3]<0.0 or w[3]>RELOAD or not w[4] is Vector2 or not w[4].is_finite() or w[4].length_squared()>1.01 or not w[5] is int or w[5]<0:
			return false
		if not w[6] is int or w[6]<0 or w[6]>REVIVE_LIMIT or not w[7] is float or not is_finite(w[7]) or w[7]<0.0 or w[7]>REVIVE_SECONDS:
			return false
	return true
