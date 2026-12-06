extends RefCounted
# Bounded group steering. Decisions are refreshed at 8 Hz, not per actor
# per physics frame; the actual movement and collision remain local.
const UPDATE_INTERVAL := 0.125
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
	if kind not in ["runner","walker"] or from.distance_to(to)<150.0:
		return Vector2.ZERO
	var forward := from.direction_to(to)
	var side := -1.0 if slot%2==0 else 1.0
	var radius := 105.0 if kind=="runner" else 56.0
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
	for enemy in active:
		var neighbors: Array[Vector2] = []
		for other in active:
			if other!=enemy and enemy.global_position.distance_squared_to(other.global_position)<PERSONAL_SPACE*PERSONAL_SPACE:
				neighbors.append(other.global_position)
		enemy.crowd_steering = separation(enemy.global_position,neighbors,enemy.horde_slot)
		if is_instance_valid(enemy.target):
			enemy.flank_offset = approach_offset(enemy.kind,enemy.horde_slot,enemy.global_position,enemy.target.global_position)
		else:
			enemy.flank_offset = Vector2.ZERO
