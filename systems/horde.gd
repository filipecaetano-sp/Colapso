extends RefCounted
# Bounded group steering. Decisions are refreshed at 8 Hz, not per actor
# per physics frame; the actual movement and collision remain local.
const MAX_ACTIVE := 64
const MAX_WAVE := 180
const UPDATE_INTERVAL := 0.125
const SPAWN_SPACING := 48.0
const MIN_SPAWN_DISTANCE := 240.0
const MAX_SPAWN_DISTANCE := 1150.0
const CELL_SIZE := 64.0
const AMBUSH_ZONE_SIZE := 420.0
const AMBUSH_WALK_DISTANCE := 180.0
const AMBUSH_COOLDOWN := 7.0
const AMBUSH_MAX_ACTIVE := 10
const MAX_COMMITTED_ATTACKS := 6
const MAX_ATTACKS_PER_SECTOR := 2
const MAX_BREACHERS := 2
const SURGE_MAX_PACK := 10
var combat_roster: Array = []

# Reservations are read from live windups, not persistent tokens. Death,
# interruption and retargeting cannot leak a reservation.
func can_commit_attack(actor, victim: Node2D) -> bool:
	if not is_instance_valid(victim):
		return false
	var sector := spawn_octant(victim.global_position,actor.global_position)
	var total := 0
	var same_sector := 0
	for other in combat_roster:
		if other==actor or not is_instance_valid(other) or other.dead or other.behavior_role=="standard" or other.windup<=0.0 or other.attack_target!=victim:
			continue
		total += 1
		if spawn_octant(victim.global_position,other.global_position)==sector:
			same_sector += 1
	return total<MAX_COMMITTED_ATTACKS and same_sector<MAX_ATTACKS_PER_SECTOR

func can_commit_breach(actor,body: Object) -> bool:
	if not is_instance_valid(body):
		return false
	var total := 0
	for other in combat_roster:
		if other!=actor and is_instance_valid(other) and not other.dead and other.breach_left>0.0 and other.breach_target==body:
			total += 1
	return total<MAX_BREACHERS

static func recovery_headings(forward: Vector2,slot: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if forward.length_squared()<0.01:
		return result
	var side := -1.0 if posmod(slot,2)==0 else 1.0
	for angle in [0.65,1.15,1.45]:
		result.append(forward.normalized().rotated(float(angle)*side))
		result.append(forward.normalized().rotated(-float(angle)*side))
	return result

static func surge_pack_size(intensity: int,remaining_count: int,active_count: int,pressure: float) -> int:
	var base := pack_size(intensity,remaining_count,active_count)
	if intensity>=3 and pressure>=1.12 and active_count<32:
		return maxi(0,mini(SURGE_MAX_PACK,mini(base+2,mini(remaining_count,MAX_ACTIVE-active_count))))
	return base

static func entry_crowd_cost(count: int,adjacent: int) -> float:
	return float(maxi(0,count))*24.0+float(maxi(0,adjacent))*8.0
var exploration_distance := 0.0
var exploration_cooldown := 0.0
var visited_ambush_zones := {}
var live_pressure := 1.0
var pacing_phase := "sustained"

# Cadence only: no hidden damage, health or quota changes. Smooth changes
# so one hit or reload cannot instantly accelerate/decelerate the horde.
func advance_pacing(delta: float,health: float,nearby: int,ammo_fraction: float) -> void:
	var desired := combat_pressure(health,nearby)
	if ammo_fraction<0.20:
		desired -= 0.14
	desired = clampf(desired,0.78,1.25)
	live_pressure = move_toward(live_pressure,desired,maxf(delta,0.0)*0.10)
	pacing_phase = "recovery" if live_pressure<0.91 else ("assault" if live_pressure>1.12 else "sustained")

func effective_pressure(wave_pressure: float=1.0) -> float:
	return clampf(live_pressure*wave_pressure,0.78,1.30)

static func behavior_role(kind: String,slot: int,expanded: bool=false) -> String:
	if kind=="predator":
		match posmod(slot,8):
			0,4: return "pursuer"
			1,5: return "flank_left"
			2,6: return "flank_right"
			3: return "interceptor"
			7: return "stalker"
	if kind=="brute":
		return "breaker" if posmod(slot,2)==0 else "juggernaut"
	if expanded:
		match kind:
			"runner": return "interceptor" if posmod(slot,2)==0 else "flank_left"
			"spitter": return "ranged"
			"charger": return "charger"
			"shielded": return "vanguard"
			"bloater": return "hazard"
			"regenerator": return "stalker"
			"frostguard": return "juggernaut"
	return "standard"

static func behavior_offset(role: String,kind: String,slot: int,at: Vector2,destination: Vector2,target_velocity: Vector2) -> Vector2:
	if at.distance_to(destination)<150.0:
		return Vector2.ZERO
	if role=="interceptor":
		return (target_velocity*0.55).limit_length(110.0)
	if role=="stalker":
		return approach_offset("walker" if kind=="regenerator" else kind,slot,at,destination)*0.60
	if role=="ranged":
		return (at-destination).normalized().orthogonal()*(80.0 if posmod(slot,2)==0 else -80.0)
	if role=="vanguard" or role=="charger" or role=="hazard":
		return Vector2.ZERO
	return approach_offset(kind,slot,at,destination)

static func pursuit_speed_factor(role: String,distance: float) -> float:
	# Stalkers approach more cautiously before joining close combat.
	return 0.84 if role=="stalker" and distance>180.0 else 1.0

static func reinforcement_size(phase: int) -> int:
	return 3 if phase==2 else (5 if phase==3 else 0)

func advance_exploration(delta: float,travel: float) -> void:
	exploration_cooldown = maxf(0.0,exploration_cooldown-delta)
	exploration_distance = minf(AMBUSH_WALK_DISTANCE,exploration_distance+maxf(0.0,travel))

func ambush_ready(zone: String,travel: float,active_count: int,spawned: int,stage: int) -> bool:
	var triggered := travel>0.25 and exploration_distance>=AMBUSH_WALK_DISTANCE
	return triggered and exploration_cooldown<=0.0 and not visited_ambush_zones.has(zone) and active_count<AMBUSH_MAX_ACTIVE and spawned<ambush_budget(stage)

static func ambush_budget(stage: int) -> int:
	return 24+clampi(stage,0,3)*4

static func ambush_pack_size(stage: int,spawned: int,active_count: int) -> int:
	return maxi(0,mini(3+clampi(stage,0,2),mini(ambush_budget(stage)-spawned,AMBUSH_MAX_ACTIVE-active_count)))

func commit_ambush(zone: String) -> void:
	visited_ambush_zones[zone] = true
	exploration_cooldown = AMBUSH_COOLDOWN
	exploration_distance = 0.0

static func combat_pressure(health_fraction: float,nearby_count: int) -> float:
	# Adjust cadence only. Encounter quota, attack damage and rewards are
	# unchanged. Avoid sudden punishment for already being surrounded.
	return clampf(1.08+clampf(health_fraction,0.0,1.0)*0.17-float(maxi(0,nearby_count-4))*0.025-(0.18 if health_fraction<0.35 else 0.0),0.78,1.25)

# Original tuning, independent from the reference game's implementation.
static func pack_size(intensity: int,remaining_count: int,active_count: int) -> int:
	return maxi(0,mini(clampi(4+intensity,4,8),mini(remaining_count,MAX_ACTIVE-active_count)))

static func pack_interval(intensity: int,pressure: float,active_count: int) -> float:
	# Larger groups have a breathing interval once a large crowd exists.
	var crowd := clampf(float(active_count)/MAX_ACTIVE,0.0,1.0)
	return clampf((0.75-0.055*clampi(intensity,0,8)+crowd*0.7)/clampf(pressure,0.78,1.3),0.25,1.6)

static func spawn_octant(origin: Vector2,point: Vector2) -> int:
	return posmod(roundi((point-origin).angle()/(PI/4.0)),8)

static func spatial_cell(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x/CELL_SIZE),floori(at.y/CELL_SIZE))
const PERSONAL_SPACE := 64.0
const MAX_SEPARATION := 0.85
const FOLLOW_MIN := 0.32
const FOLLOW_GAP := 58.0

# Only actors directly ahead in the same travel lane reduce forward speed.
# Side-by-side actors keep their speed; the physics collider remains authoritative.
static func following_factor(at: Vector2,heading: Vector2,nearby: Array[Vector2]) -> float:
	if heading.length_squared()<0.01:
		return 1.0
	var forward := heading.normalized()
	var factor := 1.0
	for other in nearby:
		var diff := other-at
		var ahead := diff.dot(forward)
		if ahead<=0.0 or ahead>=FOLLOW_GAP or absf(diff.dot(forward.orthogonal()))>=25.0:
			continue
		factor = minf(factor,lerpf(FOLLOW_MIN,1.0,clampf((ahead-24.0)/(FOLLOW_GAP-24.0),0.0,1.0)))
	return factor

# Close support is only used in open sight, outside striking distance.
# Choose the less occupied side; a stable slot breaks symmetric ties.
static func close_support_direction(at: Vector2,destination: Vector2,nearby: Array[Vector2],slot: int) -> Vector2:
	var distance := at.distance_to(destination)
	if distance<72.0 or distance>150.0:
		return Vector2.ZERO
	var forward := at.direction_to(destination)
	if following_factor(at,forward,nearby)>=0.72:
		return Vector2.ZERO
	var lateral := forward.orthogonal()
	var left_cost := 0.0
	var right_cost := 0.0
	for other in nearby:
		var diff := other-at
		var ahead := diff.dot(forward)
		if ahead < -20.0 or ahead>64.0:
			continue
		var side := diff.dot(lateral)
		var weight := clampf(1.0-diff.length()/PERSONAL_SPACE,0.0,1.0)
		if side < -8.0:
			left_cost += weight
		elif side>8.0:
			right_cost += weight
	var choice := -1.0 if posmod(slot,2)==0 else 1.0
	if absf(left_cost-right_cost)>0.08:
		choice = -1.0 if left_cost<right_cost else 1.0
	return (forward*0.42+lateral*choice*0.90).normalized()

static func lane_heading(at: Vector2,route: PackedVector2Array,destination: Vector2) -> Vector2:
	for point in route:
		if at.distance_squared_to(point)>25.0*25.0:
			return at.direction_to(point)
	return at.direction_to(destination)
var remaining := 0.0
var last_count := -1

static func separation(at: Vector2,nearby: Array[Vector2],identity: int=0) -> Vector2:
	var result := Vector2.ZERO
	for other in nearby:
		var diff := at-other
		var distance := diff.length()
		if distance>=PERSONAL_SPACE:
			continue
		if distance<0.01:
			diff = Vector2.from_angle(float(identity%8)*TAU/8.0)
		result += diff.normalized()*(1.0-distance/PERSONAL_SPACE)
	return result.limit_length(MAX_SEPARATION)

static func approach_offset(kind: String,slot: int,from: Vector2,to: Vector2) -> Vector2:
	if kind not in ["predator","runner","walker"] or from.distance_to(to)<150.0:
		return Vector2.ZERO
	var forward := from.direction_to(to)
	var side := -1.0 if slot%2==0 else 1.0
	# One quarter of Predators pursue directly, others converge from
	# alternating sides. Stable slots avoid switching sides every tick.
	if kind=="predator" and slot%4==0:
		return Vector2.ZERO
	var radius := 105.0 if kind in ["runner","predator"] else 56.0
	if kind=="predator":
		side = -1.0 if slot%4==1 else 1.0
	return forward.orthogonal()*side*radius

func refresh(delta: float,enemies: Array) -> void:
	combat_roster = enemies
	remaining -= delta
	if remaining>0.0 and last_count==enemies.size():
		return
	remaining = UPDATE_INTERVAL
	last_count = enemies.size()
	var active: Array = []
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead:
			active.append(enemy)
	var buckets := {}
	for enemy in active:
		var key := spatial_cell(enemy.global_position)
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(enemy)
	var neighbors: Array[Vector2] = []
	for enemy in active:
		neighbors.clear()
		var enemy_at: Vector2 = enemy.global_position
		var center := spatial_cell(enemy_at)
		for dy in range(-1,2):
			for dx in range(-1,2):
				var key := center+Vector2i(dx,dy)
				if not buckets.has(key):
					continue
				for other in buckets[key]:
					if other==enemy:
						continue
					var other_at: Vector2 = other.global_position
					if enemy_at.distance_squared_to(other_at)<PERSONAL_SPACE*PERSONAL_SPACE:
						neighbors.append(other_at)
		enemy.crowd_steering = separation(enemy_at,neighbors,enemy.horde_slot)
		enemy.crowd_follow_factor = 1.0
		enemy.crowd_lane_heading = Vector2.ZERO
		enemy.crowd_support = Vector2.ZERO
		if is_instance_valid(enemy.target):
			var destination: Vector2 = enemy.target.global_position
			var heading := lane_heading(enemy_at,enemy.path,destination)
			enemy.crowd_lane_heading = heading
			enemy.crowd_follow_factor = following_factor(enemy_at,heading,neighbors)
			if enemy.kind in ["predator","runner","regenerator"] and enemy.behavior_role!="standard":
				enemy.crowd_support = close_support_direction(enemy_at,destination,neighbors,enemy.horde_slot)
			# Packed followers use their leader's route direction rather
			# than repeatedly selecting competing lateral goals.
			var target_velocity := Vector2.ZERO
			if enemy.target is CharacterBody2D:
				target_velocity = enemy.target.velocity
			enemy.flank_offset = behavior_offset(enemy.behavior_role,enemy.kind,enemy.horde_slot,enemy.global_position,destination,target_velocity) if enemy.crowd_follow_factor>0.72 else Vector2.ZERO
		else:
			enemy.flank_offset = Vector2.ZERO
