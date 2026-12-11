extends Node2D
class_name LabChunkStream

# Only background chunks are streamed in this first migration. Props and
# navigation remain persistent; no geometry or enemies disappear on a crossing.
const PREFETCH := 300.0
const RETAIN := 460.0
const MAX_PENDING := 2
var entries: Array[Dictionary] = []
var resident: Dictionary = {}
var pending: Dictionary = {}
var wanted: Dictionary = {}
var failed: Dictionary = {}
var stall_frames := 0
var peak_resident := 0
var load_count := 0
var release_count := 0
static var orphaned: Dictionary = {}

static func rect(entry: Dictionary) -> Rect2:
	var a: Array = entry["rect"]
	return Rect2(float(a[0]),float(a[1]),float(a[2]),float(a[3]))

static func initial_paths(chunks: Array, center: Vector2, size: Vector2) -> Array[String]:
	var result: Array[String] = []
	var area := Rect2(center-size*0.5,size).grow(PREFETCH)
	for entry in chunks:
		if area.intersects(rect(entry)):
			result.append(str(entry["path"]))
	return result

func configure(chunks: Array,center: Vector2,size: Vector2) -> void:
	entries.assign(chunks)
	var initial := initial_paths(chunks,center,size)
	for entry in entries:
		var path := str(entry["path"])
		if initial.has(path):
			var texture := load(path) as Texture2D
			assert(texture!=null,"Missing initial map chunk "+path)
			_install(entry,texture)

func _install(entry: Dictionary,texture: Texture2D) -> void:
	var path := str(entry["path"])
	if resident.has(path):
		return
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = rect(entry).position
	sprite.texture = texture
	add_child(sprite)
	resident[path] = sprite
	load_count += 1
	peak_resident = maxi(peak_resident,resident.size())

func update_view(center: Vector2,size: Vector2) -> void:
	var visible_area := Rect2(center-size*0.5,size)
	var request_area := visible_area.grow(PREFETCH)
	var retain_area := visible_area.grow(RETAIN)
	wanted.clear()
	for path in failed.keys():
		if Time.get_ticks_msec()>=int(failed[path]):
			failed.erase(path)
	var candidates: Array[Dictionary] = []
	for entry in entries:
		var path := str(entry["path"])
		if request_area.intersects(rect(entry)):
			wanted[path] = true
			if not resident.has(path) and not pending.has(path) and not failed.has(path):
				candidates.append(entry)
		elif resident.has(path) and not retain_area.intersects(rect(entry)):
			var sprite: Sprite2D = resident[path]
			resident.erase(path)
			sprite.queue_free()
			release_count += 1
	for path in pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var entry: Dictionary = pending[path]
		pending.erase(path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var texture := ResourceLoader.load_threaded_get(path) as Texture2D
			if texture!=null and wanted.has(path):
				_install(entry,texture)
			elif texture==null:
				failed[path] = Time.get_ticks_msec()+1500
		else:
			failed[path] = Time.get_ticks_msec()+1500
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var a_visible := visible_area.intersects(rect(a))
		var b_visible := visible_area.intersects(rect(b))
		if a_visible!=b_visible:
			return a_visible
		return rect(a).get_center().distance_squared_to(center)<rect(b).get_center().distance_squared_to(center)
	)
	for entry in candidates:
		if pending.size()>=MAX_PENDING:
			break
		var path := str(entry["path"])
		if ResourceLoader.load_threaded_request(path,"Texture2D",false)==OK:
			pending[path] = entry
		else:
			failed[path] = Time.get_ticks_msec()+1500

func view_ready(center: Vector2,size: Vector2) -> bool:
	var area := Rect2(center-size*0.5,size)
	for entry in entries:
		if area.intersects(rect(entry)) and not resident.has(str(entry["path"])):
			return false
	return true

func _exit_tree() -> void:
	for path in pending:
		orphaned[path] = true

static func drain_orphans() -> void:
	for path in orphaned.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var discarded: Resource = ResourceLoader.load_threaded_get(path)
			discarded = null
		orphaned.erase(path)
