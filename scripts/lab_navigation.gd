extends RefCounted
class_name LabNavigation

const CELL := 24.0
const CLEARANCE := 18.0
var clearance := CLEARANCE
var grid := AStarGrid2D.new()
var previous_size := Vector2.ZERO
var previous_obstacles: Array[Rect2] = []
var revision := 0
var route_queries := 0
var reachable_origin := Vector2i(-1,-1)
var reachable := PackedByteArray()
var flood_runs := 0

func rebuild(size: Vector2, obstacles: Array[Rect2],margin: float = CLEARANCE) -> void:
	if revision>0 and previous_size==size and previous_obstacles==obstacles and clearance==margin:
		return
	previous_size = size
	previous_obstacles = obstacles.duplicate()
	clearance = margin
	revision += 1
	reachable_origin = Vector2i(-1,-1)
	reachable = PackedByteArray()
	grid.region = Rect2i(Vector2i.ZERO,Vector2i(floori(size.x/CELL),floori(size.y/CELL)))
	grid.cell_size = Vector2.ONE*CELL
	grid.offset = Vector2.ONE*CELL*0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for obstacle in obstacles:
		var expanded := obstacle.grow(clearance)
		var lo := Vector2i(floori(expanded.position.x/CELL),floori(expanded.position.y/CELL))
		var hi := Vector2i(floori(expanded.end.x/CELL),floori(expanded.end.y/CELL))
		for y in range(maxi(0,lo.y),mini(grid.region.end.y,hi.y+1)):
			for x in range(maxi(0,lo.x),mini(grid.region.end.x,hi.x+1)):
				var id := Vector2i(x,y)
				if expanded.has_point(grid.get_point_position(id)):
					grid.set_point_solid(id,true)

func nearest(point: Vector2) -> Vector2i:
	var center := Vector2i(floori(point.x/CELL),floori(point.y/CELL))
	# The containing cell is always the closest center when it is traversable.
	if grid.region.has_point(center) and not grid.is_point_solid(center):
		return center
	var best := Vector2i(-1,-1)
	var distance := INF
	for y in range(center.y-3,center.y+4):
		for x in range(center.x-3,center.x+4):
			var id := Vector2i(x,y)
			if not grid.region.has_point(id) or grid.is_point_solid(id):
				continue
			var d := point.distance_squared_to(grid.get_point_position(id))
			if d<distance:
				distance = d
				best = id
	return best

func route(origin: Vector2,destination: Vector2) -> PackedVector2Array:
	route_queries += 1
	var a := nearest(origin)
	var b := nearest(destination)
	if a.x<0 or b.x<0:
		return PackedVector2Array()
	return grid.get_point_path(a,b)

# Cardinal connectivity is equivalent to the configured no-corner-cut diagonal
# connectivity. One flood replaces dozens of A* searches when planning spawns.
func _cell_index(id: Vector2i) -> int:
	return id.y*grid.region.size.x+id.x

func _prepare_reachable(origin: Vector2i) -> void:
	# Every cell in the same connected component has the same reachable set.
	if not reachable.is_empty() and grid.region.has_point(origin) and reachable[_cell_index(origin)]!=0:
		return
	reachable_origin = origin
	flood_runs += 1
	reachable.resize(grid.region.size.x*grid.region.size.y)
	reachable.fill(0)
	if not grid.region.has_point(origin) or grid.is_point_solid(origin):
		return
	var queue: Array[Vector2i] = [origin]
	reachable[_cell_index(origin)] = 1
	var cursor := 0
	while cursor<queue.size():
		var current := queue[cursor]
		cursor += 1
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var neighbor: Vector2i = current+offset
			if not grid.region.has_point(neighbor) or grid.is_point_solid(neighbor):
				continue
			var index := _cell_index(neighbor)
			if reachable[index]==0:
				reachable[index] = 1
				queue.append(neighbor)

func reachable_portals(origin: Vector2,portals: Array[Dictionary]) -> PackedVector2Array:
	var result := PackedVector2Array()
	var origin_cell := nearest(origin)
	if origin_cell.x<0:
		return result
	_prepare_reachable(origin_cell)
	for portal in portals:
		var raw: Array = portal["point"]
		var point := Vector2(float(raw[0]),float(raw[1]))
		var cell := Vector2i(floori(point.x/CELL),floori(point.y/CELL))
		if grid.region.has_point(cell) and not grid.is_point_solid(cell) and reachable[_cell_index(cell)]!=0:
			result.append(point)
	return result

func spawn_candidates(origin: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var origin_cell := nearest(origin)
	if origin_cell.x<0:
		return result
	_prepare_reachable(origin_cell)
	for radius in [336.0,240.0,432.0,192.0]:
		for i in range(16):
			var id := nearest(origin+Vector2.from_angle(TAU*i/16.0)*float(radius))
			if id.x<0:
				continue
			var point := grid.get_point_position(id)
			if point.distance_to(origin)<145.0 or result.has(point):
				continue
			if reachable[_cell_index(id)]!=0:
				result.append(point)
	return result
