extends SceneTree

# No scene, textures, Blender, Android SDK or emulator required.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var target := Vector2(300,0)
	for family in EnemyProfiles.PROFILES:
		assert(EnemyProfiles.BEHAVIOR.has(family))
		assert(EnemyProfiles.pursuit_goal(family,Vector2.ZERO,Vector2(45,0),Vector2(0,180),1.0)==Vector2(45,0))
		assert(EnemyProfiles.attack_contains(family,Vector2.RIGHT,Vector2(35,0)))
		assert(not EnemyProfiles.attack_contains(family,Vector2.RIGHT,Vector2(-35,0)))
		assert(EnemyProfiles.separated_direction(Vector2.RIGHT,Vector2.UP,family).dot(Vector2.RIGHT)>0.85)
		var hold := float(EnemyProfiles.BEHAVIOR[family]["hold"])
		assert(is_equal_approx(EnemyProfiles.recovery_phase(1.0,1.0,hold),1.0))
		assert(is_zero_approx(EnemyProfiles.recovery_phase(1.0-hold,1.0,hold)))
	assert(EnemyProfiles.pursuit_goal("runner",Vector2.ZERO,target,Vector2(0,180),1.0).y>40.0)
	for i in range(8):
		var axis := Vector2.from_angle(TAU*float(i)/8.0)
		var goal := axis*300.0
		var a := EnemyProfiles.pursuit_goal("crawler",Vector2.ZERO,goal,Vector2.ZERO,1.0)-goal
		var b := EnemyProfiles.pursuit_goal("crawler",Vector2.ZERO,goal,Vector2.ZERO,-1.0)-goal
		assert(a.is_equal_approx(-b))
		assert(absf(a.dot(axis))<0.001 and is_equal_approx(a.length(),42.0))
		assert(a.dot(Vector2(-axis.y,axis.x))>41.9)
	var nav := LabNavigation.new()
	var obstacles: Array[Rect2] = [Rect2(300,0,24,720)]
	nav.rebuild(Vector2(720,720),obstacles)
	var candidates := nav.spawn_candidates(Vector2(120,360))
	assert(not candidates.is_empty())
	for candidate in candidates:
		assert(candidate.x<300.0)
	var flood_count := nav.flood_runs
	nav.spawn_candidates(Vector2(144,360))
	assert(nav.flood_runs==flood_count)
	nav.spawn_candidates(Vector2(600,360))
	assert(nav.flood_runs==flood_count+1)
	# Incremental occupancy must equal an independent Rect2 center test.
	var incremental := LabNavigation.new()
	var rects: Array[Rect2] = [Rect2(80,80,25,25),Rect2(80,80,25,25),Rect2(180,160,38,21)]
	incremental.rebuild(Vector2(720,720),rects)
	var prior_revision := incremental.revision
	rects.remove_at(0)
	incremental.rebuild(Vector2(720,720),rects)
	assert(incremental.revision==prior_revision and incremental.changed_cells==0)
	rects[0].position += Vector2(0.1,0.1)
	incremental.rebuild(Vector2(720,720),rects)
	assert(incremental.revision==prior_revision)
	for step in range(8):
		rects[0].position += Vector2(18,13)
		incremental.rebuild(Vector2(720,720),rects)
		for y in range(30):
			for x in range(30):
				var id := Vector2i(x,y)
				var center := incremental.grid.get_point_position(id)
				var expected := false
				for obstacle in rects:
					if obstacle.grow(18.0).has_point(center):
						expected = true
				assert(incremental.grid.is_point_solid(id)==expected)
	assert(incremental.revision>prior_revision and incremental.changed_cells<900)
	print("PASS incremental navigation occupancy, overlaps and stable subcell movement")
	var crowd := HordeSpatial.new()
	var points: Array[Vector2] = []
	var radii: Array[float] = []
	for i in range(64):
		points.append(Vector2(float(i%8)*40.0-160.0,float(floori(float(i)/8.0))*40.0-160.0))
		radii.append(19.2 if i%3==0 else (0.0 if i%11==0 else 15.0))
	crowd.rebuild(points,radii)
	var results: Array[Vector2] = []
	for i in range(points.size()):
		results.append(crowd.separation(i))
	assert(crowd.comparisons<2016)
	for i in range(points.size()):
		var exact := Vector2.ZERO
		if radii[i]>0.0:
			for j in range(points.size()):
				exact += crowd.contribution(i,j)
		assert(results[i].distance_to(exact.limit_length(1.0))<0.0001)
	print("PASS early enemy logic, bilateral flanks, recovery, connectivity and spatial equivalence")
	quit(0)
