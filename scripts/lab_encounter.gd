extends Node
class_name LabEncounter

const COUNT := 3
const MAX_HEALTH := 100
var health := MAX_HEALTH
var kills := 0
var state := "idle"
var enemies: Array[LabInfected] = []
var nav := LabNavigation.new()
var refresh_left := 0.0
var lab

func rebuild() -> void:
	var obstacles: Array[Rect2] = []
	for prop in lab.props:
		var shape: CollisionShape2D = prop.shape_node
		if not shape.disabled:
			var rect := shape.shape as RectangleShape2D
			if rect!=null:
				obstacles.append(Rect2(shape.global_position-rect.size*0.5,rect.size))
	for dummy in lab.targets:
		if dummy.health>0:
			obstacles.append(Rect2(dummy.global_position-Vector2.ONE*22.0,Vector2.ONE*44.0))
	nav.rebuild(lab.world_size,obstacles)
	refresh_left = 0.9

func start() -> bool:
	if state=="active":
		return false
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	health = MAX_HEALTH
	kills = 0
	rebuild()
	var origin: Vector2 = lab.operator.global_position
	var chosen := PackedVector2Array()
	var circle := CircleShape2D.new()
	circle.radius = LabInfected.RADIUS+3.0
	for point in nav.spawn_candidates(origin):
		var separated := true
		for previous in chosen:
			if previous.distance_to(point)<95.0:
				separated = false
		if not separated:
			continue
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = circle
		query.transform = Transform2D(0.0,point)
		query.collision_mask = 1|2|4|8|16
		if not lab.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
			continue
		chosen.append(point)
		if chosen.size()==COUNT:
			break
	if chosen.is_empty():
		state = "blocked"
		return false
	for point in chosen:
		var enemy := LabInfected.new()
		enemy.position = point
		enemy.attack_landed.connect(_damage)
		lab.add_child(enemy)
		enemy.reset_physics_interpolation()
		enemies.append(enemy)
	state = "active"
	return true

func _damage(amount: int) -> void:
	if state=="active":
		health = maxi(0,health-amount)
		if health==0:
			state = "lost"

func advance(delta: float) -> void:
	if state=="active":
		refresh_left -= delta
		if refresh_left<=0.0:
			rebuild()
		var player: LabOperator = lab.operator
		var alive := 0
		for enemy in enemies:
			if enemy.health<=0:
				enemy.advance(delta,player,enemy.global_position)
				continue
			alive += 1
			if state!="active":
				break
			enemy.repath_left -= delta
			if enemy.repath_left<=0.0:
				enemy.path = nav.route(enemy.global_position,player.global_position)
				enemy.waypoint = 0
				enemy.repath_left = 0.28
			while enemy.waypoint<enemy.path.size() and enemy.global_position.distance_to(enemy.path[enemy.waypoint])<12.0:
				enemy.waypoint += 1
			var destination := enemy.global_position
			if enemy.waypoint<enemy.path.size():
				destination = enemy.path[enemy.waypoint]
			elif not enemy.path.is_empty():
				destination = player.global_position
			enemy.advance(delta,player,destination)
		if state=="active":
			kills = enemies.size()-alive
			if alive==0:
				state = "won"
	elif state=="won" or state=="lost":
		for enemy in enemies:
			if enemy.health<=0:
				enemy.advance(delta,lab.operator,enemy.global_position)
			else:
				enemy.velocity = Vector2.ZERO
				enemy.queue_redraw()
