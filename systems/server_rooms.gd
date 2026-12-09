extends RefCounted
const State = preload("res://systems/coop_state.gd")
const MAX_ROOMS := 4
const MAX_CLIENTS := 16
const START_MS := 3000
const RESULT_MS := 12000
var rooms: Dictionary = {}
var assignments: Dictionary = {}
var next_room := 1
var next_session := 1
func join(id: int,mission: String,now: int) -> int:
	if id<=1 or assignments.has(id) or mission not in State.Combat.MODES or assignments.size()>=MAX_CLIENTS:
		return 0
	var selected := 0
	for room_id in rooms:
		var group: Dictionary = rooms[room_id]
		if not group["active"] and group["mission"]==mission and group["members"].size()<State.MAX_PLAYERS:
			selected = room_id
			break
	if selected==0:
		if rooms.size()>=MAX_ROOMS:
			return 0
		selected = next_room
		next_room += 1
		rooms[selected] = {"mission":mission,"members":{},"active":false,"deadline":0,"result_deadline":0,"generation":0,"state":State.new(),"seq":0,"clock":0.0,"seen":{},"ping":{},"reload":{}}
	var group: Dictionary = rooms[selected]
	group["members"][id] = false
	group["seen"][id] = now
	group["deadline"] = 0
	assignments[id] = selected
	return selected
func group_for(id: int) -> Dictionary:
	return rooms.get(assignments.get(id,0),{})
func ready(id: int,value: bool) -> bool:
	var group := group_for(id)
	if group.is_empty() or group["active"]:
		return false
	if group["members"][id]==value:
		return false
	group["members"][id] = value
	group["deadline"] = 0
	return true
static func can_start(group: Dictionary) -> bool:
	if group["active"] or group["members"].size()<2:
		return false
	for id in group["members"]:
		if not group["members"][id]:
			return false
	return true
func start(room_id: int,now: int) -> bool:
	var group: Dictionary = rooms.get(room_id,{})
	if group.is_empty() or not can_start(group):
		return false
	group["generation"] = next_session
	next_session += 1
	group["active"] = true
	group["deadline"] = 0
	group["result_deadline"] = 0
	group["seq"] = 0
	group["clock"] = 0.0
	group["state"].reset(group["members"].keys(),group["mission"])
	for id in group["members"]:
		group["seen"][id] = now
	return true
func stop(room_id: int,now: int) -> void:
	var group: Dictionary = rooms.get(room_id,{})
	if group.is_empty():
		return
	group["active"] = false
	group["deadline"] = 0
	group["result_deadline"] = 0
	group["state"].reset([])
	group["ping"].clear()
	group["reload"].clear()
	for id in group["members"]:
		group["members"][id] = false
		group["seen"][id] = now
func remove(id: int) -> int:
	var room_id := int(assignments.get(id,0))
	if room_id==0:
		return 0
	var group: Dictionary = rooms[room_id]
	assignments.erase(id)
	group["members"].erase(id)
	group["seen"].erase(id)
	group["ping"].erase(id)
	group["reload"].erase(id)
	group["deadline"] = 0
	if group["active"]:
		group["state"].remove(id)
	if group["members"].is_empty():
		rooms.erase(room_id)
	return room_id
func accepts(id: int,generation: int) -> bool:
	var group := group_for(id)
	return not group.is_empty() and group["active"] and int(group["generation"])==generation
