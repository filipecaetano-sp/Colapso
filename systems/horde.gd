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
	for enemy in active:
		var neighbors: Array[Vector2] = []
		var center := spatial_cell(enemy.global_position)
		for dy in range(-1,2):
			for dx in range(-1,2):
				for other in buckets.get(center+Vector2i(dx,dy),[]):
					if other!=enemy and enemy.global_position.distance_squared_to(other.global_position)<PERSONAL_SPACE*PERSONAL_SPACE:
						neighbors.append(other.global_position)
		enemy.crowd_steering = separation(enemy.global_position,neighbors,enemy.horde_slot)
		if is_instance_valid(enemy.target):
			enemy.flank_offset = approach_offset(enemy.kind,enemy.horde_slot,enemy.global_position,enemy.target.global_position)
		else:
			enemy.flank_offset = Vector2.ZERO
