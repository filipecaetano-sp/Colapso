extends Node2D
class_name LabCombat

const CAPACITY := 30
const INITIAL_RESERVE := 90
const DAMAGE := 24
const SHOT_INTERVAL := 0.135
const RELOAD_SECONDS := 1.65
const RANGE := 900.0
const AIM_THRESHOLD := 0.32
var ammo := CAPACITY
var reserve := INITIAL_RESERVE
var cooldown := 0.0
var reload_left := 0.0
var shots := 0
var target_hits := 0
var operator: LabOperator
var audio: LabAudio
var effects: Array[Dictionary] = []
var last_collider: Object
var rng := RandomNumberGenerator.new()
var flash_left := 0.0

func _ready() -> void:
	z_index = 5
	rng.seed = 6502
	audio = LabAudio.new()
	add_child(audio)

func request_reload() -> bool:
	if reload_left>0.0 or ammo>=CAPACITY or reserve<=0:
		return false
	reload_left = RELOAD_SECONDS
	audio.play_sound("reload")
	return true

func refill_training_supply() -> bool:
	if ammo!=0 or reserve!=0 or reload_left>0.0:
		return false
	ammo = CAPACITY
	reserve = INITIAL_RESERVE
	return true

func advance(delta: float,trigger: bool,aim: Vector2) -> void:
	cooldown = maxf(0.0,cooldown-delta)
	flash_left = maxf(0.0,flash_left-delta)
	if reload_left>0.0:
		reload_left = maxf(0.0,reload_left-delta)
		if reload_left<=0.0:
			var transferred := mini(CAPACITY-ammo,reserve)
			ammo += transferred
			reserve -= transferred
	for i in range(effects.size()-1,-1,-1):
		effects[i]["life"] = float(effects[i]["life"])-delta
		if float(effects[i]["life"])<=0.0:
			effects.remove_at(i)
	if trigger and aim.length_squared()>=AIM_THRESHOLD*AIM_THRESHOLD and cooldown<=0.0 and reload_left<=0.0:
		if ammo>0:
			fire(aim.normalized())
		elif reserve>0:
			request_reload()
		else:
			cooldown = 0.28
			audio.play_sound("empty")
	queue_redraw()

func fire(direction: Vector2) -> bool:
	if operator==null or direction.length_squared()<0.5 or ammo<=0 or cooldown>0.0 or reload_left>0.0:
		return false
	direction = direction.normalized()
	ammo -= 1
	shots += 1
	cooldown = SHOT_INTERVAL
	flash_left = 0.075
	# Collision ray starts at the physical actor anchor. Starting beyond the muzzle
	# would permit shooting through nearby walls. Visual trace is aligned separately.
	var start := operator.global_position
	var finish := start+direction*RANGE
	var query := PhysicsRayQueryParameters2D.create(start,finish,1|4|8,[operator.get_rid()])
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	last_collider = null
	var normal := -direction
	if not hit.is_empty():
		finish = hit["position"]
		normal = hit["normal"]
		last_collider = hit["collider"]
		if last_collider is LabTarget:
			if (last_collider as LabTarget).take_hit(DAMAGE):
				target_hits += 1
				audio.play_sound("hit")
		elif last_collider is RigidBody2D:
			(last_collider as RigidBody2D).apply_central_impulse(direction*35.0)
	operator.kick_weapon()
	audio.play_sound("shot")
	# The 2D art uses a shared anchor but not a separate muzzle socket yet.
	var visual_start := start+direction*minf(53.0,start.distance_to(finish)*0.70)+Vector2(0,-32)
	effects.append({"from":visual_start,"to":finish,"normal":normal,"hit":not hit.is_empty(),"life":0.13,"seed":rng.randi()})
	while effects.size()>24:
		effects.pop_front()
	return true

func _draw() -> void:
	for effect in effects:
		var life := float(effect["life"])
		var a := to_local(Vector2(effect["from"]))
		var b := to_local(Vector2(effect["to"]))
		if life>0.065:
			draw_line(a,b,Color(1.0,0.81,0.45,life/0.13*0.8),1.7,true)
			draw_circle(a,5.0,Color(1.0,0.75,0.32,0.82))
		if bool(effect["hit"]):
			var local_rng := RandomNumberGenerator.new()
			local_rng.seed = int(effect["seed"])
			var elapsed := 1.0-clampf(life/0.13,0.0,1.0)
			for i in range(5):
				var dir := Vector2(effect["normal"]).rotated(local_rng.randf_range(-1.1,1.1))
				var offset := dir*local_rng.randf_range(5.0,25.0)*elapsed
				draw_circle(b+offset,1.6*(1.0-elapsed)+0.4,Color(0.97,0.76,0.43,1.0-elapsed))

func ammo_caption() -> String:
	return "%02d / %03d" % [ammo,reserve]

func reload_caption() -> String:
	if reload_left>0.0:
		return "RECARREGANDO"
	if ammo==0 and reserve==0:
		return "REPOR"
	return "RECARGA"
