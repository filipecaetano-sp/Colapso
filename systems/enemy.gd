extends CharacterBody2D
const Art = preload("res://systems/actor_art.gd")
const Horde = preload("res://systems/horde.gd")
const InfectedRoles = preload("res://systems/infected_roles.gd")
var approved_role_visual := false
const EliteTraits = preload("res://systems/elite_traits.gd")
var elite_trait := ""
const TYPES = {"predator":{"hp":54.0,"speed":125.0,"damage":8.0},"walker":{"hp":54.0,"speed":76.0,"damage":8.0},"runner":{"hp":36.0,"speed":144.0,"damage":7.0},"brute":{"hp":190.0,"speed":52.0,"damage":20.0},"spitter":{"hp":62.0,"speed":68.0,"damage":11.0},"charger":{"hp":110.0,"speed":85.0,"damage":18.0},"shielded":{"hp":125.0,"speed":63.0,"damage":14.0},"bloater":{"hp":95.0,"speed":60.0,"damage":10.0},"regenerator":{"hp":112.0,"speed":83.0,"damage":12.0},"frostguard":{"hp":160.0,"speed":58.0,"damage":16.0}}
var kind := "walker"
var health := 54.0
var health_ceiling := 54.0
var burn_left := 0.0
var burn_dps := 0.0
var burn_tick := 0.0
var burn_pending := 0.0
var frost_left := 0.0
var frost_slow := 0.0
var heal_delay := 0.0

func apply_element(element: String,rank: int) -> void:
	if dead or rank<=0:
		return
	rank = clampi(rank,1,3)
	if element=="fire":
		burn_dps = maxf(burn_dps,(3.0+2.0*rank)*EliteTraits.multiplier(elite_trait,"fire"))
		burn_left = 3.0
	elif element=="frost":
		var resistance := 0.35 if kind=="frostguard" else (0.5 if art.boss_skin else 1.0)
		frost_slow = maxf(frost_slow,(0.06+0.06*rank)*resistance*EliteTraits.multiplier(elite_trait,"frost"))
		frost_left = 2.0

func advance_status(delta: float) -> float:
	if dead:
		return 0.0
	heal_delay = maxf(0.0,heal_delay-delta)
	frost_left = maxf(0.0,frost_left-delta)
	if frost_left<=0.0:
		frost_slow = 0.0
	var had_burn := burn_left>0.0
	var damage_delta := minf(delta,burn_left)
	burn_left = maxf(0.0,burn_left-delta)
	if had_burn:
		burn_pending += damage_delta*burn_dps
		burn_tick += damage_delta
		heal_delay = 2.5
	var amount := 0.0
	if burn_tick>=0.25 or (burn_left<=0.0 and burn_pending>0.0):
		amount = burn_pending
		burn_pending = 0.0
		burn_tick = 0.0
	if burn_left<=0.0:
		burn_dps = 0.0
	if (kind=="regenerator" or elite_trait=="vital") and heal_delay<=0.0 and not had_burn:
		var regeneration := 7.0 if kind=="regenerator" else minf(7.0,health_ceiling*0.025)
		health = minf(health_ceiling,health+delta*regeneration)
	art.burning = burn_left>0.0
	art.frozen = frost_left>0.0
	return amount
var speed := 76.0
var damage := 8.0
var target
var level
var art
var path := PackedVector2Array()
var known_nav_revision := -1
var nav_timer := 0.0
var last_route_target := Vector2.INF
const ROUTE_RETARGET_DISTANCE := 96.0
const ROUTE_RETARGET_MIN_INTERVAL := 0.24
var route_age := 0.0
var attack_timer := 0.0
var dead := false
var corpse_velocity := Vector2.ZERO
var corpse_collision_shape: CircleShape2D
var corpse_query: PhysicsShapeQueryParameters2D
var corpse_spin := 0.0

static func corpse_contact_response(incoming: Vector2,normal: Vector2) -> Vector2:
	if normal.length_squared()<0.5:
		return Vector2.ZERO
	var axis := normal.normalized()
	var approach := incoming.dot(axis)
	if approach>=0.0:
		return incoming*0.65
	return incoming.slide(axis)*0.68-axis*approach*0.12

func apply_corpse_impulse(force: Vector2) -> void:
	if not dead or force.length_squared()<1.0:
		return
	corpse_velocity = (corpse_velocity+corpse_impulse(kind,force)).limit_length(90.0)
	var lateral := Vector2.from_angle(art.death_facing).cross(force.normalized())
	corpse_spin = clampf(corpse_spin+lateral*minf(force.length()*0.008/body_mass(kind),1.4),-2.0,2.0)

static func body_mass(monster_kind: String) -> float:
	return 2.7 if monster_kind=="brute" else (1.0 if monster_kind=="predator" else 1.25)

static func corpse_impulse(monster_kind: String,force: Vector2) -> Vector2:
	return (force*0.40/body_mass(monster_kind)).limit_length(90.0)

static func corpse_drag(monster_kind: String,wet: bool) -> float:
	var dry := 205.0 if monster_kind=="brute" else 145.0
	return dry*(0.72 if wet else 1.0)

func advance_corpse(delta: float,wet: bool=false) -> void:
	if not dead or delta<=0.0:
		return
	art.update_art(delta,Vector2.ZERO,Vector2.ZERO)
	if art.fall<1.0:
		return
	var step := clampf(delta,0.0,0.05)
	if absf(corpse_spin)>0.02:
		art.corpse_turn = clampf(art.corpse_turn+corpse_spin*step,-0.40,0.40)
		corpse_spin = move_toward(corpse_spin,0.0,step*5.0)
		art.queue_redraw()
	else:
		corpse_spin = 0.0
	if corpse_velocity.length()<2.0:
		corpse_velocity = Vector2.ZERO
		return
	var motion := corpse_velocity*step
	if corpse_query==null:
		corpse_collision_shape = CircleShape2D.new()
		corpse_collision_shape.radius = body_radius(kind)
		corpse_query = PhysicsShapeQueryParameters2D.new()
		corpse_query.shape = corpse_collision_shape
		corpse_query.collision_mask = 1
		corpse_query.exclude = [get_rid()]
	var query := corpse_query
	query.transform = Transform2D(0.0,global_position+art.civilian_body_offset())
	query.motion = Vector2.ZERO
	var space := get_world_2d().direct_space_state
	if not space.intersect_shape(query,1).is_empty():
		corpse_velocity = Vector2.ZERO
		return
	query.motion = motion
	var fractions := space.cast_motion(query)
	var safe := clampf(float(fractions[0]),0.0,1.0) if fractions.size()>=2 else 0.0
	var unsafe := clampf(float(fractions[1]),safe,1.0) if fractions.size()>=2 else 0.0
	var start := query.transform.origin
	global_position += motion*safe
	if safe<0.99:
		query.motion = Vector2.ZERO
		query.transform = Transform2D(0.0,start+motion*unsafe+motion.normalized()*0.20)
		var contact := space.get_rest_info(query)
		var normal: Vector2 = contact.get("normal",Vector2.ZERO)
		corpse_velocity = corpse_contact_response(corpse_velocity,normal)
		corpse_spin = clampf(corpse_spin+corpse_velocity.cross(normal)*0.01,-2.0,2.0)
	corpse_velocity = corpse_velocity.move_toward(Vector2.ZERO,step*corpse_drag(kind,wet))
var windup := 0.0
var stagger := 0.0
var push := Vector2.ZERO
var attack_aim := Vector2.ZERO
var previous_position := Vector2.ZERO
var stuck := 0.0
var charge_left := 0.0
var impact_meter := 0.0
var horde_slot := 0
var behavior_role := "standard"
var ambient_encounter := false
var reinforcement_encounter := false
var breach_target: Object
var breach_left := 0.0
var breach_heading := Vector2.ZERO
signal breach_hit(body: Object,amount: float,force: Vector2)
var crowd_steering := Vector2.ZERO
var crowd_follow_factor := 1.0
var crowd_lane_heading := Vector2.ZERO
var crowd_support := Vector2.ZERO
var horde_coordinator: RefCounted
var recovery_heading := Vector2.ZERO
var recovery_time := 0.0
var flank_offset := Vector2.ZERO
var attack_target: Node2D
var previous_target: Node2D
signal spit(origin: Vector2,direction: Vector2,damage: float)
signal primordial_cue(at: Vector2,event: String,variant: int,heading: Vector2)
# The alternate attacks have nearly identical average pressure to the
# original brute. Keep these values independent of the visual asset.
const PRIMORDIAL_ATTACKS := [
	{"windup":0.48,"cooldown":0.95,"recovery":0.16,"range":54.0,"arc_dot":0.50,"damage_scale":0.90},
	{"windup":0.84,"cooldown":1.24,"recovery":0.25,"range":60.0,"arc_dot":0.35,"damage_scale":1.25}
]
const PREDATOR_ATTACKS := [
	{"windup":0.24,"cooldown":0.70,"recovery":0.12,"range":44.0,"arc_dot":0.50,"damage_scale":1.0},
	{"windup":0.42,"cooldown":0.84,"recovery":0.18,"range":50.0,"arc_dot":0.45,"damage_scale":1.35}
]
const PRIMORDIAL_STEP_DISTANCE := 29.0
const PREDATOR_STEP_DISTANCE := 42.0
var primordial_next_attack := 0
var primordial_attack_index := 0
var primordial_step_progress := 0.0

static func primordial_attack_profile(index: int) -> Dictionary:
	return PRIMORDIAL_ATTACKS[posmod(index,PRIMORDIAL_ATTACKS.size())].duplicate()

func is_primordial() -> bool:
	return kind=="brute" and is_instance_valid(art) and not art.boss_skin

func is_directional_fighter() -> bool:
	return is_primordial() or (kind=="predator" and is_instance_valid(art) and not art.boss_skin)

func directional_attack_profile(index: int) -> Dictionary:
	return PREDATOR_ATTACKS[posmod(index,2)].duplicate() if kind=="predator" else primordial_attack_profile(index)

func _start_primordial_attack(heading: Vector2) -> void:
	primordial_attack_index = primordial_next_attack
	primordial_next_attack = 1-primordial_next_attack
	var spec := directional_attack_profile(primordial_attack_index)
	windup = float(spec["windup"])
	attack_aim = heading.normalized() if heading.length_squared()>0.01 else Vector2.from_angle(art.facing)
	velocity = Vector2.ZERO
	art.begin_attack(windup,attack_aim,primordial_attack_index)
	art.set_primordial_warning(attack_aim,float(spec["range"]),float(spec["arc_dot"]))
	primordial_cue.emit(global_position,"windup",primordial_attack_index,attack_aim)

static func primordial_contact(diff: Vector2,heading: Vector2,variant: int) -> bool:
	var spec := primordial_attack_profile(variant)
	return diff.length()<float(spec["range"]) and (diff.length_squared()<0.01 or diff.normalized().dot(heading)>float(spec["arc_dot"]))
static func should_pursue(distance: float,stop_distance: float,visible: bool) -> bool:
	# A nearby target on the other side of a wall still needs a route.
	return not visible or distance>stop_distance

static func route_target_moved(last: Vector2,current: Vector2,age: float) -> bool:
	return last.is_finite() and age>=ROUTE_RETARGET_MIN_INTERVAL and last.distance_squared_to(current)>=ROUTE_RETARGET_DISTANCE*ROUTE_RETARGET_DISTANCE

func attack_distance() -> float:
	return 310.0 if kind=="spitter" else (185.0 if kind=="charger" else (50.0 if kind=="brute" else (42.0 if kind=="predator" else 40.0)))
# Separate projectile hurtbox from the movement/navigation collider.
const BULLET_HIT_LAYER := 16
var bullet_hurtbox: Area2D

static func body_radius(kind_id: String) -> float:
	return 19.0 if kind_id=="brute" else 15.0

static func bullet_radius(kind_id: String) -> float:
	# Apply the same accessibility rule to every enemy, including legacy
	# fixtures and future enemy variants, not just the live roster.
	return body_radius(kind_id)*2.0

func _ready() -> void:
	var spec: Dictionary = TYPES[kind]
	health = float(spec["hp"])*EliteTraits.multiplier(elite_trait,"hp")
	health_ceiling = health
	speed = float(spec["speed"])*EliteTraits.multiplier(elite_trait,"speed")
	damage = float(spec["damage"])*EliteTraits.multiplier(elite_trait,"damage")
	collision_layer = 4
	collision_mask = 1|2|4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = body_radius(kind)
	collider.shape = circle
	add_child(collider)
	bullet_hurtbox = Area2D.new()
	bullet_hurtbox.name = "BulletHurtbox"
	bullet_hurtbox.collision_layer = BULLET_HIT_LAYER
	bullet_hurtbox.collision_mask = 0
	bullet_hurtbox.monitoring = false
	bullet_hurtbox.monitorable = false
	var hurt_shape := CollisionShape2D.new()
	var hurt_circle := CircleShape2D.new()
	hurt_circle.radius = bullet_radius(kind)
	hurt_shape.shape = hurt_circle
	bullet_hurtbox.add_child(hurt_shape)
	add_child(bullet_hurtbox)
	art = Art.new()
	art.kind = InfectedRoles.visual_family(kind) if approved_role_visual else kind
	if approved_role_visual:
		art.self_modulate = InfectedRoles.tint(kind)
	if EliteTraits.DATA.has(elite_trait):
		art.elite_marker = EliteTraits.DATA[elite_trait]["color"]
	configure_actor_art()
	add_child(art)
	behavior_role = "standard" if art.boss_skin else Horde.behavior_role(kind,horde_slot,approved_role_visual)

func configure_actor_art() -> void:
	pass
func _breach_ray(heading: Vector2) -> Dictionary:
	var reach := 60.0 if kind=="brute" else 48.0
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position,global_position+heading*reach,1))

func _try_breach(diff: Vector2) -> bool:
	if not is_directional_fighter() or attack_timer>0.0 or diff.length_squared()<1.0:
		return false
	var heading := diff.normalized()
	var hit := _breach_ray(heading)
	if hit.is_empty() or not level.can_enemy_breach(hit.get("collider")):
		return false
	if is_instance_valid(horde_coordinator) and not horde_coordinator.can_commit_breach(self,hit["collider"]):
		return false
	breach_target = hit["collider"]
	breach_heading = heading
	breach_left = 0.65 if kind=="brute" else 0.36
	velocity = Vector2.ZERO
	art.begin_attack(breach_left,breach_heading,1)
	primordial_cue.emit(global_position,"windup",1,breach_heading)
	return true

# Local recovery never replaces an unreachable navigation route, crosses
# a wall, or teleports an actor. test_move also respects crowd colliders.
func _recovery_clear(heading: Vector2) -> bool:
	if heading.length_squared()<0.01:
		return false
	var endpoint := global_position+heading*28.0
	return level.spawn_cell_clear(endpoint) and not test_move(global_transform,heading*18.0) and get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position,endpoint,1)).is_empty()

func _select_recovery(forward: Vector2) -> Vector2:
	for heading in Horde.recovery_headings(forward,horde_slot):
		if _recovery_clear(heading):
			return heading
	return Vector2.ZERO

func advance(delta: float) -> void:
	if dead or not is_instance_valid(target):
		return
	attack_timer = maxf(0.0,attack_timer-delta)
	stagger = maxf(0.0,stagger-delta)
	if stagger<=0.0:
		push = Vector2.ZERO
	impact_meter = maxf(0.0,impact_meter-delta*44.0)
	if (windup>0.0 or charge_left>0.0) and not is_instance_valid(attack_target):
		windup = 0.0
		charge_left = 0.0
		art.cancel_attack()
		attack_timer = maxf(attack_timer,0.25)
	if (windup>0.0 or charge_left>0.0) and is_instance_valid(attack_target):
		target = attack_target
	if previous_target!=target:
		previous_target = target
		path.clear()
		flank_offset = Vector2.ZERO
		crowd_support = Vector2.ZERO
		recovery_time = 0.0
		recovery_heading = Vector2.ZERO
		last_route_target = Vector2.INF
		nav_timer = 0.0
	var diff: Vector2 = target.global_position-global_position
	if charge_left>0.0:
		charge_left = maxf(0.0,charge_left-delta)
		velocity = attack_aim*360.0
		move_and_slide()
		art.update_art(delta,get_real_velocity()/maxf(speed,1.0),attack_aim)
		if global_position.distance_to(target.global_position)<45.0 and _clear_attack():
			target.take_damage(damage)
			charge_left = 0.0
		if get_slide_collision_count()>0:
			charge_left = 0.0
		return
	if windup>0.0:
		windup = maxf(0.0,windup-delta)
		velocity = Vector2.ZERO
		art.update_art(delta,Vector2.ZERO,attack_aim)
		if windup<=0.0:
			if is_directional_fighter():
				var spec := directional_attack_profile(primordial_attack_index)
				art.finish_attack(float(spec["recovery"]))
				var contact := diff.length()<float(spec["range"]) and (diff.length_squared()<0.01 or diff.normalized().dot(attack_aim)>float(spec["arc_dot"])) and _clear_attack()
				if contact:
					target.take_damage(damage*float(spec["damage_scale"]))
				primordial_cue.emit(global_position,"hit" if contact else "miss",primordial_attack_index,attack_aim)
				attack_timer = float(spec["cooldown"])
				return
			art.finish_attack(0.18 if kind=="brute" else 0.12)
			if kind=="spitter":
				spit.emit(global_position,attack_aim,damage)
				attack_timer = 2.2
				return
			if kind=="charger":
				charge_left = 0.48
				attack_timer = 2.8
				return
			var range_value: float = 56.0 if kind=="brute" else 44.0
			if diff.length()<range_value and diff.normalized().dot(attack_aim)>0.35 and _clear_attack():
				target.take_damage(damage)
			attack_timer = 1.05 if kind=="brute" else 0.68
		return
	if stagger>0.0:
		velocity = push
		push = push.move_toward(Vector2.ZERO,delta*(560.0 if kind=="brute" else 400.0))
		move_and_slide()
		for contact_index in range(get_slide_collision_count()):
			var contact := get_slide_collision(contact_index)
			var normal := contact.get_normal()
			if push.dot(normal)<0.0:
				push = push.slide(normal)*0.70
		art.update_art(delta,Vector2.ZERO,diff)
		return
	if breach_left>0.0:
		breach_left = maxf(0.0,breach_left-delta)
		velocity = Vector2.ZERO
		art.update_art(delta,Vector2.ZERO,breach_heading)
		if breach_left<=0.0:
			var contact := _breach_ray(breach_heading)
			if is_instance_valid(breach_target) and contact.get("collider")==breach_target and level.can_enemy_breach(breach_target):
				breach_hit.emit(breach_target,34.0 if kind=="brute" else 12.0,breach_heading*80.0)
			breach_target = null
			art.finish_attack(0.20)
			attack_timer = 0.85 if kind=="brute" else 0.65
			nav_timer = 0.0
		return
	# Recovery is part of the committed strike, not a sliding walk pose.
	# Cooldown is already decremented above, so this adds no extra delay
	# to the configured attack cycle.
	if is_directional_fighter() and art.strike_left>0.0:
		velocity = Vector2.ZERO
		art.update_art(delta,Vector2.ZERO,attack_aim)
		return
	nav_timer -= delta
	route_age += delta
	if route_target_moved(last_route_target,target.global_position,route_age):
		nav_timer = 0.0
	if known_nav_revision!=level.nav_revision:
		known_nav_revision = level.nav_revision
		nav_timer = 0.0
		recovery_time = 0.0
		recovery_heading = Vector2.ZERO
	var visible := _clear_attack()
	if nav_timer <= 0.0:
		var destination: Vector2 = target.global_position
		last_route_target = destination
		route_age = 0.0
		path = PackedVector2Array()
		if flank_offset.length_squared()>1.0 and diff.length()>150.0:
			var flank: Vector2 = destination+flank_offset
			if level.spawn_cell_clear(flank):
				path = level.path_between(global_position,flank)
		if path.is_empty():
			path = level.path_between(global_position,destination)
		# Stable phase offsets spread path queries across frames in hordes.
		nav_timer = 0.42+float(posmod(horde_slot*37,23))*0.012
	while path.size()>0 and global_position.distance_to(path[0])<25.0:
		path.remove_at(0)
	var direction := Vector2.ZERO
	if visible and diff.length()<150.0:
		direction = diff.normalized()
	elif path.size()>0:
		direction = global_position.direction_to(path[0])
	elif visible:
		direction = diff.normalized()
	# Breakers prioritize nearby destructible cover instead of taking
	# a long detour. Other roles retain the blocked-route breach rule.
	if not visible and (path.is_empty() or stuck>0.20 or behavior_role=="breaker") and _try_breach(diff):
		return
	var following := 1.0
	if direction.dot(crowd_lane_heading)>0.7 and diff.length()>90.0:
		following = crowd_follow_factor
	var supporting := false
	recovery_time = maxf(0.0,recovery_time-delta)
	if recovery_time>0.0 and direction.length_squared()>0.01 and diff.length()>65.0 and recovery_heading.dot(direction)>0.05 and _recovery_clear(recovery_heading):
		direction = recovery_heading
		following = 0.78
		supporting = true
	else:
		recovery_time = 0.0
	if not supporting and visible and diff.length()>=72.0 and diff.length()<=150.0 and crowd_support.length_squared()>0.5 and crowd_support.dot(diff.normalized())>0.15:
		# A wall or blocked grid cell cancels the maneuver, leaving normal
		# collision-resolved pursuit intact. Do not override attack range.
		var side_point := global_position+crowd_support*48.0
		if level.spawn_cell_clear(global_position+crowd_support*24.0) and level.spawn_cell_clear(side_point) and get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position,side_point,1)).is_empty():
			direction = crowd_support
			following = 0.90
			supporting = true
	if not supporting and direction.length_squared()>0.01 and crowd_steering.length_squared()>0.01:
		# Reduce lateral jostling in queues; never steer into a solid cell.
		var lateral_weight := 0.30 if diff.length()<90.0 or following<0.72 else 0.65
		var blended := (direction+crowd_steering*lateral_weight).normalized()
		if blended.dot(direction)>0.25 and level.spawn_cell_clear(global_position+blended*36.0):
			direction = blended
	var stop_distance: float = 235.0 if kind=="spitter" and visible else (43.0 if kind=="brute" else 34.0)
	var pace := Horde.pursuit_speed_factor(behavior_role,diff.length())
	# Ranged threats back away while recharging, using the existing
	# collision-safe local motion check. Never retreat through solid cover.
	var retreating := false
	if approved_role_visual and kind=="spitter" and visible and attack_timer>0.0 and diff.length()>1.0 and diff.length()<150.0:
		var retreat := -diff.normalized()
		if _recovery_clear(retreat):
			direction = retreat
			retreating = true
			following = 1.0
			pace = 0.75
	var desired: Vector2 = direction*speed*(1.0-frost_slow)*following*pace if retreating or should_pursue(diff.length(),stop_distance,visible) else Vector2.ZERO
	if direction==Vector2.ZERO:
		velocity = Vector2.ZERO
	else:
		var acceleration := 12.0
		if is_primordial():
			acceleration = 5.5 if desired.length_squared()>velocity.length_squared() else 8.0
		velocity = velocity.move_toward(desired,delta*speed*acceleration)
	var before_move := global_position
	move_and_slide()
	var actual_motion := global_position-before_move
	if desired.length()>10.0 and actual_motion.dot(desired.normalized())<delta*desired.length()*0.12:
		stuck += delta
		var retry_after := 0.70 if following<0.72 else 0.35
		if stuck>retry_after:
			nav_timer = 0.0
			if diff.length()>65.0 and (visible or not path.is_empty()) and behavior_role!="standard":
				recovery_heading = _select_recovery(direction)
				recovery_time = 0.30 if recovery_heading.length_squared()>0.01 else 0.0
			stuck = 0.0
	else:
		stuck = 0.0
	previous_position = global_position
	if is_directional_fighter() or approved_role_visual:
		var step_distance := PREDATOR_STEP_DISTANCE if art.kind=="predator" else PRIMORDIAL_STEP_DISTANCE
		primordial_step_progress += global_position.distance_to(before_move)
		if primordial_step_progress>=step_distance:
			primordial_step_progress = fposmod(primordial_step_progress,step_distance)
			primordial_cue.emit(global_position,"step",posmod(int(art.animation_clock*4.0),4),direction)
	# Use the displacement after collision sliding/crowd steering.
	# This is the same physical movement, not the requested path vector.
	var travel_velocity := (global_position-before_move)/maxf(delta,0.0001)
	# Re-evaluate the distance and heading after collision-resolved movement.
	diff = target.global_position-global_position
	art.update_art(delta,travel_velocity/maxf(speed,1.0),diff)
	if diff.length()<attack_distance() and attack_timer<=0.0 and _clear_attack():
		if (is_directional_fighter() or approved_role_visual) and is_instance_valid(horde_coordinator) and not horde_coordinator.can_commit_attack(self,target):
			return
		windup = 0.72 if kind=="charger" else (0.55 if kind=="spitter" else (0.62 if kind=="brute" else (0.20 if kind=="runner" else 0.34)))
		attack_aim = diff.normalized()
		attack_target = target
		if is_directional_fighter():
			_start_primordial_attack(attack_aim)
		else:
			if approved_role_visual and kind in ["spitter","charger"]:
				art.set_primordial_warning(attack_aim,attack_distance(),0.94 if kind=="spitter" else 0.88)
			art.begin_attack(windup,attack_aim)
			if approved_role_visual:
				primordial_cue.emit(global_position,"windup",0,attack_aim)
# Reuse query parameters, never cache the actual collision result.
var attack_ray_query := PhysicsRayQueryParameters2D.create(Vector2.ZERO,Vector2.ZERO,1)
func _clear_attack() -> bool:
	attack_ray_query.from = global_position
	attack_ray_query.to = target.global_position
	return get_world_2d().direct_space_state.intersect_ray(attack_ray_query).is_empty()
func hit(amount: float,force: Vector2 = Vector2.ZERO) -> bool:
	if dead:
		return false
	if kind=="shielded" and force.length_squared()>0.01 and force.normalized().dot(Vector2.from_angle(art.facing)) < -0.55:
		amount *= 0.40
	health -= amount
	heal_delay = 2.5
	art.hurt = 0.12
	art.react_to_hit(force)
	impact_meter += maxf(0.0,amount)
	var resistance: float = (34.0 if kind in ["brute","bloater"] else 20.0)*EliteTraits.multiplier(elite_trait,"stagger")
	if impact_meter>=resistance:
		impact_meter = 0.0
		stagger = 0.12 if kind in ["brute","bloater"] else 0.19
		art.begin_primordial_stagger(stagger+0.12)
		push = (push*0.35+force/body_mass(kind)).limit_length(110.0 if kind in ["brute","bloater"] else 220.0)
		windup = 0.0
		charge_left = 0.0
		breach_left = 0.0
		breach_target = null
		art.cancel_attack()
		attack_timer = maxf(attack_timer,0.25)
	if health<=0.0:
		dead = true
		var direction := force.normalized() if force.length_squared()>0.01 else Vector2.from_angle(art.facing)
		var travel := minf(22.0,force.length()*0.065/body_mass(kind))
		corpse_velocity = corpse_impulse(kind,force)
		corpse_spin = clampf(Vector2.from_angle(art.facing).cross(direction)*minf(force.length()*0.008/body_mass(kind),1.4),-2.0,2.0)
		if travel>0.0:
			# Sweep the same footprint as post-death sliding, not just its center.
			var death_shape := CircleShape2D.new()
			death_shape.radius = body_radius(kind)
			var death_query := PhysicsShapeQueryParameters2D.new()
			death_query.shape = death_shape
			death_query.transform = Transform2D(0.0,global_position)
			death_query.collision_mask = 1
			death_query.exclude = [get_rid()]
			var space := get_world_2d().direct_space_state
			if not space.intersect_shape(death_query,1).is_empty():
				travel = 0.0
			else:
				death_query.motion = direction*travel
				var fractions := space.cast_motion(death_query)
				travel *= clampf(float(fractions[0]),0.0,1.0) if fractions.size()>=2 else 0.0
		art.begin_death(force,travel)
		collision_layer = 0
		collision_mask = 0
		if is_instance_valid(bullet_hurtbox):
			bullet_hurtbox.set_deferred("collision_layer",0)
		return true
	return false
