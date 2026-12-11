extends Node
class_name LabPropStream

# Static collision bodies are persistent, including when textures are absent.
# A texture may be shared by many props; issue only one request per resource.
const PREFETCH := 320.0
const RETAIN := 480.0
const MAX_PENDING := 2
const ATTACH_BUDGET := 8
var props: Array[RoomProp] = []
var pending: Dictionary = {}
var failed: Dictionary = {}
var resident_count := 0
var peak_resident := 0
var load_count := 0
var release_count := 0

static func streamable(entry: Dictionary) -> bool:
	return str(entry.get("kind",""))=="static" and entry.has("image_size") and str(entry.get("name","")) not in ["Sealed service door","Generator control console","Evidence terminal"]

static func bounds(entry: Dictionary) -> Rect2:
	var origin: Array = entry["crop_origin"]
	var size: Array = entry["image_size"]
	return Rect2(float(origin[0]),float(origin[1]),float(size[0]),float(size[1]))

static func initial_needed(entry: Dictionary,center: Vector2,size: Vector2) -> bool:
	return not streamable(entry) or Rect2(center-size*0.5,size).grow(PREFETCH).intersects(bounds(entry))

func register(prop: RoomProp) -> void:
	props.append(prop)
	if prop.art.texture!=null:
		resident_count += 1
		load_count += 1
		peak_resident = maxi(peak_resident,resident_count)

func view_ready(center: Vector2,size: Vector2) -> bool:
	var area := Rect2(center-size*0.5,size)
	for prop in props:
		if area.intersects(prop.art_bounds) and prop.art.texture==null:
			return false
	return true

func update_view(center: Vector2,size: Vector2) -> void:
	var visible_area := Rect2(center-size*0.5,size)
	var request_area := visible_area.grow(PREFETCH)
	var retain_area := visible_area.grow(RETAIN)
	var needed: Array[RoomProp] = []
	var wanted: Dictionary = {}
	var available: Dictionary = {}
	for prop in props:
		if prop.art.texture!=null:
			available[prop.art_path] = prop.art.texture
			if not retain_area.intersects(prop.art_bounds):
				prop.art.texture = null
				resident_count -= 1
				release_count += 1
		if request_area.intersects(prop.art_bounds) and prop.art.texture==null:
			needed.append(prop)
			wanted[prop.art_path] = true
	for path in pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		pending.erase(path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var texture := ResourceLoader.load_threaded_get(path) as Texture2D
			if texture!=null and wanted.has(path):
				available[path] = texture
			elif texture==null:
				failed[path] = Time.get_ticks_msec()+1500
		else:
			failed[path] = Time.get_ticks_msec()+1500
	for path in failed.keys():
		if Time.get_ticks_msec()>=int(failed[path]):
			failed.erase(path)
	needed.sort_custom(func(a: RoomProp,b: RoomProp) -> bool:
		var av := visible_area.intersects(a.art_bounds)
		var bv := visible_area.intersects(b.art_bounds)
		if av!=bv:
			return av
		return a.art_bounds.get_center().distance_squared_to(center)<b.art_bounds.get_center().distance_squared_to(center)
	)
	var budget := ATTACH_BUDGET
	for prop in needed:
		var path := prop.art_path
		if available.has(path):
			if budget>0:
				prop.art.texture = available[path] as Texture2D
				resident_count += 1
				load_count += 1
				budget -= 1
		elif pending.size()<MAX_PENDING and not pending.has(path) and not failed.has(path) and not LabChunkStream.orphaned.has(path):
			if ResourceLoader.load_threaded_request(path,"Texture2D",false)==OK:
				pending[path] = true
			else:
				failed[path] = Time.get_ticks_msec()+1500
	peak_resident = maxi(peak_resident,resident_count)

func _exit_tree() -> void:
	for path in pending:
		LabChunkStream.orphaned[path] = true
