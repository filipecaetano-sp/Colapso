extends Node2D
const LIMIT := 32
var shots: Array[Dictionary] = []
func launch(origin: Vector2,direction: Vector2,damage: float,kind: String="physical") -> void:
	if shots.size()>=LIMIT or direction.length_squared()<0.01:
		return
	shots.append({"at":origin,"velocity":direction.normalized()*290.0,"damage":damage,"kind":kind,"life":1.65})
	queue_redraw()
func advance(delta: float,player) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot: Dictionary = shots[i]
		var start: Vector2 = shot["at"]
		var end: Vector2 = start+shot["velocity"]*delta
		var query := PhysicsRayQueryParameters2D.create(start,end,1)
		query.hit_from_inside = true
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		# Swept circle contact uses the current actor position, not a stale physics transform.
		var travel_end: Vector2 = end if hit.is_empty() else hit["position"]
		var nearest := Geometry2D.get_closest_point_to_segment(player.global_position,start,travel_end)
		if nearest.distance_to(player.global_position)<=17.0:
			player.take_typed_damage(float(shot["damage"]),str(shot.get("kind","physical")))
			shots.remove_at(i)
			continue
		if not hit.is_empty():
			shots.remove_at(i)
			continue
		shot["life"] -= delta
		if shot["life"]<=0.0:
			shots.remove_at(i)
		else:
			shot["at"] = end
	queue_redraw()
func _draw() -> void:
	for shot in shots:
		var at: Vector2 = shot["at"]
		var dir: Vector2 = shot["velocity"].normalized()
		draw_line(at-dir*19.0,at,Color(0.62,0.78,0.24,0.55),5.0,true)
		draw_circle(at,8.0,Color(0.29,0.43,0.12,0.65))
		draw_circle(at,4.5,Color(0.83,0.92,0.38))
