extends RefCounted
class_name LabNavigation

const CELL := 24.0
const CLEARANCE := 18.0
var clearance := CLEARANCE
var grid := AStarGrid2D.new()

func rebuild(size: Vector2, obstacles: Array[Rect2],margin: float = CLEARANCE) -> void:
	clearance = margin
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
	var a := nearest(origin)
	var b := nearest(destination)
	if a.x<0 or b.x<0:
		return PackedVector2Array()
	return grid.get_point_path(a,b)

func spawn_candidates(origin: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for radius in [336.0,240.0,432.0,192.0]:
		for i in range(16):
			var id := nearest(origin+Vector2.from_angle(TAU*i/16.0)*float(radius))
			if id.x<0:
				continue
			var point := grid.get_point_position(id)
			if point.distance_to(origin)<145.0 or result.has(point):
				continue
			if not route(point,origin).is_empty():
				result.append(point)
	return result
