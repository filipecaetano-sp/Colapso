extends Node2D
const Masteries = preload("res://systems/masteries.gd")
# Run-only consumables; all kill and loot accounting stays in Mission.
const GRENADE_TYPES := ["frag","fire","cryo"]
const GRENADES := {
	"frag":{"name":"Fragmentação","short":"FRAG","radius":155.0,"damage":125.0,"color":Color("#e5bf79")},
	"fire":{"name":"Incendiária","short":"FOGO","radius":130.0,"damage":38.0,"element":"fire","rank":3,"color":Color("#ff9050")},
	"cryo":{"name":"Criogênica","short":"GELO","radius":160.0,"damage":24.0,"element":"frost","rank":3,"color":Color("#8bdcff")}
}
const TURRET_PRICE := 90
const TURRET_CAP := 2
const TURRET_LIFE := 24.0
const TURRET_HP := 100.0
const TURRET_AMMO := 36
const TURRET_RANGE := 340.0
const TURRET_DAMAGE := 20.0
const TURRET_INTERVAL := 0.32
const TURRET_ART = preload("res://assets/art/tactical_turret.svg")
var mission
var grenade_index := 0
var turrets: Array[Dictionary] = []
var pulses: Array[Dictionary] = []

func grenade_id() -> String:
	return GRENADE_TYPES[grenade_index]

func cycle_grenade() -> String:
	grenade_index = posmod(grenade_index+1,GRENADE_TYPES.size())
	return grenade_id()

func grenade_effect(at: Vector2,id: String) -> void:
	if not GRENADES.has(id):
		return
	if id=="frag":
		mission.pending_grenade_blasts.append(at)
		return
	var spec: Dictionary = GRENADES[id]
	var radius: float = float(spec["radius"])
	var tint: Color = spec["color"]
	var hits := {}
	# Snapshot all exposed targets before applying damage.
	for enemy in mission.enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var distance: float = at.distance_to(enemy.position)
		if distance<=radius and mission._weapon_link_clear(at,enemy.position):
			var factor := lerpf(1.0,0.55,clampf(distance/radius,0.0,1.0))
			var heading: Vector2 = at.direction_to(enemy.position)
			hits[enemy] = {"damage":float(spec["damage"])*factor*Masteries.damage_factor(mission.player.mastery_profile,"grenade"),"force":heading*55.0,"at":enemy.position,"direction":heading}
	mission._resolve_weapon_hits(hits,{"element":spec["element"],"element_rank":spec["rank"]},"grenade")
	if pulses.size()>=6:
		pulses.pop_front()
	pulses.append({"at":at,"radius":radius,"color":tint,"life":0.48})
	mission.fx.emit(at,Vector2.ZERO,24,tint,180.0,0.40)
	mission.sound.play_at("explosion",at,-10.0)
	queue_redraw()

func can_place(at: Vector2) -> bool:
	if turrets.size()>=TURRET_CAP or not at.is_finite():
		return false
	if not mission._weapon_link_clear(mission.player.position,at):
		return false
	for offset in [Vector2.ZERO,Vector2(18,0),Vector2(-18,0),Vector2(0,18),Vector2(0,-18)]:
		if not mission.level.spawn_cell_clear(at+offset):
			return false
	for turret in turrets:
		if at.distance_squared_to(turret["at"])<48.0*48.0:
			return false
	for enemy in mission.enemies:
		if is_instance_valid(enemy) and not enemy.dead and at.distance_squared_to(enemy.position)<34.0*34.0:
			return false
	return true

func placement() -> Vector2:
	var forward: Vector2 = mission.player.facing.normalized()
	if forward.length_squared()<0.1:
		forward = Vector2.RIGHT
	for angle in [0.0,PI*0.5,-PI*0.5,PI]:
		var at: Vector2 = mission.player.position+forward.rotated(angle)*62.0
		if can_place(at):
			return at
	return Vector2.INF

func deploy(at: Vector2) -> bool:
	if not can_place(at):
		return false
	turrets.append({"at":at,"heading":mission.player.facing.angle(),"life":TURRET_LIFE,"hp":TURRET_HP,"ammo":TURRET_AMMO,"cooldown":0.0})
	queue_redraw()
	return true

func advance(delta: float) -> void:
	if turrets.is_empty() and pulses.is_empty():
		return
	for i in range(pulses.size()-1,-1,-1):
		pulses[i]["life"] = float(pulses[i]["life"])-delta
		if float(pulses[i]["life"])<=0.0:
			pulses.remove_at(i)
	for i in range(turrets.size()-1,-1,-1):
		var turret: Dictionary = turrets[i]
		var at: Vector2 = turret["at"]
		turret["life"] = float(turret["life"])-delta
		turret["cooldown"] = maxf(0.0,float(turret["cooldown"])-delta)
		if float(turret["life"])<=0.0 or int(turret["ammo"])<=0:
			turrets.remove_at(i)
			continue
		# Contact pressure damages the device; enemies keep their existing AI.
		var contact_damage := 0.0
		var nearest = null
		var best := TURRET_RANGE*TURRET_RANGE
		for enemy in mission.enemies:
			if not is_instance_valid(enemy) or enemy.dead:
				continue
			var distance: float = at.distance_squared_to(enemy.position)
			if distance<42.0*42.0 and mission._weapon_link_clear(at,enemy.position):
				contact_damage += float(enemy.damage)*0.75
			if float(turret["cooldown"])<=0.0 and distance<best and mission._weapon_link_clear(at,enemy.position):
				best = distance
				nearest = enemy
		turret["hp"] = maxf(0.0,float(turret["hp"])-minf(60.0,contact_damage)*delta)
		if float(turret["hp"])<=0.0:
			mission.fx.emit(at,Vector2.ZERO,12,Color("#c4a17a"),100.0,0.35)
			turrets.remove_at(i)
			continue
		if nearest!=null:
			var direction: Vector2 = at.direction_to(nearest.position)
			var excluded: Array[RID] = [mission.player.get_rid()]
			var hit: Dictionary = mission._bullet_ray(at,nearest.position,excluded)
			var collider = hit.get("collider")
			if is_instance_valid(collider) and mission.enemies.has(collider):
				turret["heading"] = direction.angle()
				turret["ammo"] = int(turret["ammo"])-1
				turret["cooldown"] = TURRET_INTERVAL
				mission.fx.trace(at,hit["position"],1.5,Color("#ffe3a1"))
				mission._damage(collider,TURRET_DAMAGE*Masteries.damage_factor(mission.player.mastery_profile,"turret"),direction*90.0,false,"turret")
				mission.sound.play_at("smg",at,-15.0)
	queue_redraw()

func clear() -> void:
	turrets.clear()
	pulses.clear()
	queue_redraw()

func _draw() -> void:
	for pulse in pulses:
		var at: Vector2 = pulse["at"]
		var alpha := clampf(float(pulse["life"])/0.48,0.0,1.0)
		var tint: Color = pulse["color"]
		var radius: float = float(pulse["radius"])
		draw_circle(at,radius,Color(tint,alpha*0.11))
		draw_arc(at,radius,0.0,TAU,48,Color(tint,alpha*0.75),2.0,true)
	for turret in turrets:
		var at: Vector2 = turret["at"]
		draw_circle(at+Vector2(2,4),23.0,Color(0.01,0.02,0.02,0.5))
		draw_set_transform(at,float(turret["heading"]))
		draw_texture_rect(TURRET_ART,Rect2(-26,-26,52,52),false)
		draw_set_transform(Vector2.ZERO)
		var hp_fraction := float(turret["hp"])/TURRET_HP
		var ammo_fraction := float(turret["ammo"])/float(TURRET_AMMO)
		draw_rect(Rect2(at+Vector2(-19,-31),Vector2(38,4)),Color("#182128"))
		draw_rect(Rect2(at+Vector2(-19,-31),Vector2(38*hp_fraction,4)),Color("#8bd396"))
		draw_rect(Rect2(at+Vector2(-19,-25),Vector2(38,3)),Color("#182128"))
		draw_rect(Rect2(at+Vector2(-19,-25),Vector2(38*ammo_fraction,3)),Color("#e5c281"))
