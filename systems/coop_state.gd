extends RefCounted
# Host-authoritative movement model. Never accepts client positions or currency.
const Combat = preload("res://systems/coop_combat.gd")
const PROTOCOL := 9
var combat := Combat.new()
const MAX_PLAYERS := 4
const SPEED := 200.0
const INPUT_TIMEOUT := 0.35
const INPUT_PERIOD := 0.05
const SNAPSHOT_PERIOD := 0.05
const WORLD := Rect2(0,0,900,450)
const INSET := 25.0
const SPAWNS := [Vector2(320,180),Vector2(580,180),Vector2(320,300),Vector2(580,300)]
var players: Dictionary = {}
var clock := 0.0
func reset(ids: Array,mission: String="survival") -> void:
	players.clear()
	combat.reset([])
	clock = 0.0
	if ids.size()>MAX_PLAYERS:
		return
	var ordered := ids.duplicate()
	ordered.sort()
	for i in range(ordered.size()):
		var id := int(ordered[i])
		if id>0 and not players.has(id):
			players[id] = {"position":SPAWNS[i],"direction":Vector2.ZERO,"facing":Vector2.DOWN,"seq":-1,"received":-1.0,"accepted":-1.0}
	combat.reset(players.keys(),mission)
func remove(id: int) -> void:
	players.erase(id)
	combat.remove(id)
func accept(id: int,sequence: int,direction: Vector2,aim: Vector2=Vector2.ZERO,fire: bool=false,reload: bool=false,interact: bool=false) -> bool:
	if not players.has(id) or not direction.is_finite() or not aim.is_finite() or sequence<0 or sequence>2147483647:
		return false
	var item: Dictionary = players[id]
	if sequence<=int(item["seq"]) or (float(item["accepted"])>=0.0 and clock-float(item["accepted"])<0.025):
		return false
	item["seq"] = sequence
	item["received"] = clock
	item["accepted"] = clock
	item["direction"] = direction.limit_length()
	combat.input(id,aim,fire,reload,interact)
	return true
func step(delta: float) -> void:
	var dt := clampf(delta,0.0,0.1)
	clock += dt
	for id in players:
		var item: Dictionary = players[id]
		var direction: Vector2 = item["direction"] if clock-float(item["received"])<=INPUT_TIMEOUT else Vector2.ZERO
		if not combat.living(id) or combat.result!=0:
			direction = Vector2.ZERO
		var point: Vector2 = item["position"]+direction*SPEED*dt
		item["position"] = point.clamp(WORLD.position+Vector2.ONE*INSET,WORLD.end-Vector2.ONE*INSET)
		if direction.length_squared()>0.001:
			item["facing"] = direction.normalized()
	combat.step(dt,players,clock,INPUT_TIMEOUT)
func snapshot() -> Dictionary:
	var result := {}
	for id in players:
		result[id] = [players[id]["position"],players[id]["facing"]]
	return result
static func valid_snapshot(data: Dictionary) -> bool:
	if data.size()>MAX_PLAYERS:
		return false
	for id in data:
		if not id is int or id<=0:
			return false
		var item = data[id]
		if not item is Array or item.size()!=2 or not item[0] is Vector2 or not item[1] is Vector2:
			return false
		if not item[0].is_finite() or not item[1].is_finite() or not WORLD.has_point(item[0]) or item[1].length_squared()>1.01:
			return false
	return true
