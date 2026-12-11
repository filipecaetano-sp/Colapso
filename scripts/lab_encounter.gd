extends Node
class_name LabEncounter

const COUNT := 3
const MAX_HEALTH := 100
var health := MAX_HEALTH
var armor := 0
var kills := 0
var state := "idle"
var enemies: Array[LabInfected] = []
var nav := LabNavigation.new()
var heavy_nav := LabNavigation.new()
var refresh_left := 0.0
var lab
var wave := 0
var total_waves := LabHordeRules.TOTAL_WAVES
var wave_spawned := 0
var wave_kills := 0
var wave_total := 0
var spawn_left := 0.0
var rest_left := 0.0
var path_cursor := 0
var pending_point := Vector2.ZERO
var pending_family := ""
var pending_from_portal := false
var last_portal := Vector2(-1,-1)
var warning_left := 0.0
var marker: Node2D
var peak_alive := 0
var spatial := HordeSpatial.new()
var physics_cost_ms := 0.0
var physics_peak_ms := 0.0
var path_queries_tick := 0
var separation_checks := 0
var active_limit := LabHordeRules.ACTIVE_CAP
var hidden_enemies := 0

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
	heavy_nav.rebuild(lab.world_size,obstacles,22.0)
	refresh_left = 1.0

func _clear_marker() -> void:
	pending_family = ""
	pending_from_portal = false
	warning_left = 0.0
	if is_instance_valid(marker):
		marker.queue_free()
	marker = null

func _begin_wave() -> void:
	wave += 1
	wave_total = LabHordeRules.wave_size(wave)
	wave_spawned = 0
	wave_kills = 0
	spawn_left = 0.0
	state = "active"
	rebuild()

func start(waves: int = LabHordeRules.TOTAL_WAVES,reset_supply: bool = true) -> bool:
	if state=="active" or state=="rest":
		return false
	_clear_marker()
	for enemy in enemies:
		enemy.collision_layer = 0
		enemy.collision_mask = 0
		enemy.queue_free()
	enemies.clear()
	if reset_supply:
		health = MAX_HEALTH
		armor = 0
		lab.combat.reset_encounter_supply()
	kills = 0
	wave = 0
	peak_alive = 0
	physics_cost_ms = 0.0
	physics_peak_ms = 0.0
	path_queries_tick = 0
	separation_checks = 0
	path_cursor = 0
	total_waves = clampi(waves,1,LabHordeRules.TOTAL_WAVES)
	_begin_wave()
	return true

func alive_count() -> int:
	var count := 0
	for enemy in enemies:
		if enemy.health>0:
			count += 1
	return count

func _position_clear(point: Vector2,family: String) -> bool:
	var origin: Vector2 = lab.operator.global_position
	if origin.distance_to(point)<LabHordeRules.MIN_DISTANCE:
		return false
	var circle := CircleShape2D.new()
	circle.radius = LabInfected.RADIUS*(1.28 if family=="brute" else 1.0)+4.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0,point)
	query.collision_mask = 1|2|4|8|16
	return lab.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func _plan_spawn() -> bool:
	if wave_spawned>=wave_total or alive_count()>=active_limit or not pending_family.is_empty():
		return false
	var family := LabHordeRules.profile(wave,wave_spawned)
	var grid_nav: LabNavigation = heavy_nav if family=="brute" else nav
	var origin: Vector2 = lab.operator.global_position
	var candidate := Vector2.ZERO
	var best := -INF
	var viewport: Rect2 = lab.get_viewport().get_visible_rect()
	var canvas: Transform2D = lab.get_viewport().get_canvas_transform()
	var physical: bool = not lab.spawn_portals.is_empty()
	var candidates: PackedVector2Array = grid_nav.reachable_portals(origin,lab.spawn_portals) if physical else grid_nav.spawn_candidates(origin)
	for point in candidates:
		if not _position_clear(point,family):
			continue
		var separation := 240.0
		for enemy in enemies:
			if enemy.health>0:
				separation = minf(separation,enemy.global_position.distance_to(point))
		if separation<65.0:
			continue
		var offscreen := not viewport.grow(30.0).has_point(canvas*point)
		var score := origin.distance_to(point)+separation*0.8+(450.0 if offscreen else 0.0)
		if physical:
			score = -absf(origin.distance_to(point)-420.0)+separation*0.5+(220.0 if offscreen else 0.0)-(180.0 if point==last_portal else 0.0)
		if score>best:
			best = score
			candidate = point
	if best==-INF:
		return false
	pending_point = candidate
	pending_family = family
	pending_from_portal = physical
	warning_left = LabHordeRules.SPAWN_WARNING
	marker = Node2D.new()
	marker.position = candidate
	marker.z_index = 3
	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(0.66,0.43,0.17,0.48) if physical else Color(0.96,0.55,0.21,0.85)
	for i in range(33):
		ring.add_point(Vector2.from_angle(TAU*float(i)/32.0)*24.0)
	marker.add_child(ring)
	lab.room_root.add_child(marker)
	return true

func _finish_spawn() -> bool:
	var family := pending_family
	var point := pending_point
	var from_portal := pending_from_portal
	_clear_marker()
	if family.is_empty() or alive_count()>=active_limit or not _position_clear(point,family):
		return false
	var grid_nav: LabNavigation = heavy_nav if family=="brute" else nav
	if grid_nav.route(point,lab.operator.global_position).is_empty():
		return false
	var enemy := LabInfected.new()
	enemy.configure_family(family)
	if from_portal:
		enemy.emerge_left = LabInfected.EMERGE_DURATION
		last_portal = point
	enemy.approach_side = -1.0 if (wave_spawned+wave)%2==0 else 1.0
	enemy.position = point
	enemy.repath_left = 0.03*float(wave_spawned%8)
	enemy.attack_landed.connect(_damage)
	enemy.defeated.connect(_on_enemy_defeated)
	lab.room_root.add_child(enemy)
	enemy.reset_physics_interpolation()
	enemies.append(enemy)
	wave_spawned += 1
	peak_alive = maxi(peak_alive,alive_count())
	return true

func _on_enemy_defeated() -> void:
	if state=="active":
		kills += 1
		wave_kills += 1

func _damage(amount: int) -> void:
	if state=="active":
		var absorbed := mini(armor,ceili(float(maxi(0,amount))*0.65))
		armor -= absorbed
		health = maxi(0,health-maxi(0,amount-absorbed))
		if health==0:
			state = "lost"
			_clear_marker()

func _clear_corpses(delta: float) -> void:
	var corpses := 0
	for i in range(enemies.size()-1,-1,-1):
		var enemy := enemies[i]
		if enemy.health<=0:
			corpses += 1
			enemy.advance(delta,lab.operator,enemy.global_position)
			if enemy.corpse_time<=0.0 or corpses>LabHordeRules.CORPSE_CAP:
				enemy.queue_free()
				enemies.remove_at(i)

func _advance_enemies(delta: float) -> void:
	var player: LabOperator = lab.operator
	var budget := LabHordeRules.PATH_BUDGET
	path_queries_tick = 0
	var start_us := Time.get_ticks_usec()
	var size := enemies.size()
	var points: Array[Vector2] = []
	var radii: Array[float] = []
	for enemy in enemies:
		points.append(enemy.global_position)
		radii.append(LabInfected.RADIUS*enemy.body_scale if enemy.health>0 else 0.0)
	spatial.rebuild(points,radii)
	for offset in range(size):
		var index := posmod(path_cursor+offset,size)
		var enemy := enemies[index]
		if enemy.health<=0:
			continue
		enemy.separation = spatial.separation(index)
		enemy.repath_left -= delta
		var grid_nav: LabNavigation = heavy_nav if enemy.family=="brute" else nav
		if enemy.route_revision!=grid_nav.revision:
			enemy.repath_left = 0.0
			# Never continue along geometry from a previous grid revision.
			enemy.path.clear()
			enemy.waypoint = 0
		if enemy.repath_left<=0.0 and budget>0:
			var goal := enemy.pursuit_goal(player)
			var target_cell := Vector2i(floori(goal.x/LabNavigation.CELL),floori(goal.y/LabNavigation.CELL))
			if not grid_nav.grid.region.has_point(target_cell) or grid_nav.grid.is_point_solid(target_cell):
				goal = player.global_position
			enemy.path = grid_nav.route(enemy.global_position,goal)
			enemy.route_revision = grid_nav.revision
			enemy.routed_to_flank = not goal.is_equal_approx(player.global_position)
			enemy.waypoint = 0
			enemy.repath_left = float(enemy.behavior["repath"])+float(index%4)*0.04
			if enemy.path.is_empty() and enemy.routed_to_flank:
				# A disconnected projection is temporary, not a permanent loss of tactics.
				enemy.direct_route_left = 0.85
				enemy.repath_left = 0.0
			budget -= 1
			path_queries_tick += 1
		while enemy.waypoint<enemy.path.size() and enemy.global_position.distance_to(enemy.path[enemy.waypoint])<12.0:
			enemy.waypoint += 1
		var destination := enemy.global_position
		if enemy.waypoint<enemy.path.size():
			destination = enemy.path[enemy.waypoint]
		elif not enemy.path.is_empty():
			if enemy.routed_to_flank:
				# After interception, request a new route instead of cutting through walls.
				enemy.direct_route_left = maxf(enemy.direct_route_left,0.65)
				enemy.repath_left = 0.0
			else:
				destination = player.global_position
		enemy.advance(delta,player,destination)
		if state!="active":
			break
	if size>0:
		path_cursor = posmod(path_cursor+LabHordeRules.PATH_BUDGET,size)
	separation_checks = spatial.comparisons
	physics_cost_ms = float(Time.get_ticks_usec()-start_us)/1000.0
	physics_peak_ms = maxf(physics_peak_ms,physics_cost_ms)

func advance(delta: float) -> void:
	hidden_enemies = 0
	if is_instance_valid(lab.chunk_stream):
		var camera: Camera2D = lab.camera
		var size: Vector2 = lab.get_viewport().get_visible_rect().size/camera.zoom
		var center := camera.get_screen_center_position()
		var near_view := Rect2(center-size*0.5,size).grow(220.0)
		for enemy in enemies:
			# Rendering only: distant enemies retain health, AI, collisions and timers.
			enemy.set_visual_active(near_view.has_point(enemy.global_position))
			if not enemy.visual_active:
				hidden_enemies += 1
	_clear_corpses(delta)
	if state=="rest":
		rest_left = maxf(0.0,rest_left-delta)
		if rest_left<=0.0:
			_begin_wave()
		return
	if state!="active":
		physics_cost_ms = 0.0
		path_queries_tick = 0
		separation_checks = 0
		if state=="lost":
			for enemy in enemies:
				if enemy.health>0:
					enemy.freeze_after_defeat(delta)
		return
	refresh_left -= delta
	if refresh_left<=0.0:
		rebuild()
	_advance_enemies(delta)
	if state!="active":
		return
	if wave_spawned==wave_total and wave_kills==wave_total:
		_clear_marker()
		if wave>=total_waves:
			state = "won"
		else:
			state = "rest"
			rest_left = LabHordeRules.INTERMISSION
			health = LabHordeRules.health_reward(health)
			lab.combat.reward_wave()
		return
	if not pending_family.is_empty():
		warning_left = maxf(0.0,warning_left-delta)
		if warning_left<=0.0:
			var success := _finish_spawn()
			spawn_left = LabHordeRules.spawn_interval(health,wave) if success else 0.35
		return
	spawn_left = maxf(0.0,spawn_left-delta)
	if spawn_left<=0.0 and wave_spawned<wave_total and alive_count()<active_limit:
		if not _plan_spawn():
			spawn_left = 0.65
