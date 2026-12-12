extends Node2D
class_name LabCombat

const CAPACITY := 30
const INITIAL_RESERVE := 90
const DAMAGE := 24
const SHOT_INTERVAL := 0.135
const RELOAD_SECONDS := 1.65
const RANGE := 900.0
const AIM_THRESHOLD := 0.25
const MAX_IMPACT_SPEED := 110.0
const MAX_EFFECTS := 24
const IMPACT_LIFETIME := 0.24

static func material_color(material: String) -> Color:
	match material:
		"metal": return Color(1.0,0.76,0.37)
		"wood": return Color(0.78,0.56,0.32)
		"target": return Color(0.78,0.89,0.68)
		_: return Color(0.65,0.67,0.63)

static func impact_impulse(body: RigidBody2D,direction: Vector2) -> Vector2:
	if direction.is_zero_approx():
		return Vector2.ZERO
	var axis := direction.normalized()
	# A heavy object gains less velocity; repeated shots cannot accelerate it indefinitely.
	var headroom := maxf(0.0,MAX_IMPACT_SPEED-body.linear_velocity.dot(axis))
	return axis*minf(65.0,headroom*body.mass)
var weapon_id := "rifle"
var inventory: Dictionary = {}
var grenade_count := LabArsenal.GRENADE_COUNT
var grenades: Array[Dictionary] = []
var explosions: Array[Dictionary] = []
var ammo := CAPACITY
var reserve := INITIAL_RESERVE
var cooldown := 0.0
var reload_left := 0.0
var shots := 0
var target_hits := 0
var infected_hits := 0
var operator: LabOperator
var audio: LabAudio
var effects: Array[Dictionary] = []
var last_collider: Object
var rng := RandomNumberGenerator.new()
var flash_left := 0.0
var reload_cue := 0

func _ready() -> void:
	z_index = 5
	rng.seed = 6502
	audio = LabAudio.new()
	add_child(audio)
	_reset_inventory()

func spec() -> Dictionary:
	return LabArsenal.profile(weapon_id)

func is_melee() -> bool:
	return weapon_id=="knife"

func _reset_inventory() -> void:
	inventory.clear()
	for id in LabArsenal.ORDER:
		var profile := LabArsenal.profile(id)
		inventory[id] = {"ammo":int(profile["capacity"]),"reserve":int(profile["reserve"])}

func _save_active() -> void:
	inventory[weapon_id] = {"ammo":ammo,"reserve":reserve}

func snapshot_supply() -> Dictionary:
	_save_active()
	return {"weapon_id":weapon_id,"inventory":inventory.duplicate(true),"grenades":grenade_count}

static func initial_supply() -> Dictionary:
	var slots := {}
	for id in LabArsenal.ORDER:
		var profile := LabArsenal.profile(id)
		slots[id] = {"ammo":int(profile["capacity"]),"reserve":int(profile["reserve"])}
	return {"weapon_id":"rifle","inventory":slots,"grenades":LabArsenal.GRENADE_COUNT}

func restore_supply(data: Dictionary) -> bool:
	if not LabCheckpoint.valid_supply(data):
		return false
	clear_room_effects()
	inventory = data["inventory"].duplicate(true)
	# JSON numbers can be floats; normalize before any later snapshot.
	for id in LabArsenal.ORDER:
		inventory[id]["ammo"] = int(inventory[id]["ammo"])
		inventory[id]["reserve"] = int(inventory[id]["reserve"])
	weapon_id = str(data["weapon_id"])
	ammo = int(inventory[weapon_id]["ammo"])
	reserve = int(inventory[weapon_id]["reserve"])
	grenade_count = int(data["grenades"])
	cooldown = 0.0
	return true

func clear_room_effects() -> void:
	# Consumables already spent remain spent; no old-room blast can fire in the new room.
	grenades.clear()
	explosions.clear()
	effects.clear()
	last_collider = null
	reload_left = 0.0
	reload_cue = 0
	flash_left = 0.0
	if operator!=null:
		operator.advance_action(10.0)
	queue_redraw()

func switch_weapon(id: String) -> bool:
	if id==weapon_id or not LabArsenal.PROFILES.has(id):
		return false
	_save_active()
	weapon_id = id
	ammo = int(inventory[id]["ammo"])
	reserve = int(inventory[id]["reserve"])
	reload_left = 0.0
	reload_cue = 0
	cooldown = maxf(cooldown,0.22)
	if operator!=null:
		operator.advance_action(10.0)
	audio.play_sound("reload_ready")
	return true

func cycle_weapon() -> bool:
	return switch_weapon(LabArsenal.next_weapon(weapon_id))

func reward_wave() -> void:
	_save_active()
	for id in LabArsenal.ORDER:
		var profile := LabArsenal.profile(id)
		inventory[id]["reserve"] = mini(int(profile["reserve"]),int(inventory[id]["reserve"])+int(profile["reward"]))
	reserve = int(inventory[weapon_id]["reserve"])

func weapon_caption() -> String:
	return str(spec()["label"])

func request_reload() -> bool:
	if is_melee() or reload_left>0.0 or ammo>=int(spec()["capacity"]) or reserve<=0:
		return false
	reload_left = float(spec()["reload"])
	reload_cue = 0
	if operator!=null:
		operator.begin_action("reload",reload_left)
	audio.play_sound("reload_out")
	return true

func reset_encounter_supply() -> void:
	_reset_inventory()
	weapon_id = "rifle"
	ammo = CAPACITY
	reserve = INITIAL_RESERVE
	grenade_count = LabArsenal.GRENADE_COUNT
	grenades.clear()
	explosions.clear()
	cooldown = 0.0
	reload_left = 0.0
	reload_cue = 0
	if operator!=null:
		operator.advance_action(10.0)

func refill_training_supply() -> bool:
	if is_melee() or ammo!=0 or reserve!=0 or reload_left>0.0:
		return false
	ammo = int(spec()["capacity"])
	reserve = int(spec()["reserve"])
	return true

func advance(delta: float,trigger: bool,aim: Vector2) -> void:
	if operator!=null:
		operator.advance_action(delta)
	cooldown = maxf(0.0,cooldown-delta)
	flash_left = maxf(0.0,flash_left-delta)
	if reload_left>0.0:
		reload_left = maxf(0.0,reload_left-delta)
		var progress: float = 1.0-reload_left/float(spec()["reload"])
		if reload_cue==0 and progress>=0.65:
			reload_cue = 1
			audio.play_sound("reload_in")
		if reload_cue==1 and progress>=0.88:
			reload_cue = 2
			audio.play_sound("reload_ready")
		if reload_left<=0.0:
			var transferred := mini(int(spec()["capacity"])-ammo,reserve)
			ammo += transferred
			reserve -= transferred
	for i in range(effects.size()-1,-1,-1):
		effects[i]["life"] = float(effects[i]["life"])-delta
		if float(effects[i]["life"])<=0.0:
			effects.remove_at(i)
	_advance_grenades(delta)
	if trigger and aim.length_squared()>=AIM_THRESHOLD*AIM_THRESHOLD and cooldown<=0.0 and reload_left<=0.0 and (operator==null or operator.ready_to_fire()):
		if is_melee() or ammo>0:
			fire(aim.normalized())
		elif reserve>0:
			request_reload()
		else:
			cooldown = 0.28
			audio.play_sound("empty")
	queue_redraw()

func fire(direction: Vector2) -> bool:
	if operator==null or direction.length_squared()<0.5 or (ammo<=0 and not is_melee()) or cooldown>0.0 or reload_left>0.0:
		return false
	direction = direction.normalized()
	if not is_melee():
		ammo -= 1
	shots += 1
	var profile := spec()
	cooldown = float(profile["interval"])
	flash_left = 0.075 if not is_melee() else 0.0
	operator.kick_weapon(direction)
	audio.play_sound(str(profile["sound"]))
	var pellets := int(profile["pellets"])
	for i in range(pellets):
		var offset := 0.0 if pellets==1 else (float(i)/float(pellets-1)-0.5)*float(profile["spread"])
		_trace(direction.rotated(offset),float(profile["range"]),int(profile["damage"]),is_melee())
	return true

func _trace(direction: Vector2,reach: float,damage: int,melee: bool) -> void:
	# Collision ray starts at the physical actor anchor. Starting beyond the muzzle
	# would permit shooting through nearby walls. Visual trace is aligned separately.
	var start := operator.global_position
	var finish := start+direction*reach
	var query := PhysicsRayQueryParameters2D.create(start,finish,1|4|8|16,[operator.get_rid()])
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	last_collider = null
	var normal := -direction
	var material := "stone"
	if not hit.is_empty():
		finish = hit["position"]
		normal = hit["normal"]
		if normal.is_zero_approx():
			normal = -direction
		last_collider = hit["collider"]
		material = str(last_collider.get_meta("impact_material","stone"))
		if last_collider is LabTarget:
			material = "target"
			if (last_collider as LabTarget).take_hit(damage):
				target_hits += 1
				audio.play_sound("hit")
		elif last_collider is LabInfected:
			material = "target"
			if (last_collider as LabInfected).take_hit(damage,direction):
				infected_hits += 1
				audio.play_sound("hit")
		elif last_collider is RigidBody2D:
			var rigid := last_collider as RigidBody2D
			rigid.apply_central_impulse(impact_impulse(rigid,direction))
		if material!="target":
			audio.play_sound("impact_"+material)
	# Projected muzzle from the actual pose. Keep the physical ray at the
	# ground anchor and limit visual overshoot at very close collisions.
	var muzzle: Vector2 = operator.muzzle_global()
	var visual_start: Vector2 = start if melee else start+(muzzle-start).limit_length(start.distance_to(finish)*0.90)
	var sparks: PackedVector2Array = PackedVector2Array()
	if not hit.is_empty():
		var count := 9 if material=="metal" else 6
		for i in range(count):
			sparks.append(normal.rotated(rng.randf_range(-1.1,1.1))*rng.randf_range(12.0,38.0))
	effects.append({"from":visual_start,"to":finish,"hit":not hit.is_empty(),"life":IMPACT_LIFETIME,"sparks":sparks,"material":material,"melee":melee})
	while effects.size()>MAX_EFFECTS:
		effects.pop_front()

func throw_grenade(direction: Vector2) -> bool:
	if operator==null or grenade_count<=0 or direction.length_squared()<0.25:
		return false
	var start := operator.global_position
	var axis := direction.normalized()
	var finish := start+axis*LabArsenal.GRENADE_THROW
	var ray := PhysicsRayQueryParameters2D.create(start,finish,1|4,[operator.get_rid()])
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		finish = start+axis*maxf(0.0,start.distance_to(Vector2(hit["position"]))-15.0)
	grenade_count -= 1
	grenades.append({"from":start,"to":finish,"left":LabArsenal.GRENADE_FUSE})
	queue_redraw()
	audio.play_sound("reload_out")
	return true

func _advance_grenades(delta: float) -> void:
	for i in range(grenades.size()-1,-1,-1):
		grenades[i]["left"] = float(grenades[i]["left"])-delta
		if float(grenades[i]["left"])<=0.0:
			_detonate(Vector2(grenades[i]["to"]))
			grenades.remove_at(i)
	for i in range(explosions.size()-1,-1,-1):
		explosions[i]["life"] = float(explosions[i]["life"])-delta
		if float(explosions[i]["life"])<=0.0:
			explosions.remove_at(i)

func _detonate(center: Vector2) -> void:
	var circle := CircleShape2D.new()
	circle.radius = LabArsenal.GRENADE_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0,center)
	query.collision_mask = 4|8|16
	var space := get_world_2d().direct_space_state
	var seen := {}
	for result in space.intersect_shape(query,32):
		var body := result["collider"] as PhysicsBody2D
		if not is_instance_valid(body) or seen.has(body.get_instance_id()):
			continue
		seen[body.get_instance_id()] = true
		var point: Vector2 = body.global_position
		var distance := center.distance_to(point)
		if distance>LabArsenal.GRENADE_RADIUS:
			continue
		if distance>1.0:
			var obstruction := PhysicsRayQueryParameters2D.create(center,point,1|4,[body.get_rid()])
			obstruction.hit_from_inside = true
			if not space.intersect_ray(obstruction).is_empty():
				continue
		var damage := maxi(1,roundi(float(LabArsenal.GRENADE_DAMAGE)*(1.0-distance/LabArsenal.GRENADE_RADIUS)))
		if body is LabInfected:
			if (body as LabInfected).take_hit(damage,center.direction_to(point)):
				infected_hits += 1
		elif body is LabTarget:
			if (body as LabTarget).take_hit(damage):
				target_hits += 1
		elif body is RigidBody2D:
			var rigid := body as RigidBody2D
			rigid.apply_central_impulse(impact_impulse(rigid,center.direction_to(point)))
	explosions.append({"center":center,"life":0.38})
	audio.play_sound("grenade")

func _draw() -> void:
	for effect in effects:
		var life := float(effect["life"])
		var a := to_local(Vector2(effect["from"]))
		var b := to_local(Vector2(effect["to"]))
		if life>IMPACT_LIFETIME-0.065 and bool(effect.get("melee",false)):
			draw_line(a,b,Color(0.88,0.91,0.81,0.65),3.0,true)
		elif life>IMPACT_LIFETIME-0.065:
			draw_line(a,b,Color(1.0,0.81,0.45,clampf((life-IMPACT_LIFETIME+0.065)/0.065,0.0,1.0)*0.8),1.7,true)
			draw_circle(a,8.0,Color(1.0,0.57,0.16,0.28))
			draw_circle(a,4.0,Color(1.0,0.88,0.52,0.90))
			draw_circle(a,2.0,Color(1.0,0.98,0.85,1.0))
		if bool(effect["hit"]):
			var elapsed := 1.0-clampf(life/IMPACT_LIFETIME,0.0,1.0)
			var material := str(effect["material"])
			var tint := material_color(material)
			tint.a = 1.0-elapsed
			if elapsed<0.45:
				draw_circle(b,3.0+elapsed*5.0,Color(tint.r,tint.g,tint.b,(1.0-elapsed)*0.35))
			var sparks: PackedVector2Array = effect["sparks"]
			for spark_velocity in sparks:
				var offset: Vector2 = spark_velocity*elapsed
				if material=="metal":
					draw_line(b+offset*0.72,b+offset,tint,1.3,true)
				else:
					draw_circle(b+offset,1.8+elapsed*1.2,tint)

	for grenade in grenades:
		var phase := clampf(1.0-float(grenade["left"])/LabArsenal.GRENADE_FUSE,0.0,1.0)
		var start := to_local(Vector2(grenade["from"]))
		var finish := to_local(Vector2(grenade["to"]))
		var point := start.lerp(finish,minf(1.0,phase*2.5))
		draw_circle(point,6.0,Color(0.20,0.25,0.16))
		draw_circle(point,2.5,Color(0.98,0.55,0.22))
		draw_arc(finish,12.0,0.0,TAU,24,Color(1.0,0.65,0.28,0.7),2.0,true)
	for explosion in explosions:
		var life := float(explosion["life"])/0.38
		var point := to_local(Vector2(explosion["center"]))
		var radius := lerpf(12.0,LabArsenal.GRENADE_RADIUS,1.0-life)
		draw_circle(point,radius,Color(0.92,0.48,0.12,life*0.20))
		draw_arc(point,radius,0.0,TAU,48,Color(1.0,0.77,0.40,life*0.85),3.0,true)

func ammo_caption() -> String:
	return "SEM LIMITE" if is_melee() else "%02d / %03d" % [ammo,reserve]

func reload_caption() -> String:
	if is_melee():
		return "SEM RECARGA"
	if reload_left>0.0:
		return "RECARREGANDO"
	if ammo==0 and reserve==0:
		return "REPOR"
	return "RECARGA"
