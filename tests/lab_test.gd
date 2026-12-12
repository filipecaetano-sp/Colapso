extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc",false), "Android requires ETC2/ASTC import")
	print("PASS Android texture import configuration")
	var scene := load("res://scenes/laboratory.tscn") as PackedScene
	assert(scene != null)
	var lab = scene.instantiate()
	lab.compact_fixture = true
	lab.checkpoint_enabled = false
	root.add_child(lab)
	await process_frame
	assert(lab.ready_for_test)
	assert(lab.collider_count>=20)
	assert(lab.y_sort_enabled)
	assert(lab.door!=null)
	assert(not lab.door.open)
	assert(not lab.door.shape_node.disabled)
	assert(lab.operator.frames.size()==48)
	assert(int(lab.operator.clips["walk"])==10)
	assert(int(lab.operator.clips["run"])==10)
	assert(int(lab.operator.clips["fire"])==4 and int(lab.operator.clips["reload"])==8)
	assert(lab.operator.upper!=lab.operator.lower)
	assert(lab.operator.upper.texture!=null and lab.operator.lower.texture!=null)
	var stick = lab.sticks
	assert(stick.stick_value(Vector2.ZERO)==Vector2.ZERO)
	assert(stick.stick_value(Vector2(1000,0)).is_equal_approx(Vector2.RIGHT))
	stick.update_aim(Vector2(0.35,0))
	assert(stick.firing)
	stick.update_aim(Vector2(0.30,0))
	assert(stick.firing)
	stick.update_aim(Vector2(0.20,0))
	assert(not stick.firing)
	stick.reset()
	assert(not stick.firing and stick.aim.is_zero_approx())
	var visited := {}
	var previous := 0
	for i in range(360):
		var angle := deg_to_rad(float(i))
		previous = lab.operator.nearest_direction(Vector2.from_angle(angle),previous)
		visited[previous] = true
		assert(absf(angle_difference(angle,lab.operator.directions[previous]))<deg_to_rad(4.6))
	assert(visited.size()==48)
	# Exercise actual touch acquisition, independent drags and cancellation.
	var left_touch := InputEventScreenTouch.new()
	left_touch.index = 0
	left_touch.position = Vector2(100,stick.size.y-100)
	left_touch.pressed = true
	stick._input(left_touch)
	var right_touch := InputEventScreenTouch.new()
	right_touch.index = 1
	right_touch.position = Vector2(stick.size.x-100,stick.size.y-100)
	right_touch.pressed = true
	stick._input(right_touch)
	assert(stick.left_id==0 and stick.right_id==1)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = left_touch.position+Vector2(100,0)
	stick._input(drag)
	drag.index = 1
	drag.position = right_touch.position+Vector2(0,-100)
	stick._input(drag)
	assert(stick.movement.is_equal_approx(Vector2.RIGHT) and stick.aim.is_equal_approx(Vector2.UP) and stick.firing)
	right_touch.pressed = false
	right_touch.canceled = true
	stick._input(right_touch)
	assert(stick.right_id==-1 and not stick.firing and stick.movement.is_equal_approx(Vector2.RIGHT))
	stick.reset()
	var far_origin: Vector2 = stick.follow_origin(Vector2.ZERO,Vector2(500,0))
	assert(is_equal_approx(far_origin.distance_to(Vector2(500,0)),stick.stick_radius()))
	assert(stick.stick_value(Vector2(500,0)-far_origin).is_equal_approx(Vector2.RIGHT))
	assert(stick.stick_value(Vector2(500-stick.stick_radius()*2,0)-far_origin).is_equal_approx(Vector2.LEFT))
	# Independently check direction lookup across wraparound and arbitrary previous indices.
	for degree in range(-180,180):
		var heading: float = deg_to_rad(float(degree))
		var index: int = lab.operator.nearest_direction(Vector2.from_angle(heading),posmod(degree,48))
		assert(absf(angle_difference(heading,lab.operator.directions[index]))<deg_to_rad(4.6))
	assert(ProjectSettings.get_setting("physics/common/physics_interpolation"))
	assert(Engine.physics_ticks_per_second==60)
	print("PASS 48-direction sweep and analog fire hysteresis")
	lab.set_physics_process(false)
	await physics_frame
	var origin: Vector2 = lab.operator.position
	for tick in range(15):
		lab.operator.advance(1.0/60.0,Vector2.RIGHT,Vector2.UP)
		await physics_frame
	assert(lab.operator.position.x>origin.x+10.0)
	assert(lab.operator.facing.is_equal_approx(Vector2.UP))
	assert(lab.operator.strafing and lab.operator.aim_index==lab.operator.gait_index)
	assert(lab.operator.lower_clip=="strafe_right")
	assert(lab.operator.current_clip in ["walk","run"])
	assert(lab.operator.gait_phase>0.0)
	assert(lab.operator.upper.hframes==10 and lab.operator.lower.hframes==12)
	var phase_before: float = lab.operator.gait_phase
	lab.operator.update_animation(0.1,Vector2.RIGHT*120.0,Vector2.UP)
	assert(not is_equal_approx(lab.operator.gait_phase,phase_before))
	lab.operator.update_animation(0.1,Vector2.LEFT*120.0,Vector2.UP)
	assert(lab.operator.lower_clip=="strafe_left" and lab.operator.strafing)
	lab.operator.update_animation(0.1,Vector2.DOWN*100.0,Vector2.UP)
	assert(not lab.operator.strafing and lab.operator.backwards)
	assert(lab.operator.lower_clip=="walk")
	print("PASS dedicated lateral gait clips, mirrored sides and backward transition")
	assert(lab.operator.gait_facing.is_equal_approx(Vector2.UP))
	print("PASS independent aim, stride phase, atlas and backward gait")
	for tick in range(90):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	var stop: Vector2 = lab.operator.position
	for tick in range(20):
		lab.operator.advance(1.0/60.0,Vector2.DOWN,Vector2.DOWN)
		await physics_frame
	assert(absf(lab.operator.position.y-stop.y)<1.0)
	assert(lab.operator.position.y<lab.world_size.y)
	assert(lab.operator.current_clip=="idle")
	print("PASS laboratory load, directional input, movement and solid boundary")
	var door = lab.door
	assert(door.toggle_door())
	for tick in range(40):
		door.advance(1.0/60.0)
		await physics_frame
	assert(door.open and door.shape_node.disabled)
	lab.operator.position = door.body.position
	lab.operator.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	assert(not door.toggle_door(), "door must not close on operator")
	lab.operator.position = origin
	lab.operator.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	assert(door.toggle_door())
	for tick in range(40):
		door.advance(1.0/60.0)
		await physics_frame
	assert(not door.open and not door.shape_node.disabled)
	var crate: RigidBody2D
	for prop in lab.props:
		if prop.label_text=="Medical crate":
			crate = prop.body as RigidBody2D
	assert(crate!=null)
	var before: Vector2 = crate.position
	lab.operator.position = before+Vector2(-90,0)
	lab.operator.reset_physics_interpolation()
	lab.operator.velocity = Vector2.ZERO
	await physics_frame
	for tick in range(45):
		lab.operator.advance(1.0/60.0,Vector2.RIGHT,Vector2.RIGHT)
		await physics_frame
	assert(crate.position.x>before.x+3.0,"player must physically push crate")
	print("PASS layered room, sliding door, anti-crush guard and contact-driven rigid body")
	# Combat: exact physical ray, ammunition, cooldown, reload and cover.
	var weapon: LabCombat = lab.combat
	assert(weapon.ammo==30 and weapon.reserve==90)
	var dummy: LabTarget = lab.targets[0]
	lab.operator.position = origin
	lab.operator.reset_physics_interpolation()
	lab.operator.velocity = Vector2.ZERO
	await physics_frame
	await physics_frame
	var aim: Vector2 = lab.operator.global_position.direction_to(dummy.global_position)
	assert(weapon.fire(aim))
	assert(weapon.ammo==29 and weapon.shots==1)
	assert(lab.operator.upper_clip=="fire" and lab.operator.upper_frame==0)
	assert(lab.operator.muzzle_global().distance_to(lab.operator.global_position)>10.0)
	var shot_muzzle: Vector2 = lab.operator.muzzle_global()
	lab.operator.advance_action(0.07)
	assert(lab.operator.upper_frame==2)
	assert(not lab.operator.muzzle_global().is_equal_approx(shot_muzzle))
	assert(weapon.last_collider==dummy and dummy.health==72)
	assert(dummy.hit_flash_left>0.0 and dummy.art.modulate!=Color.WHITE)
	assert(str(weapon.effects.back()["material"])=="target")
	assert(not weapon.fire(aim))
	assert(weapon.request_reload())
	assert(lab.operator.upper_clip=="reload" and lab.operator.upper_frame==0)
	assert(not weapon.fire(aim))
	weapon.advance(0.8,false,Vector2.ZERO)
	lab.operator.update_animation(0.1,Vector2.RIGHT*120.0,Vector2.UP)
	assert(lab.operator.upper_clip=="reload" and lab.operator.upper_frame==3)
	assert(lab.operator.lower_clip=="strafe_right")
	assert(weapon.ammo==29 and weapon.reserve==90)
	weapon.advance(1.2,false,Vector2.ZERO)
	assert(lab.operator.action_clip.is_empty() and lab.operator.upper_clip==lab.operator.current_clip)
	assert(weapon.reload_cue==2)
	assert(weapon.ammo==30 and weapon.reserve==89 and weapon.reload_left==0.0)
	var cover := StaticBody2D.new()
	cover.collision_layer = 1
	cover.collision_mask = 0
	cover.position = (lab.operator.position+dummy.position)*0.5
	var fixture := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(80,18)
	fixture.shape = rect
	cover.add_child(fixture)
	lab.add_child(cover)
	await physics_frame
	await physics_frame
	var old_health := dummy.health
	assert(weapon.fire(aim))
	assert(weapon.last_collider==cover and dummy.health==old_health)
	assert(str(weapon.effects.back()["material"])=="stone")
	cover.queue_free()
	await physics_frame
	await physics_frame
	for tick in range(3):
		weapon.advance(0.2,false,Vector2.ZERO)
		assert(weapon.fire(aim))
	assert(dummy.health==0 and dummy.destroyed==1)
	await physics_frame
	dummy.advance(3.0,lab.operator.global_position)
	await physics_frame
	assert(dummy.health==96)
	weapon.ammo = 0
	weapon.reserve = 0
	weapon.advance(1.0,false,Vector2.ZERO)
	assert(not weapon.fire(aim))
	assert(not weapon.request_reload())
	assert(weapon.refill_training_supply())
	assert(weapon.ammo==30 and weapon.reserve==90)
	print("PASS rifle cadence, hit damage, solid cover, reload, target reset and ammo limits")
	assert(RoomProp.impact_material("Medical crate","movable")=="wood")
	assert(RoomProp.impact_material("Tool cart","movable")=="metal")
	assert(RoomProp.impact_material("Wall","fixed")=="stone")
	assert(LabCombat.material_color("metal")!=LabCombat.material_color("wood"))
	assert(weapon.audio.sounds.has("impact_metal") and weapon.audio.sounds.has("impact_wood") and weapon.audio.sounds.has("impact_stone"))
	var impulse_probe := RigidBody2D.new()
	impulse_probe.mass = 2.0
	assert(LabCombat.impact_impulse(impulse_probe,Vector2.RIGHT).is_equal_approx(Vector2(65,0)))
	impulse_probe.linear_velocity = Vector2(LabCombat.MAX_IMPACT_SPEED,0)
	assert(LabCombat.impact_impulse(impulse_probe,Vector2.RIGHT).is_zero_approx())
	impulse_probe.free()
	print("PASS material effects, impact audio, target feedback and capped impulse")
	# Standalone routing and enemy combat regression, independent of art layout.
	var navigation := LabNavigation.new()
	var blocks: Array[Rect2] = [Rect2(96,0,24,96)]
	navigation.rebuild(Vector2(240,240),blocks)
	var route := navigation.route(Vector2(36,36),Vector2(204,36))
	assert(route.size()>4)
	for point in route:
		assert(not blocks[0].grow(LabNavigation.CLEARANCE).has_point(point))
	assert(LabInfected.atlas_rows.size()==48)
	assert(LabInfected.atlas_rows[0]["idle"] is String)
	var cached_atlas := LabInfected.texture_for(0,"idle")
	assert(cached_atlas==LabInfected.texture_for(0,"idle"))
	assert(EnemyAtlasCache.hits>0 and EnemyAtlasCache.bytes<=EnemyAtlasCache.BUDGET_BYTES)
	assert(EnemyAtlasCache.order.size()<=EnemyAtlasCache.MAX_ENTRIES)
	var enemy := LabInfected.new()
	enemy.position = Vector2(2000,2000)
	lab.add_child(enemy)
	assert(enemy.art.texture!=null and enemy.art.hframes==4)
	var direction_set := {}
	for degree in range(360):
		var angle := deg_to_rad(float(degree))
		var index := enemy.nearest_direction(Vector2.from_angle(angle))
		direction_set[index] = true
		assert(absf(angle_difference(angle,float(LabInfected.art_manifest["directions"][index]["angle"])))<=deg_to_rad(4.6))
	assert(direction_set.size()==48)
	var probe_player := CharacterBody2D.new()
	probe_player.position = enemy.position+Vector2(40,0)
	lab.add_child(probe_player)
	var damage_received: Array[int] = [0]
	enemy.attack_landed.connect(func(amount: int): damage_received[0] += amount)
	await physics_frame
	enemy.advance(0.01,probe_player,probe_player.position)
	assert(enemy.windup>0.0 and damage_received[0]==0)
	assert(enemy.animation_clip=="attack" and enemy.art.hframes==6)
	enemy.advance(0.4,probe_player,probe_player.position)
	assert(damage_received[0]==LabInfected.DAMAGE)
	enemy.advance(0.1,probe_player,probe_player.position)
	assert(damage_received[0]==LabInfected.DAMAGE)
	lab.operator.position = enemy.position-Vector2(110,0)
	lab.operator.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	assert(weapon.fire(Vector2.RIGHT))
	assert(weapon.last_collider==enemy and weapon.infected_hits==1)
	assert(enemy.health==48 and enemy.stun>0.0)
	assert(enemy.animation_clip=="hit" and enemy.art.hframes==3)
	assert(enemy.take_hit(48,Vector2.RIGHT) and enemy.health==0)
	assert(not enemy.take_hit(24,Vector2.RIGHT))
	assert(enemy.animation_clip=="death" and enemy.art.hframes==6)
	enemy.advance(0.5,probe_player,probe_player.position)
	assert(enemy.animation_frame==5)
	print("PASS infected atlas sharing, direction lookup and action animation")
	assert(EnemyProfiles.validate_manifest(LabInfected.art_manifest))
	assert(ActorMotion.approach(Vector2.ZERO,Vector2(100,0),0.01,1350,1800,2700).is_equal_approx(Vector2(13.5,0)))
	assert(ActorMotion.approach(Vector2(100,0),Vector2.ZERO,0.01,1350,1800,2700).is_equal_approx(Vector2(82,0)))
	assert(ActorMotion.approach(Vector2(100,0),Vector2(-100,0),0.01,1350,1800,2700).is_equal_approx(Vector2(73,0)))
	assert(absf(ActorMotion.turn(Vector2.RIGHT,Vector2.LEFT,0.01,16.0).angle())<0.17)
	assert(is_equal_approx(ActorMotion.stride_phase(0.0,50.0,0.1,50.0),0.1))
	for family in EnemyProfiles.PROFILES:
		var variant := LabInfected.new()
		variant.configure_family(family)
		lab.add_child(variant)
		variant.moving = true
		variant.refresh_visual(0.0)
		assert(variant.animation_clip==EnemyProfiles.PROFILES[family]["clip"])
		assert(variant.art.hframes==10)
		variant.take_hit(999,Vector2.RIGHT)
		assert(variant.animation_clip==EnemyProfiles.action_clip(family,"death"))
		variant.free()
	assert(EnemyAtlasCache.bytes<=EnemyAtlasCache.BUDGET_BYTES and EnemyAtlasCache.order.size()<=EnemyAtlasCache.MAX_ENTRIES)
	print("PASS shared actor motion and six enemy locomotion contracts")
	var tactical_target := Vector2(300,0)
	var tactical_velocity := Vector2(0,180)
	assert(EnemyProfiles.pursuit_goal("common",Vector2.ZERO,tactical_target,tactical_velocity,1.0)==tactical_target)
	assert(EnemyProfiles.pursuit_goal("brute",Vector2.ZERO,tactical_target,tactical_velocity,1.0)==tactical_target)
	assert(EnemyProfiles.pursuit_goal("runner",Vector2.ZERO,tactical_target,tactical_velocity,1.0).y>40.0)
	assert(EnemyProfiles.pursuit_goal("crawler",Vector2.ZERO,tactical_target,Vector2.ZERO,-1.0).is_equal_approx(Vector2(300,-42)))
	assert(EnemyProfiles.pursuit_goal("crawler",Vector2.ZERO,tactical_target,Vector2.ZERO,1.0).is_equal_approx(Vector2(300,42)))
	for family in EnemyProfiles.PROFILES:
		assert(EnemyProfiles.pursuit_goal(family,Vector2.ZERO,Vector2(45,0),tactical_velocity,1.0)==Vector2(45,0))
		assert(EnemyProfiles.attack_contains(family,Vector2.RIGHT,Vector2(35,0)))
		assert(not EnemyProfiles.attack_contains(family,Vector2.RIGHT,Vector2(-35,0)))
		assert(EnemyProfiles.separated_direction(Vector2.RIGHT,Vector2.UP,family).dot(Vector2.RIGHT)>0.85)
		assert(EnemyProfiles.separated_direction(Vector2.ZERO,Vector2.UP,family)==Vector2.ZERO)
	assert(float(EnemyProfiles.BEHAVIOR["brute"]["hold"])>float(EnemyProfiles.BEHAVIOR["runner"]["hold"]))
	var dodge_enemy := LabInfected.new()
	dodge_enemy.configure_family("runner")
	dodge_enemy.position = Vector2(2400,2400)
	lab.add_child(dodge_enemy)
	var dodge_player := CharacterBody2D.new()
	dodge_player.position = dodge_enemy.position+Vector2(35,0)
	lab.add_child(dodge_player)
	var dodge_damage: Array[int] = [0]
	dodge_enemy.attack_landed.connect(func(amount: int): dodge_damage[0] += amount)
	await physics_frame
	dodge_enemy.advance(0.01,dodge_player,dodge_player.position)
	assert(dodge_enemy.windup>0.0)
	dodge_player.position = dodge_enemy.position-Vector2(35,0)
	await physics_frame
	dodge_enemy.advance(0.30,dodge_player,dodge_player.position)
	assert(dodge_damage[0]==0 and dodge_enemy.attack_misses==1 and dodge_enemy.recovery>0.0)
	dodge_enemy.free()
	dodge_player.free()
	print("PASS individual enemy tactics, flank convergence, bounded steering and dodgeable attacks")
	for family in EnemyProfiles.PROFILES:
		var lock := float(EnemyProfiles.BEHAVIOR[family]["hold"])
		assert(is_equal_approx(EnemyProfiles.recovery_phase(1.0,1.0,lock),1.0))
		assert(EnemyProfiles.recovery_phase(1.0-lock*0.65,1.0,lock)<0.8)
		assert(is_zero_approx(EnemyProfiles.recovery_phase(1.0-lock,1.0,lock)))
	var recovery_probe := LabInfected.new()
	recovery_probe.configure_family("runner")
	recovery_probe.position = Vector2(2400,2400)
	lab.add_child(recovery_probe)
	recovery_probe.recovery = recovery_probe.attack_recovery
	recovery_probe.refresh_visual(0.0)
	assert(recovery_probe.animation_clip=="runner_attack" and recovery_probe.animation_frame==5)
	recovery_probe.recovery -= float(recovery_probe.behavior["hold"])*0.8
	recovery_probe.refresh_visual(0.0)
	assert(recovery_probe.animation_clip=="runner_attack" and recovery_probe.animation_frame<3)
	recovery_probe.direct_route_left = 0.5
	recovery_probe.approach_side = -1.0
	assert(recovery_probe.pursuit_goal(lab.operator)==lab.operator.global_position)
	recovery_probe.direct_route_left = 0.0
	assert(recovery_probe.approach_side==-1.0)
	recovery_probe.windup = recovery_probe.attack_windup
	recovery_probe.moving = true
	recovery_probe.freeze_after_defeat(0.01)
	assert(recovery_probe.animation_clip=="runner_idle" and not recovery_probe.moving and recovery_probe.windup==0.0)
	recovery_probe.free()
	print("PASS attack return, temporary tactical fallback and defeat freeze")
	print("PASS on-demand enemy atlas cache, shared texture and memory limits")
	await physics_frame
	assert(enemy.shape_node.disabled)
	enemy.queue_free()
	probe_player.queue_free()
	lab.operator.position = origin
	lab.operator.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	assert(lab.encounter.start(2))
	assert(lab.encounter.state=="active" and lab.encounter.health==100)
	assert(not lab.encounter.start())
	assert(LabHordeRules.wave_size(1)==3 and LabHordeRules.wave_size(5)==11)
	assert(LabHordeRules.profile(2,1)=="runner" and LabHordeRules.profile(3,4)=="brute")
	assert(LabHordeRules.spawn_interval(20,3)>LabHordeRules.spawn_interval(100,3))
	var runner := LabInfected.new()
	runner.configure_family("runner")
	assert(runner.health==48 and runner.move_speed>LabInfected.SPEED)
	runner.free()
	var brute := LabInfected.new()
	brute.configure_family("brute")
	assert(brute.health==144 and brute.attack_damage==24 and brute.body_scale>1.0)
	brute.free()
	for i in range(3):
		assert(lab.encounter._plan_spawn(),"reachable spawn required")
		assert(lab.encounter.pending_point.distance_to(origin)>=LabHordeRules.MIN_DISTANCE)
		assert(lab.encounter._finish_spawn())
		var spawned: LabInfected = lab.encounter.enemies.back()
		assert(spawned.take_hit(200,Vector2.RIGHT))
		await physics_frame
		await physics_frame
		assert(not spawned.take_hit(200,Vector2.RIGHT))
	lab.encounter._damage(40)
	weapon.reserve = 20
	lab.encounter.advance(0.02)
	assert(lab.encounter.state=="rest" and lab.encounter.health==75 and weapon.reserve==50)
	assert(lab.encounter.kills==3 and not lab.encounter.start())
	lab.encounter.advance(LabHordeRules.INTERMISSION)
	assert(lab.encounter.wave==2 and lab.encounter.wave_total==5)
	assert(lab.encounter._plan_spawn())
	assert(lab.encounter._finish_spawn())
	lab.encounter._damage(100)
	assert(lab.encounter.state=="lost" and lab.encounter.health==0)
	assert(lab.encounter.start(1) and lab.encounter.kills==0 and weapon.ammo==30 and weapon.reserve==90)
	print("PASS horde profiles, safe spawn, adaptive pacing, wave progression, rewards and restart")
	print("PASS infected navigation, windup, cooldown, damage, stagger and death")
	# Arsenal tests: independent magazines, cancellation, melee and grenade cover.
	assert(weapon.switch_weapon("pistol") and weapon.ammo==12 and weapon.reserve==48)
	weapon.ammo = 5
	assert(weapon.request_reload())
	assert(weapon.switch_weapon("shotgun") and weapon.reload_left==0.0 and weapon.ammo==6)
	assert(weapon.switch_weapon("pistol") and weapon.ammo==5 and weapon.reserve==48)
	assert(weapon.switch_weapon("rifle") and weapon.ammo==30 and weapon.reserve==90)
	assert(weapon.switch_weapon("knife") and weapon.is_melee() and not weapon.request_reload())
	weapon.advance(0.4,false,Vector2.ZERO)
	lab.operator.position = Vector2(2400,2400)
	lab.operator.reset_physics_interpolation()
	var melee_target := LabInfected.new()
	melee_target.position = lab.operator.position+Vector2(50,0)
	lab.add_child(melee_target)
	await physics_frame
	await physics_frame
	assert(weapon.fire(Vector2.RIGHT))
	assert(melee_target.health==36 and weapon.ammo==0 and weapon.reserve==0)
	assert(not weapon.fire(Vector2.RIGHT))
	melee_target.queue_free()
	await physics_frame
	await physics_frame
	assert(weapon.switch_weapon("shotgun"))
	weapon.advance(0.8,false,Vector2.ZERO)
	var pellet_target := LabInfected.new()
	pellet_target.configure_family("brute")
	pellet_target.position = lab.operator.position+Vector2(90,0)
	lab.add_child(pellet_target)
	await physics_frame
	await physics_frame
	weapon.effects.clear()
	assert(weapon.fire(Vector2.RIGHT) and weapon.ammo==5)
	assert(weapon.effects.size()==5 and pellet_target.health==54)
	pellet_target.queue_free()
	await physics_frame
	await physics_frame
	var blast_target := LabInfected.new()
	blast_target.position = lab.operator.position+Vector2(LabArsenal.GRENADE_THROW,0)
	lab.add_child(blast_target)
	await physics_frame
	await physics_frame
	assert(weapon.throw_grenade(Vector2.RIGHT) and weapon.grenade_count==2)
	weapon.advance(0.4,false,Vector2.ZERO)
	assert(blast_target.health==72)
	weapon.advance(0.5,false,Vector2.ZERO)
	assert(blast_target.health==0 and weapon.grenades.is_empty())
	blast_target.queue_free()
	await physics_frame
	await physics_frame
	var shielded_target := LabInfected.new()
	shielded_target.position = lab.operator.position+Vector2(LabArsenal.GRENADE_THROW+65.0,0)
	lab.add_child(shielded_target)
	var blast_cover := StaticBody2D.new()
	blast_cover.collision_layer = 1
	blast_cover.collision_mask = 0
	blast_cover.position = lab.operator.position+Vector2(LabArsenal.GRENADE_THROW+32.0,0)
	var blast_shape := CollisionShape2D.new()
	var blast_rectangle := RectangleShape2D.new()
	blast_rectangle.size = Vector2(12,80)
	blast_shape.shape = blast_rectangle
	blast_cover.add_child(blast_shape)
	lab.add_child(blast_cover)
	await physics_frame
	await physics_frame
	assert(weapon.throw_grenade(Vector2.RIGHT) and weapon.grenade_count==1)
	weapon.advance(1.0,false,Vector2.ZERO)
	assert(shielded_target.health==72,"blast cannot penetrate solid cover")
	shielded_target.queue_free()
	blast_cover.queue_free()
	weapon.reset_encounter_supply()
	assert(weapon.weapon_id=="rifle" and weapon.grenade_count==3 and weapon.ammo==30)
	assert(weapon.audio.has_sound("pistol") and weapon.audio.has_sound("shotgun") and weapon.audio.has_sound("grenade"))
	if weapon.audio.recorded.has("pistol"):
		assert(not weapon.audio.sounds.has("pistol"),"Recorded gunfire must replace synthetic fallback")
		var voice_index: int = weapon.audio.cursor
		weapon.audio.play_sound("pistol")
		assert(weapon.audio.voices[voice_index].stream in weapon.audio.recorded["pistol"],"Playback must use a recorded sample")
	print("PASS arsenal slots, reload cancellation, melee, pellets, grenade cover and supply reset")
	# First real room transition, shared actor and ammunition preservation.
	var manager: LabRoomManager = lab.room_manager
	assert(manager.run.current_id=="reception")
	assert(LabRoomCatalog.validate_graph())
	assert(LabRoomCatalog.next_rooms("reception")==["triage","pharmacy"])
	assert(not manager.request_transition("triage"),"active combat cannot be skipped")
	assert(not manager.request_transition("missing"))
	lab.encounter.state = "won"
	lab.encounter.health = 57
	assert(weapon.switch_weapon("pistol"))
	weapon.ammo = 7
	weapon.reserve = 19
	weapon.grenade_count = 1
	var snapshot := weapon.snapshot_supply()
	var previous_room: WeakRef = weakref(lab.room_root) as WeakRef
	assert(previous_room!=null and previous_room.get_ref()==lab.room_root)
	var old_operator: LabOperator = lab.operator
	lab.operator.position = lab.door.body.position+Vector2(0,70)
	lab.operator.reset_physics_interpolation()
	assert(lab.door.toggle_door())
	lab.door.advance(0.6)
	await physics_frame
	assert(lab._show_route_choice())
	assert(lab.route_buttons.size()==2 and lab.route_confirm.disabled)
	lab._choose_route("pharmacy")
	assert(lab.route_selected=="pharmacy" and not lab.route_confirm.disabled)
	lab._cancel_route()
	assert(not lab.route_panel.visible and lab.sticks.is_processing_input())
	assert(lab._show_route_choice())
	lab._choose_route("triage")
	lab._confirm_route()
	assert(manager.transitioning)
	assert(not manager.request_transition("triage"))
	assert(not manager.request_transition("pharmacy"))
	assert(not lab.sticks.is_processing_input() and lab.loading_label.visible)
	var deadline: int = Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
	while manager.transitioning and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(not manager.transitioning and manager.error_text.is_empty())
	await process_frame
	await physics_frame
	assert(manager.run.current_id=="triage" and manager.run.visited==["reception","triage"])
	assert(previous_room.get_ref()==null and lab.room_root.name=="Room_triage")
	assert(lab.operator==old_operator and lab.combat==weapon)
	assert(lab.encounter.health==57 and weapon.snapshot_supply()==snapshot)
	assert(lab.collider_count==20 and lab.door==null)
	assert(lab.sticks.is_processing_input() and not lab.loading_label.visible)
	assert(lab.camera.limit_right==int(lab.world_size.x) and lab.camera.limit_bottom==int(lab.world_size.y))
	assert(weapon.grenades.is_empty() and weapon.explosions.is_empty())
	assert(not manager.request_transition("reception"))
	assert(lab.encounter.start(1,false))
	assert(lab.encounter.health==57 and weapon.snapshot_supply()==snapshot)
	assert(lab.encounter._plan_spawn(),"triage must provide a reachable spawn")
	assert(lab.encounter._finish_spawn() and lab.encounter.alive_count()==1)
	assert(lab.room_root.is_ancestor_of(lab.encounter.enemies[0]))
	assert(not manager.request_transition("reception"))
	print("PASS real room transition, previous room freed, actor and supply preserved, no return")
	assert(manager.run.can_visit("pharmacy") and manager.run.can_visit("security") and manager.run.can_visit("generators"))
	lab.queue_free()
	await process_frame
	await process_frame
	# Independent fresh run chooses the other actual destination through the same UI.
	var second_lab = scene.instantiate()
	second_lab.compact_fixture = true
	second_lab.checkpoint_enabled = false
	root.add_child(second_lab)
	await process_frame
	second_lab.set_physics_process(false)
	var second_manager: LabRoomManager = second_lab.room_manager
	var second_weapon: LabCombat = second_lab.combat
	second_lab.encounter.state = "won"
	second_lab.encounter.health = 48
	second_weapon.ammo = 13
	second_weapon.reserve = 17
	var second_snapshot: Dictionary = second_weapon.snapshot_supply()
	second_lab.operator.position = second_lab.door.body.position+Vector2(0,70)
	second_lab.operator.reset_physics_interpolation()
	assert(second_lab.door.toggle_door())
	second_lab.door.advance(0.6)
	await physics_frame
	assert(second_lab._show_route_choice())
	second_lab._choose_route("pharmacy")
	second_lab._confirm_route()
	assert(second_manager.transitioning)
	var second_deadline: int = Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
	while second_manager.transitioning and Time.get_ticks_msec()<second_deadline:
		await process_frame
	assert(not second_manager.transitioning and second_manager.error_text.is_empty())
	await process_frame
	await physics_frame
	assert(second_manager.run.current_id=="pharmacy" and second_manager.run.visited==["reception","pharmacy"])
	assert(second_lab.collider_count==20 and second_weapon.snapshot_supply()==second_snapshot)
	assert(second_lab.encounter.health==48 and not second_manager.run.can_visit("triage"))
	assert(second_lab.encounter.start(1,false))
	assert(second_lab.encounter._plan_spawn() and second_lab.encounter._finish_spawn())
	second_lab.encounter.state = "won"
	second_lab._apply_room_reward()
	assert(second_lab.encounter.health==73)
	second_lab._apply_room_reward()
	assert(second_lab.encounter.health==73 and second_manager.run.claimed_rewards==["pharmacy"])
	assert(not second_manager.request_transition("reception"))
	print("PASS two selectable routes, both loaded, irreversible choice and one-time pharmacy reward")
	# Pharmacy alternative: ward has its own props and preserves the current run.
	var ward_before: Dictionary = second_weapon.snapshot_supply()
	assert(second_manager.request_transition("ward"))
	var ward_deadline := Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
	while second_manager.transitioning and Time.get_ticks_msec()<ward_deadline:
		await process_frame
	assert(not second_manager.transitioning and second_manager.error_text.is_empty())
	await physics_frame
	assert(second_manager.run.current_id=="ward" and second_lab.collider_count>=60)
	assert(second_lab.world_size==Vector2(4800,3120))
	assert(second_lab.chunk_stream!=null and second_lab.chunk_stream.entries.size()==24)
	assert(second_lab.chunk_stream.resident.size()<24 and second_lab.spawn_portals.size()==10)
	var stream: LabChunkStream = second_lab.chunk_stream
	# Manual camera traversal must not compete with the real camera's process callback.
	second_lab.set_process(false)
	var visuals: LabPropStream = second_lab.prop_stream
	assert(visuals!=null and visuals.props.size()>40 and visuals.resident_count<visuals.props.size())
	var original_visuals := visuals.resident_count
	var original_colliders: int = second_lab.collider_count
	var initial_loads := stream.load_count
	var stream_deadline := Time.get_ticks_msec()+10000
	while (not stream.view_ready(Vector2(850,650),Vector2(1280,720)) or not visuals.view_ready(Vector2(850,650),Vector2(1280,720))) and Time.get_ticks_msec()<stream_deadline:
		stream.update_view(Vector2(850,650),Vector2(1280,720))
		visuals.update_view(Vector2(850,650),Vector2(1280,720))
		await process_frame
	assert(stream.view_ready(Vector2(850,650),Vector2(1280,720)) and stream.load_count>initial_loads and stream.release_count>0)
	assert(stream.resident.size()<24)
	assert(visuals.view_ready(Vector2(850,650),Vector2(1280,720)))
	assert(visuals.load_count>original_visuals and visuals.release_count>0 and visuals.resident_count<visuals.props.size())
	assert(second_lab.collider_count==original_colliders)
	for prop in visuals.props:
		assert(prop.shape_node.shape!=null and not prop.shape_node.disabled)
	var return_deadline := Time.get_ticks_msec()+10000
	while not visuals.view_ready(Vector2(2400,2720),Vector2(1280,720)) and Time.get_ticks_msec()<return_deadline:
		visuals.update_view(Vector2(2400,2720),Vector2(1280,720))
		await process_frame
	assert(visuals.view_ready(Vector2(2400,2720),Vector2(1280,720)))
	print("PASS static prop texture streaming, return traversal and persistent collision")
	second_lab.set_process(true)
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.ZERO,"")>LabOperator.tactical_speed(Vector2.UP,Vector2.UP,""))
	assert(LabOperator.tactical_speed(Vector2.DOWN,Vector2.UP,"")<LabOperator.tactical_speed(Vector2.RIGHT,Vector2.UP,""))
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.UP,"reload")<LabOperator.tactical_speed(Vector2.UP,Vector2.UP,""))
	print("PASS large ward chunk streaming, eviction and tactical movement")
	assert(second_lab.encounter.health==73 and second_weapon.snapshot_supply()==ward_before)
	assert(second_lab.encounter.start(1,false))
	assert(second_lab.encounter._plan_spawn() and second_lab.encounter.pending_from_portal)
	assert(second_lab.encounter._finish_spawn())
	var emerging: LabInfected = second_lab.encounter.enemies.back()
	assert(emerging.emerge_left>0.0 and emerging.art.modulate.a<0.1)
	emerging.advance(LabInfected.EMERGE_DURATION,second_lab.operator,second_lab.operator.position)
	assert(emerging.emerge_left==0.0 and is_equal_approx(emerging.art.modulate.a,1.0))
	print("PASS physical entrance spawn and attack lock during emergence")
	var visual_count := emerging.visual_updates
	var life_before := emerging.health
	emerging.set_visual_active(false)
	emerging.refresh_visual(0.1)
	assert(emerging.art.texture==null and emerging.visual_updates==visual_count)
	assert(emerging.take_hit(1,Vector2.RIGHT) and emerging.health==life_before-1)
	assert(emerging.collision_layer==16 and emerging.visual_updates==visual_count)
	emerging.set_visual_active(true)
	assert(emerging.art.texture!=null and emerging.animation_clip=="hit")
	print("PASS offscreen infected render suspension without gameplay suspension")
	second_lab.encounter.state = "won"
	second_lab._apply_room_reward()
	second_lab._apply_room_reward()
	assert(second_lab.encounter.health==88 and second_manager.run.claimed_rewards.has("ward"))
	assert(second_manager.request_transition("laboratory"))
	var evidence_deadline := Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
	while second_manager.transitioning and Time.get_ticks_msec()<evidence_deadline:
		await process_frame
	assert(not second_manager.transitioning and second_manager.error_text.is_empty())
	await physics_frame
	assert(second_manager.run.current_id=="laboratory" and second_lab.collider_count==20)
	assert(second_manager.run.visited==["reception","pharmacy","ward","laboratory"])
	assert(second_lab.encounter.health==88 and second_weapon.snapshot_supply()==ward_before)
	assert(second_lab.power_console!=null and not second_lab._begin_current_encounter())
	second_lab.operator.position = second_lab.power_console.body.position+Vector2(0,90)
	second_lab.operator.reset_physics_interpolation()
	await physics_frame
	assert(second_lab._activate_power() and second_lab.encounter.total_waves==2)
	assert(not second_lab._activate_power() and not second_manager.request_transition("ward"))
	assert(second_lab.encounter._plan_spawn() and second_lab.encounter._finish_spawn())
	print("PASS ward alternative, evidence terminal defense, supply preservation and irreversible route")
	second_lab.queue_free()
	await process_frame
	await process_frame
	# Isolated persistent checkpoint integration; never touches player saves.
	var save_path: String = "user://checkpoint_test_%d" % Time.get_ticks_msec()
	var persisted = scene.instantiate()
	persisted.compact_fixture = true
	persisted.checkpoint_path = save_path
	root.add_child(persisted)
	await process_frame
	persisted.set_physics_process(false)
	assert(persisted.checkpoint.generation==1 and persisted.saved_boundary=="idle")
	var persistent_manager: LabRoomManager = persisted.room_manager
	var persistent_weapon: LabCombat = persisted.combat
	persisted.encounter.state = "won"
	persisted.encounter.health = 46
	assert(persistent_weapon.switch_weapon("pistol"))
	persistent_weapon.ammo = 4
	persistent_weapon.reserve = 9
	persistent_weapon.grenade_count = 1
	var expected_supply: Dictionary = persistent_weapon.snapshot_supply()
	assert(persistent_manager.request_transition("pharmacy"))
	var persist_deadline: int = Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
	while persistent_manager.transitioning and Time.get_ticks_msec()<persist_deadline:
		await process_frame
	assert(not persistent_manager.transitioning and persistent_manager.error_text.is_empty())
	assert(persistent_manager.run.current_id=="pharmacy")
	var saved: Dictionary = persisted.checkpoint.read_latest()
	assert(saved["current_id"]=="pharmacy" and saved["status"]=="idle" and saved["health"]==46)
	assert(saved["visited"]==["reception","pharmacy"])
	assert(not persistent_manager.run.can_visit("reception"))
	persisted.queue_free()
	await process_frame
	await process_frame
	var restored_lab = scene.instantiate()
	restored_lab.compact_fixture = true
	restored_lab.checkpoint_path = save_path
	root.add_child(restored_lab)
	await process_frame
	restored_lab.set_physics_process(false)
	assert(restored_lab.room_manager.run.current_id=="pharmacy" and restored_lab.room_root.name=="Room_pharmacy")
	assert(restored_lab.encounter.health==46 and restored_lab.combat.snapshot_supply()==expected_supply)
	assert(restored_lab.encounter.state=="idle")
	restored_lab.encounter.state = "won"
	restored_lab._apply_room_reward()
	assert(restored_lab.encounter.health==71 and restored_lab._save_boundary("won"))
	restored_lab.queue_free()
	await process_frame
	await process_frame
	var completed = scene.instantiate()
	completed.compact_fixture = true
	completed.checkpoint_path = save_path
	root.add_child(completed)
	await process_frame
	completed.set_physics_process(false)
	assert(completed.encounter.state=="won" and completed.encounter.health==71)
	completed._apply_room_reward()
	assert(completed.encounter.health==71 and completed.room_manager.run.claimed_rewards==["reception","pharmacy"])
	# Invalid paths, ammunition and missing reward markers are rejected.
	var store: LabCheckpoint = completed.checkpoint
	var good: Dictionary = store.read_latest()
	var invalid: Dictionary = good.duplicate(true)
	invalid["visited"] = ["reception","pharmacy","reception"]
	assert(not LabCheckpoint.valid_payload(invalid) and not store.write(invalid))
	invalid = good.duplicate(true)
	invalid["arsenal"]["inventory"]["pistol"]["ammo"] = 999
	assert(not store.write(invalid))
	invalid = good.duplicate(true)
	invalid["claimed_rewards"] = []
	assert(not store.write(invalid))
	# Interrupted temporary write must not shadow a committed save.
	var interrupted: FileAccess = FileAccess.open(store._slot(posmod(store.generation+1,2))+".tmp",FileAccess.WRITE)
	assert(interrupted!=null)
	interrupted.store_string("{partial")
	interrupted.close()
	assert(store.read_latest()["status"]=="won")
	# Keep two valid won snapshots, then corrupt the newest and recover the backup.
	assert(store.write(good))
	var corrupt: FileAccess = FileAccess.open(store._slot(posmod(store.generation,2)),FileAccess.WRITE)
	assert(corrupt!=null)
	corrupt.store_string("{corrupt")
	corrupt.close()
	var fallback: Dictionary = store.read_latest()
	assert(store.recovered and fallback["status"]=="won" and fallback["health"]==71)
	# A terminal defeat record survives restart and is not converted into a live run.
	completed.encounter.state = "lost"
	completed.encounter.health = 0
	assert(completed._save_boundary("lost"))
	assert(store.read_latest()["status"]=="lost")
	completed.queue_free()
	await process_frame
	await process_frame
	var defeated = scene.instantiate()
	defeated.compact_fixture = true
	defeated.checkpoint_path = save_path
	root.add_child(defeated)
	await process_frame
	defeated.set_physics_process(false)
	assert(defeated.encounter.state=="lost" and defeated.encounter.health==0)
	assert(defeated._prepare_new_run())
	var fresh: Dictionary = defeated.checkpoint.read_latest()
	assert(fresh["current_id"]=="reception" and fresh["health"]==100 and fresh["status"]=="idle")
	assert(fresh["visited"]==["reception"] and fresh["claimed_rewards"].is_empty())
	defeated.queue_free()
	await process_frame
	for index in range(2):
		for suffix in ["",".tmp"]:
			var path: String = save_path+"/slot_%d.json" % index+suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("PASS durable checkpoints, both slots, restart, reward, corruption recovery and defeat")
	# Full route from reception through triage, security and generator defense.
	var campaign = scene.instantiate()
	campaign.compact_fixture = true
	campaign.checkpoint_enabled = false
	root.add_child(campaign)
	await process_frame
	campaign.set_physics_process(false)
	var campaign_manager: LabRoomManager = campaign.room_manager
	assert(LabRoomCatalog.validate_graph() and LabRoomCatalog.ROOMS.size()==7)
	for destination in ["triage","security","generators"]:
		campaign.encounter.state = "won"
		campaign.encounter.health = 70
		campaign._apply_room_reward()
		var old_room: WeakRef = weakref(campaign.room_root) as WeakRef
		if campaign.door!=null:
			campaign.operator.position = campaign.door.body.position+Vector2(0,70)
			assert(campaign.door.toggle_door())
			campaign.door.advance(0.6)
		else:
			campaign.operator.position = campaign.service_exit.body.position+Vector2(110,40)
		campaign.operator.reset_physics_interpolation()
		await physics_frame
		assert(campaign._show_route_choice())
		assert(campaign.route_buttons.has(destination))
		campaign._choose_route(destination)
		campaign._confirm_route()
		assert(campaign_manager.transitioning)
		var transition_deadline: int = Time.get_ticks_msec()+LabRoomManager.LOAD_TIMEOUT_MS+5000
		while campaign_manager.transitioning and Time.get_ticks_msec()<transition_deadline:
			await process_frame
		assert(not campaign_manager.transitioning and campaign_manager.error_text.is_empty())
		await process_frame
		await physics_frame
		assert(old_room.get_ref()==null and campaign_manager.run.current_id==destination)
		assert(campaign.targets.is_empty() and campaign.collider_count==20)
	assert(campaign_manager.completed_transitions==3)
	assert(campaign_manager.run.visited==["reception","triage","security","generators"])
	assert(campaign.encounter.armor==60)
	assert(campaign.power_console!=null and not campaign.power_activated)
	assert(not campaign._begin_current_encounter())
	assert(not campaign._activate_power())
	campaign.operator.position = campaign.power_console.body.position+Vector2(0,90)
	campaign.operator.reset_physics_interpolation()
	await physics_frame
	assert(campaign._activate_power() and campaign.encounter.total_waves==2)
	assert(not campaign._activate_power())
	campaign.encounter._damage(20)
	assert(campaign.encounter.armor==47 and campaign.encounter.health==63)
	assert(campaign.encounter._plan_spawn() and campaign.encounter._finish_spawn())
	assert(not campaign_manager.request_transition("reception"))
	var armor_state := LabRunState.new()
	armor_state.arsenal = LabCombat.initial_supply()
	armor_state.armor = 47
	var armor_payload := armor_state.serialize("idle")
	assert(LabCheckpoint.valid_payload(armor_payload))
	var armor_restored := LabRunState.new()
	assert(armor_restored.restore(armor_payload) and armor_restored.armor==47)
	armor_payload.erase("armor")
	assert(armor_restored.restore(armor_payload) and armor_restored.armor==0,"older checkpoints migrate")
	var sample := LabDiagnostics.new()
	assert(sample.sample(1.0) and sample.fps==1.0)
	assert(not sample.caption(10).is_empty())
	# Stress local room cleanup independently of irreversible player routes.
	var max_nodes := 0
	var min_nodes := 2147483647
	for i in range(50):
		var room_id: String = "security" if i%2==0 else "generators"
		var manifest := LabRoomCatalog.read_manifest(room_id,true)
		assert(not manifest.is_empty())
		var retired: WeakRef = weakref(campaign.room_root) as WeakRef
		campaign._replace_room(room_id,manifest,70)
		await process_frame
		await process_frame
		assert(retired.get_ref()==null and campaign.collider_count==20 and campaign.room_root.get_child_count()==22)
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if i>=4:
			max_nodes = maxi(max_nodes,nodes)
			min_nodes = mini(min_nodes,nodes)
	assert(max_nodes-min_nodes<=20,"room nodes must not grow with transitions")
	print("PASS seven-room campaign, armor, generator activation and repeated room cleanup")
	# Navigation connectivity must agree with A* even across a sealed barrier.
	var stress_nav := LabNavigation.new()
	var stress_blocks: Array[Rect2] = [Rect2(300,0,24,720)]
	stress_nav.rebuild(Vector2(720,720),stress_blocks)
	var revision_before := stress_nav.revision
	stress_nav.rebuild(Vector2(720,720),stress_blocks)
	assert(stress_nav.revision==revision_before)
	var spawn_origin := Vector2(120,360)
	var query_before := stress_nav.route_queries
	var candidates := stress_nav.spawn_candidates(spawn_origin)
	assert(not candidates.is_empty() and stress_nav.route_queries==query_before)
	var floods_before := stress_nav.flood_runs
	stress_nav.spawn_candidates(Vector2(144,360))
	assert(stress_nav.flood_runs==floods_before)
	stress_nav.spawn_candidates(Vector2(600,360))
	assert(stress_nav.flood_runs==floods_before+1)
	for candidate in candidates:
		assert(candidate.x<300.0 and not stress_nav.route(candidate,spawn_origin).is_empty())
	stress_blocks.clear()
	stress_nav.rebuild(Vector2(720,720),stress_blocks)
	assert(stress_nav.revision==revision_before+1)
	assert(not stress_nav.route(Vector2(120,360),Vector2(600,360)).is_empty())
	# Validate spatial buckets against an exhaustive reference, including dead actors
	# and negative coordinates, then exercise all six enemy families in a live swarm.
	var crowd := HordeSpatial.new()
	var crowd_points: Array[Vector2] = []
	var crowd_radii: Array[float] = []
	for i in range(64):
		crowd_points.append(Vector2(float(i%8)*40.0-160.0,float(i/8)*40.0-160.0))
		crowd_radii.append(19.2 if i%3==0 else (0.0 if i%11==0 else 15.0))
	crowd.rebuild(crowd_points,crowd_radii)
	var bucket_results: Array[Vector2] = []
	for i in range(crowd_points.size()):
		bucket_results.append(crowd.separation(i))
	var spatial_checks := crowd.comparisons
	assert(spatial_checks<64*63/2)
	for i in range(crowd_points.size()):
		var exact := Vector2.ZERO
		if crowd_radii[i]>0.0:
			for j in range(crowd_points.size()):
				exact += crowd.contribution(i,j)
		assert(bucket_results[i].distance_to(exact.limit_length(1.0))<0.0001)
	var swarm: Array[LabInfected] = []
	var swarm_target := CharacterBody2D.new()
	swarm_target.position = Vector2(3500,3500)
	campaign.add_child(swarm_target)
	var families := ["common","runner","brute","limper","dragger","crawler"]
	for i in range(LabHordeRules.STRESS_CAP):
		var actor := LabInfected.new()
		actor.configure_family(families[i%families.size()])
		actor.position = swarm_target.position+Vector2.from_angle(TAU*float(i)/float(LabHordeRules.STRESS_CAP))*240.0
		campaign.add_child(actor)
		swarm.append(actor)
	await physics_frame
	var started_us := Time.get_ticks_usec()
	var max_step_us := 0
	for tick in range(90):
		var step_us := Time.get_ticks_usec()
		crowd_points = []
		crowd_radii = []
		for actor in swarm:
			crowd_points.append(actor.global_position)
			crowd_radii.append(LabInfected.RADIUS*actor.body_scale)
		crowd.rebuild(crowd_points,crowd_radii)
		for i in range(swarm.size()):
			var actor := swarm[i]
			var before_position := actor.position
			actor.separation = crowd.separation(i)
			actor.advance(1.0/60.0,swarm_target,swarm_target.position)
			assert(actor.position.distance_to(before_position)<12.0,"unexpected displacement in crowd")
		max_step_us = maxi(max_step_us,Time.get_ticks_usec()-step_us)
		await physics_frame
	var approached := 0
	for actor in swarm:
		if actor.position.distance_to(swarm_target.position)<220.0:
			approached += 1
		actor.queue_free()
	assert(approached>=18)
	swarm_target.queue_free()
	await process_frame
	await process_frame
	assert(EnemyAtlasCache.bytes<=EnemyAtlasCache.BUDGET_BYTES)
	print("Horde stress (headless, not Android FPS): 24 actors, 90 ticks, elapsed_us=",Time.get_ticks_usec()-started_us," max_simulation_step_us=",max_step_us," spatial_checks_64=",spatial_checks)
	print("PASS horde spatial equivalence, cached connectivity and 24-actor simulation")
	campaign.queue_free()
	await process_frame
	var opening = scene.instantiate()
	opening.checkpoint_enabled = false
	root.add_child(opening)
	await process_frame
	opening.set_physics_process(false)
	assert(opening.ready_for_test,"Production startup did not complete")
	assert(opening.world_size==Vector2(4800,3120),"Production map dimensions changed")
	assert(opening.collider_count>=70 and opening.targets.is_empty() and opening.door==null and opening.service_exit!=null)
	assert(opening.chunk_stream.entries.size()==24 and opening.prop_stream.props.size()>40 and opening.spawn_portals.size()==10)
	assert(is_equal_approx(opening.camera.zoom.x,LabTestPolicy.VIEW_ZOOM))
	assert(not opening.encounter_button.visible)
	# The headless fixture camera may not have settled yet. Explicitly prime
	# the wider viewport before testing automatic countdown.
	var wide_view: Vector2 = opening.get_viewport().get_visible_rect().size/opening.camera.zoom
	var center: Vector2 = opening.camera.get_screen_center_position()
	var ready_deadline := Time.get_ticks_msec()+10000
	while (not opening.chunk_stream.view_ready(center,wide_view) or not opening.prop_stream.view_ready(center,wide_view)) and Time.get_ticks_msec()<ready_deadline:
		opening.chunk_stream.update_view(center,wide_view)
		opening.prop_stream.update_view(center,wide_view)
		await process_frame
	assert(opening.chunk_stream.view_ready(center,wide_view) and opening.prop_stream.view_ready(center,wide_view))
	opening._advance_automatic_encounter(LabTestPolicy.PREPARATION+0.1)
	assert(opening.encounter.state=="active" and opening.encounter.total_waves==2)
	print("PASS automatic encounter and expanded camera with loaded sectors")
	assert(opening.encounter._plan_spawn() and opening.encounter.pending_from_portal and opening.encounter._finish_spawn())
	opening.encounter.state = "won"
	opening._apply_room_reward()
	opening.operator.position = opening.service_exit.body.position+Vector2(0,90)
	opening.operator.reset_physics_interpolation()
	await physics_frame
	assert(opening._show_route_choice() and opening.route_buttons.has("triage") and opening.route_buttons.has("pharmacy"))
	assert(opening.operator.frames.size()==48)
	var new_texture: Texture2D = opening.operator.get_atlas(0,"upper","idle")
	assert("military_v2_" in new_texture.resource_path)
	for index in range(48):
		for layer in ["upper","lower"]:
			for clip in opening.operator.frames[index][layer]:
				var path := str(opening.operator.frames[index][layer][clip])
				assert("military_v2_" in path and ResourceLoader.exists(path,"Texture2D"))
	opening.operator.update_animation(0.1,Vector2.RIGHT*120.0,Vector2.UP)
	assert(opening.operator.strafing and opening.operator.lower_clip=="strafe_right")
	opening.operator.begin_action("fire",0.12)
	assert(opening.operator.upper_clip=="fire" and opening.operator.muzzle_global().is_finite())
	print("PASS production military operator V2, expanded atlases, lateral gait and muzzle")
	opening.queue_free()
	await process_frame
	# Reset scope: only our isolated campaign slot files, not other local data.
	var reset_dir := "user://reset_test_%d" % Time.get_ticks_msec()
	var reset_store := LabCheckpoint.new(reset_dir)
	var reset_run := LabRunState.new()
	reset_run.arsenal = LabCombat.initial_supply()
	assert(reset_store.write(reset_run.serialize("idle")))
	var unrelated := reset_dir+"/keep.txt"
	var keep := FileAccess.open(unrelated,FileAccess.WRITE)
	keep.store_string("keep")
	keep.close()
	assert(reset_store.clear_campaign() and reset_store.read_latest().is_empty() and FileAccess.file_exists(unrelated))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(unrelated))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(reset_dir))
	print("PASS narrow campaign reset preserves unrelated files")
	print("PASS real production opening, ninefold scale, no training targets, physical spawn and route selection")
	for id in LabRoomCatalog.ROOMS:
		var macro: Dictionary = LabRoomCatalog.read_manifest(str(id))
		assert(not macro.is_empty(),"Missing production sector "+str(id))
		var problem := LabRoomCatalog.production_contract_error(macro)
		assert(problem.is_empty(),str(id)+": "+problem)
		print("PASS production sector ",id," dimensions=",macro["size"]," chunks=",macro["chunks"].size()," entrances=",macro["portals"].size())
	print("PASS all seven production rooms use large streamed sectors")
	quit(0)
