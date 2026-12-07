extends RefCounted
# Original non-orthogonal footprints in normalized local coordinates.
const SHAPES := [
[Vector2(0.13,0),Vector2(0.87,0),Vector2(1,0.26),Vector2(1,0.74),Vector2(0.87,1),Vector2(0.13,1),Vector2(0,0.74),Vector2(0,0.26)],
[Vector2(0.2,0),Vector2(0.8,0),Vector2(1,0.45),Vector2(1,1),Vector2(0,1),Vector2(0,0.45)],
[Vector2(0,0),Vector2(0.74,0),Vector2(1,0.35),Vector2(1,0.8),Vector2(0.84,1),Vector2(0.18,1),Vector2(0,0.64)],
[Vector2(0.23,0),Vector2(0.77,0),Vector2(1,0.3),Vector2(1,0.7),Vector2(0.77,1),Vector2(0.23,1),Vector2(0,0.7),Vector2(0,0.3)]
]
const NAMES := ["Terminal octogonal","Central de turbinas","Pavilhão de triagem","Câmara de contenção"]
static func footprint(bounds: Rect2,stage: int) -> PackedVector2Array:
	var vertices := PackedVector2Array()
	for point in SHAPES[clampi(stage,0,3)]:
		vertices.append(bounds.position+Vector2(point)*bounds.size)
	return vertices
static func wall_segments(vertices: PackedVector2Array,bounds: Rect2) -> Array:
	var segments: Array = []
	for i in range(vertices.size()):
		var a := vertices[i]
		var b := vertices[(i+1)%vertices.size()]
		if is_equal_approx(a.y,bounds.end.y) and is_equal_approx(b.y,bounds.end.y):
			var direction := a.direction_to(b)
			var gap := minf(180.0,a.distance_to(b)-24.0)
			var center := (a+b)*0.5
			segments.append([a,center-direction*gap*0.5])
			segments.append([center+direction*gap*0.5,b])
		else:
			segments.append([a,b])
	return segments
