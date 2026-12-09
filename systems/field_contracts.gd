extends Node2D
# Optional run objectives; never consume the main mission's counters.
const IDS := ["supply","relay","containment"]
const DATA := {
	"supply":{"name":"Suprimentos abandonados","duration":3.0,"cash":25,"grade":-1,"ammo":2,"grenades":1,"pressure":0,"color":Color("#8fd3a8")},
	"relay":{"name":"Sinal de inteligência","duration":8.0,"cash":35,"grade":1,"pressure":2,"color":Color("#8fcbe7")},
	"containment":{"name":"Estação de contenção","duration":12.0,"cash":50,"grade":2,"pressure":3,"color":Color("#e5b873")},
	"medical":{"name":"Estação médica de emergência","duration":6.0,"cash":20,"grade":-1,"heal":22.0,"pressure":1,"color":Color("#8fd3a8")},
	"cargo":{"name":"Inspeção de carga apreendida","duration":10.0,"cash":40,"grade":2,"ammo":1,"pressure":2,"color":Color("#d6bc8a")},
	"signal":{"name":"Restabelecer sinal ferroviário","duration":14.0,"cash":60,"grade":2,"pressure":3,"color":Color("#8fcbe7")}
}
const START_RADIUS := 64.0
const HOLD_RADIUS := 90.0
const MAX_ROUTE_PROBES := 32
const ART = preload("res://assets/art/field_contract.svg")
var entries: Array[Dictionary] = []
var active := -1
var remaining := 0.0
var completed_count := 0
var draw_tick := 0.0

static func catalog(chapter: int) -> Array:
	if chapter==5:
		return ["supply","cargo","containment"]
	if chapter==6:
		return ["medical","relay","signal"]
	return IDS.duplicate()

func configure(world,seed_value: int,chapter: int=-1) -> void:
	entries.clear()
	active = -1
	remaining = 0.0
	completed_count = 0
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var candidates: Array[Vector2] = []
	candidates.assign(world.world_spawn_points)
	var forbidden: Array[Vector2] = []
	forbidden.assign(world.world_sites)
	forbidden.append(world.world_entry)
	forbidden.append(world.world_exit)
	for cache in world.weapon_caches:
		forbidden.append(cache["at"])
	var probes := 0
	for id in catalog(chapter):
		while not candidates.is_empty() and probes<MAX_ROUTE_PROBES:
			var index := random.randi_range(0,candidates.size()-1)
			var at: Vector2 = candidates[index]
			candidates.remove_at(index)
			var clear := true
			for point in forbidden:
				if at.distance_squared_to(point)<230.0*230.0:
					clear = false
					break
			if not clear:
				continue
			for offset in [Vector2.ZERO,Vector2(24,0),Vector2(-24,0),Vector2(0,24),Vector2(0,-24)]:
				if not world.spawn_cell_clear(at+offset):
					clear = false
					break
			if not clear:
				continue
			probes += 1
			if world.path_between(world.world_entry,at).is_empty():
				continue
			entries.append({"id":id,"at":at,"done":false})
			forbidden.append(at)
			break
	queue_redraw()

func nearest(at: Vector2,radius: float=START_RADIUS) -> int:
	var best := -1
	var distance := radius*radius
	for i in range(entries.size()):
		if bool(entries[i]["done"]):
			continue
		var point: Vector2 = entries[i]["at"]
		var next := point.distance_squared_to(at)
		if next<=distance:
			distance = next
			best = i
	return best

func begin(index: int) -> bool:
	if active>=0 or index<0 or index>=entries.size() or bool(entries[index]["done"]):
		return false
	active = index
	remaining = float(DATA[entries[index]["id"]]["duration"])
	queue_redraw()
	return true

func cancel() -> void:
	active = -1
	remaining = 0.0
	queue_redraw()

func advance(delta: float,at: Vector2,clear: bool) -> Dictionary:
	if active<0:
		return {}
	var point: Vector2 = entries[active]["at"]
	if not clear or at.distance_squared_to(point)>HOLD_RADIUS*HOLD_RADIUS:
		cancel()
		return {}
	remaining = maxf(0.0,remaining-maxf(0.0,delta))
	draw_tick += delta
	if draw_tick>=0.15:
		draw_tick = 0.0
		queue_redraw()
	if remaining>0.0:
		return {}
	var result: Dictionary = DATA[entries[active]["id"]].duplicate()
	result["id"] = entries[active]["id"]
	entries[active]["done"] = true
	completed_count += 1
	cancel()
	return result

func _draw() -> void:
	for i in range(entries.size()):
		var item: Dictionary = entries[i]
		var at: Vector2 = item["at"]
		var spec: Dictionary = DATA[item["id"]]
		var tint: Color = Color("#63836a") if item["done"] else spec["color"]
		draw_texture_rect(ART,Rect2(at-Vector2(23,23),Vector2(46,46)),false,tint)
		draw_arc(at,29.0,0,TAU,24,Color(tint,0.75),2.0,true)
		if active==i:
			var ratio := 1.0-remaining/float(spec["duration"])
			draw_arc(at,35.0,-PI*0.5,-PI*0.5+TAU*ratio,32,tint,3.0,true)
