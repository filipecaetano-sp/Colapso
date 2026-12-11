extends RefCounted
class_name HordeSpatial

# Snapshot positions before movement; every actor sees the same neighborhood.
# 64px buckets exceed the largest supported separation radius (52.4px).
const CELL := 64.0
const DIRECT_LIMIT := 12
var positions: Array[Vector2] = []
var radii: Array[float] = []
var buckets: Dictionary = {}
var comparisons := 0

static func cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/CELL),floori(point.y/CELL))

func rebuild(points: Array[Vector2], body_radii: Array[float]) -> void:
	assert(points.size()==body_radii.size())
	positions = points
	radii = body_radii
	buckets.clear()
	comparisons = 0
	if points.size()<=DIRECT_LIMIT:
		return
	for index in range(points.size()):
		if radii[index]<=0.0:
			continue
		var key := cell(points[index])
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(index)

func contribution(index: int, other: int) -> Vector2:
	if index==other or radii[other]<=0.0:
		return Vector2.ZERO
	comparisons += 1
	var offset := positions[index]-positions[other]
	var distance_squared := offset.length_squared()
	var clearance := radii[index]+radii[other]+14.0
	if distance_squared<=0.0001 or distance_squared>=clearance*clearance:
		return Vector2.ZERO
	var distance := sqrt(distance_squared)
	return offset/distance*(1.0-distance/clearance)

func separation(index: int) -> Vector2:
	if radii[index]<=0.0:
		return Vector2.ZERO
	var result := Vector2.ZERO
	if positions.size()<=DIRECT_LIMIT:
		for other in range(positions.size()):
			result += contribution(index,other)
	else:
		var origin := cell(positions[index])
		for y in range(-1,2):
			for x in range(-1,2):
				var key := origin+Vector2i(x,y)
				if not buckets.has(key):
					continue
				var members: Array = buckets[key]
				for other in members:
					result += contribution(index,int(other))
	return result.limit_length(1.0)
