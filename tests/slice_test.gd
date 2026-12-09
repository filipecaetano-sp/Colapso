extends SceneTree
const Profile = preload("res://systems/profile.gd")
const Weapons = preload("res://systems/weapons.gd")
const Director = preload("res://systems/survival_director.gd")
const PATH := "user://slice_test.cfg"
func _initialize() -> void:
	call_deferred("_run")
func fail(message: String) -> void:
	push_error("FAIL slice: "+message)
	quit(1)
func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	root.size = Vector2i(1280,720)
	var scene = load("res://scenes/mission.tscn").instantiate()
	scene.profile_path = PATH
	root.add_child(scene)
	scene.set_physics_process(false)
	await physics_frame
	if OS.get_environment("COLAPSO_REQUIRE_SURVIVOR")=="1":
		var sequences: Dictionary = scene.player.art.survivor_frames
		if sequences.size()!=17:
			fail("licensed survivor sequences unavailable")
			return
		var frame_total := 0
		for key in sequences:
			var frames: Array = sequences[key]
			var expected := 1 if key=="survivor_feet_idle" else (3 if key.ends_with("_shoot") else (15 if key.ends_with("_reload") else 8))
			if frames.size()!=expected:
				fail("incomplete survivor sequence "+key)
				return
			for frame in frames:
				if not frame is Texture2D or frame.get_width()<=0 or frame.get_height()<=0:
					fail("invalid survivor texture "+key)
					return
			frame_total += frames.size()
		if frame_total!=135:
			fail("incorrect survivor frame total")
			return
		print("PASS 0.9 licensed survivor: 17 sequences, 135 textures")
	var art_script = preload("res://systems/actor_art.gd")
	if art_script.foot_state(Vector2.ZERO,0.0)!="idle" or art_script.foot_state(Vector2.DOWN,0.0)!="strafe_right" or art_script.foot_state(Vector2.UP,0.0)!="strafe_left" or art_script.foot_state(Vector2.LEFT,0.0)!="walk" or art_script.foot_state(Vector2.RIGHT,0.0)!="run":
		fail("directional foot animation selection")
		return
	if scene.level.doors.size()!=2 or scene.level.path_between(Vector2(115,640),Vector2(1080,550)).is_empty():
		fail("level and navigation")
		return
	if not scene.level.path_between(Vector2(115,640),Vector2(1300,640)).is_empty():
		fail("closed sector boundary")
		return
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	var stick_transform: Transform2D = scene.controls.get_global_transform_with_canvas()
	var left_center: Vector2 = scene.controls.stick_center(0)
	var right_center: Vector2 = scene.controls.stick_center(1)
	touch.position = stick_transform*left_center
	scene.controls._unhandled_input(touch)
	touch.index = 2
	touch.position = stick_transform*right_center
	scene.controls._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = stick_transform*(left_center+Vector2.RIGHT*scene.controls.RADIUS)
	scene.controls._unhandled_input(drag)
	drag.index = 2
	drag.position = stick_transform*(right_center+Vector2.UP*scene.controls.RADIUS)
	scene.controls._unhandled_input(drag)
	if scene.controls.movement.x<0.9 or scene.controls.aim.y> -0.9 or not scene.controls.aiming:
		fail("independent multitouch axes")
		return
	var center_right: Vector2 = scene.controls.right_origin
	drag.position = stick_transform*(center_right+Vector2.RIGHT*scene.controls.RADIUS*0.45)
	scene.controls._input(drag)
	if scene.controls.aiming or not scene.controls.aim.is_equal_approx(Vector2.RIGHT):
		fail("inner aim ring stops firing without losing aim")
		return
	drag.position = stick_transform*(center_right+Vector2.RIGHT*scene.controls.RADIUS*0.85)
	scene.controls._input(drag)
	if not scene.controls.aiming:
		fail("outer ring fires")
		return
	drag.position = stick_transform*(center_right+Vector2.RIGHT*scene.controls.RADIUS*0.65)
	scene.controls._input(drag)
	if not scene.controls.aiming:
		fail("fire hysteresis")
		return
	touch.pressed = false
	scene.controls._input(touch)
	if scene.controls.aiming or scene.controls.movement.x<0.9:
		fail("independent touch release")
		return
	# A new finger can acquire the right stick again without moving the left.
	touch.pressed = true
	touch.index = 3
	touch.position = stick_transform*right_center
	scene.controls._unhandled_input(touch)
	if scene.controls.right_id!=3 or scene.controls.aiming or scene.controls.left_id!=1:
		fail("right stick reacquisition")
		return
	touch.canceled = true
	scene.controls._input(touch)
	if scene.controls.right_id!=-1 or scene.controls.aiming:
		fail("cancelled touch clears aim and fire")
		return
	scene.controls.reset()
	print("PASS 0.96.2 twin-stick inner aim, outer fire, hysteresis and touch reacquisition")
	var before: Vector2 = scene.player.position
	scene.player.advance(0.016,Vector2.RIGHT,Vector2.UP)
	if scene.player.position.x<=before.x or scene.player.facing!=Vector2.UP:
		fail("independent movement and aim")
		return
	scene.player.position = Vector2(115,640)
	scene.spawn_enemy("walker",true)
	var enemy = scene.enemies[0]
	# A ray 24 units off-center misses the physical radius 15, but must
	# intersect the enlarged 30-unit projectile area in actual physics.
	enemy.position = Vector2(250,664)
	await physics_frame
	# Let the new Area2D and its translated transform reach the physics
	# server before reading direct-space state in a headless test.
	await physics_frame
	var exclusions: Array[RID] = [scene.player.get_rid()]
	var hurtbox_shape: CollisionShape2D = enemy.bullet_hurtbox.get_child(0)
	if not is_equal_approx(hurtbox_shape.shape.radius,30.0):
		fail("enlarged radius for legacy and live infantry")
		return
	var grazing_hit: Dictionary = scene._bullet_ray(Vector2(115,640),Vector2(300,640),exclusions)
	if grazing_hit.get("collider")!=enemy:
		var raw_query := PhysicsRayQueryParameters2D.create(Vector2(115,640),Vector2(300,640),16,exclusions)
		raw_query.collide_with_areas = true
		raw_query.collide_with_bodies = false
		var raw_hit: Dictionary = scene.get_world_2d().direct_space_state.intersect_ray(raw_query)
		print("HURTBOX_DIAGNOSTIC kind=",enemy.kind," center=",enemy.global_position," area=",enemy.bullet_hurtbox.global_position," radius=",hurtbox_shape.shape.radius," raw_hit=",raw_hit," resolved=",grazing_hit)
		fail("enlarged hurtbox actual grazing projectile hit")
		return
	exclusions.append(enemy.get_rid())
	exclusions.append(enemy.bullet_hurtbox.get_rid())
	var excluded_hit: Dictionary = scene._bullet_ray(Vector2(115,640),Vector2(300,640),exclusions)
	if excluded_hit.get("collider")==enemy:
		fail("penetration must exclude both body and enlarged area")
		return
	print("PASS 0.96.2 grazing projectile hit and independent RID exclusion")
	enemy.position = Vector2(250,640)
	await physics_frame
	scene.player.facing = Vector2.RIGHT
	scene.rng.seed = 700
	if not scene.shoot() or scene.player.magazines[0]!=11 or enemy.health>=54.0 or scene.shoot():
		fail("hit detection, ammo and cooldown")
		return
	if scene.fx.traces.is_empty() or scene.fx.traces[0]["a"].distance_to(scene.player.position)<20.0:
		fail("tracer starts near muzzle, not actor center")
		return
	if float(Weapons.DATA[2]["recoil"])<=float(Weapons.DATA[0]["recoil"]):
		fail("weapon-specific recoil")
		return
	scene.player.cooldown = 0
	if not scene.player.reload():
		fail("reload initiation")
		return
	scene.player.advance(2.0,Vector2.ZERO,Vector2.RIGHT)
	if scene.player.magazines[0]!=12 or scene.player.reserves[0]!=95:
		fail("reload conservation")
		return
	scene.player.switch_weapon()
	if scene.player.weapon!=1 or scene.player.magazines[1]!=30:
		fail("independent magazines")
		return
	for seed_092 in range(100):
		scene.cash_rng.seed = seed_092
		if scene.cash_rng.randf()<0.22:
			scene.cash_rng.seed = seed_092
			break
	scene._damage(enemy,1000)
	if scene.kills!=1 or scene.enemies.size()!=0 or scene.drops.size()!=1:
		fail("death and reward")
		return
	scene.player.position = scene.drops[0]["at"]
	scene._collect()
	if scene.cash!=6 or not scene.drops.is_empty():
		fail("physical pickup credits exactly six and removes bundle")
		return
	scene._collect()
	if scene.cash!=6:
		fail("cash pickup cannot duplicate")
		return
	var extracted_cash_092: int = scene.cash
	scene.toggle_pause()
	var elapsed: float = scene.elapsed
	scene._physics_process(1.0)
	if scene.state!="paused" or scene.elapsed!=elapsed:
		fail("pause")
		return
	scene.toggle_pause()
	scene.spawn_timer = INF
	for sector in range(3):
		scene.sector_kills = scene.QUOTAS[sector]
		scene.sector_spawned = scene.QUOTAS[sector]
		scene._physics_process(0.016)
		if not scene.sector_clear:
			fail("sector completion")
			return
		if sector<2:
			if scene.level.doors.has(sector) or scene.level.path_between(Vector2(1100+1200*sector,640),Vector2(1300+1200*sector,640)).is_empty():
				fail("door and route unlock")
				return
			scene.player.position = Vector2(1260+1200*sector,640)
			scene._physics_process(0.016)
			scene.spawn_timer = INF
			if scene.sector!=sector+1:
				fail("sector transition")
				return
	scene.player.position = Vector2(3480,640)
	scene._physics_process(0.016)
	scene.finish(true)
	var saved := Profile.read(PATH)
	if scene.state!="finished" or saved["runs"]!=1 or saved["wins"]!=1 or saved["cash"]!=extracted_cash_092:
		fail("extraction and single save: expected %d collected credits, got %d" % [extracted_cash_092,int(saved["cash"])])
		return
	DirAccess.remove_absolute(PATH)
	print("PASS 2D slice movement, multitouch, combat, reload, navigation, sectors and persistence")
	scene.queue_free()
	await process_frame
	await physics_frame
	# Separate arena: interaction, attack timing, chain damage and visual budgets.
	var combat = load("res://scenes/mission.tscn").instantiate()
	combat.profile_path = PATH
	root.add_child(combat)
	combat.set_physics_process(false)
	combat.spawn_enemy("walker",true)
	var attacker = combat.enemies[0]
	combat.player.position = Vector2(300,640)
	attacker.position = Vector2(336,640)
	await physics_frame
	attacker.advance(0.016)
	if attacker.windup<=0.0 or combat.player.health!=100.0:
		fail("telegraphed attack")
		return
	combat.player.position = Vector2(200,640)
	attacker.advance(0.5)
	if combat.player.health!=100.0:
		fail("dodgeable attack")
		return
	# Two fast low-damage impacts should interrupt a lightweight enemy.
	attacker.hit(15.0,Vector2.RIGHT*95.0)
	if attacker.stagger>0.0:
		fail("single light impact should not stagger")
		return
	attacker.hit(15.0,Vector2.RIGHT*95.0)
	if attacker.stagger<=0.0:
		fail("accumulated light impacts should stagger")
		return
	attacker.position = Vector2(835,610)
	combat.level._prop(Rect2(628,588,44,44),"barrel")
	combat.level._prop(Rect2(698,588,44,44),"barrel")
	var first: Object = null
	var second: Object = null
	for body in combat.level.damageables:
		if body.position.distance_to(Vector2(650,610))<1.0:
			first = body
		elif body.position.distance_to(Vector2(720,610))<1.0:
			second = body
	await physics_frame
	if first==null or second==null:
		fail("destructible fixture")
		return
	combat._hit_prop(first,40.0)
	combat._process_blasts()
	if combat.level.damageables.has(first) or combat.level.damageables.has(second) or not combat.pending_blasts.is_empty() or combat.kills!=1 or combat.corpses.size()!=1:
		fail("chain explosion and corpse transition")
		return
	combat._advance_corpses(0.5)
	if combat.corpses[0]["node"].art.fall<0.9:
		fail("death animation")
		return
	for i in range(40):
		combat.fx.blast(Vector2(300,400))
	if combat.fx.particles.size()>combat.fx.MAX_PARTICLES or combat.fx.blasts.size()>12:
		fail("bounded effects")
		return
	combat.fx.advance(1.0)
	if not combat.fx.particles.is_empty() or not combat.fx.blasts.is_empty():
		fail("particle cleanup")
		return
	combat._advance_corpses(26.0)
	if not combat.corpses.is_empty():
		fail("corpse cleanup")
		return
	combat.sound.set_paused(true)
	if not combat.sound.paused or not combat.sound.ambience.stream_paused:
		fail("ambient pause")
		return
	combat.queue_free()
	await process_frame
	print("PASS 0.2 combat attack timing, chain destruction, corpses and particle budgets")
	var heavy_058 = load("res://systems/enemy.gd")
	var quick_058: Dictionary = heavy_058.primordial_attack_profile(0)
	var strong_058: Dictionary = heavy_058.primordial_attack_profile(1)
	if float(quick_058["windup"])>=float(strong_058["windup"]) or float(quick_058["damage_scale"])>=float(strong_058["damage_scale"]):
		fail("primordial distinct attack profiles")
		return
	var old_pressure_058 := 20.0/(0.62+1.05)
	var new_pressure_058 := 20.0*(float(quick_058["damage_scale"])+float(strong_058["damage_scale"]))/(float(quick_058["windup"])+float(quick_058["cooldown"])+float(strong_058["windup"])+float(strong_058["cooldown"]))
	if absf(new_pressure_058/old_pressure_058-1.0)>0.10:
		fail("primordial average pressure budget")
		return
	if not heavy_058.primordial_contact(Vector2(57,0),Vector2.RIGHT,1) or heavy_058.primordial_contact(Vector2(57,0),Vector2.RIGHT,0) or heavy_058.primordial_contact(Vector2(-20,0),Vector2.RIGHT,1):
		fail("primordial contact reach and dodge")
		return
	var heavy_actor_058 = heavy_058.new()
	heavy_actor_058.kind = "brute"
	root.add_child(heavy_actor_058)
	if not heavy_actor_058.is_primordial():
		fail("primordial archetype detection")
		return
	heavy_actor_058._start_primordial_attack(Vector2.RIGHT)
	if not is_equal_approx(heavy_actor_058.windup,0.48) or heavy_actor_058.primordial_attack_index!=0:
		fail("primordial quick attack start")
		return
	heavy_actor_058.art.cancel_attack()
	heavy_actor_058._start_primordial_attack(Vector2.DOWN)
	if not is_equal_approx(heavy_actor_058.windup,0.84) or heavy_actor_058.primordial_attack_index!=1:
		fail("primordial heavy attack start")
		return
	if heavy_actor_058.art.uses_primordial_atlas() and (heavy_actor_058.art.primordial_attack_variant!=1 or heavy_actor_058.art.primordial_direction_index!=4):
		fail("primordial gameplay and animation synchronization")
		return
	# Warning geometry uses the same reach and angle as collision checks.
	if not heavy_actor_058.art.primordial_warning_visible() or not is_equal_approx(heavy_actor_058.art.primordial_warning_range,60.0) or not is_equal_approx(heavy_actor_058.art.primordial_warning_half_angle,acos(0.35)):
		fail("primordial warning matches heavy attack geometry")
		return
	heavy_actor_058.art.cancel_attack()
	if heavy_actor_058.art.primordial_warning_visible():
		fail("primordial cancelled warning cleanup")
		return
	var target_059 := Node2D.new()
	root.add_child(target_059)
	target_059.position = Vector2(100,0)
	heavy_actor_058.target = target_059
	heavy_actor_058.windup = 0.0
	heavy_actor_058.charge_left = 0.0
	heavy_actor_058.attack_timer = 1.0
	heavy_actor_058.art.finish_attack(0.25)
	heavy_actor_058.velocity = Vector2.RIGHT*52.0
	var initial_pos_059: Vector2 = heavy_actor_058.global_position
	heavy_actor_058.advance(0.05)
	if heavy_actor_058.velocity!=Vector2.ZERO or heavy_actor_058.global_position!=initial_pos_059 or not is_equal_approx(heavy_actor_058.art.strike_left,0.20) or not is_equal_approx(heavy_actor_058.attack_timer,0.95):
		fail("primordial planted recovery and cooldown overlap")
		return
	target_059.queue_free()
	heavy_actor_058.art.boss_skin = true
	if heavy_actor_058.is_primordial():
		fail("boss excluded from primordial behavior")
		return
	heavy_actor_058.queue_free()
	await process_frame
	print("PASS 0.58 primordial distinct attacks, dodge and preserved pressure")
	print("PASS 0.59 primordial warning geometry, cancellation and planted recovery")
	print("PASS 0.11 muzzle traces, weapon recoil and cumulative impacts")
	# A fresh isolated profile: exploration and extraction equipment banking.
	var gear = load("res://scenes/mission.tscn").instantiate()
	gear.profile_path = PATH
	root.add_child(gear)
	gear.set_physics_process(false)
	await physics_frame
	if gear.level.interiors.size()!=18 or gear.level.interior_doors.size()!=6 or gear.level.caches.size()!=12:
		fail("explorable interior count")
		return
	var cache: Vector2 = gear.level.caches[0]["at"]
	var entry: Vector2 = Vector2(cache.x,465)
	if not gear.level.path_between(entry,cache).is_empty():
		fail("closed house navigation")
		return
	var door = gear.level.interior_doors[0]
	gear._hit_prop(door,100.0)
	await physics_frame
	if gear.level.interior_doors.has(0) or gear.level.path_between(entry,cache).is_empty():
		fail("house entrance opens after destruction")
		return
	gear.player.position = cache
	gear._collect_cache()
	gear._collect_cache()
	if gear.recovered.size()!=1 or not gear.player.equipment["helmet"] or not gear.player.art.equipment["helmet"]:
		fail("collect once and visual equipment")
		return
	gear.player.take_damage(20.0)
	if not is_equal_approx(gear.player.health,81.2):
		fail("armor reduces incoming damage")
		return
	gear.finish(false)
	if Profile.read(PATH)["owned_helmet"]:
		fail("defeat cannot bank equipment")
		return
	gear.queue_free()
	await process_frame
	if Profile.record(true,0,0,PATH,["helmet","vest","boots","unknown"])!=OK:
		fail("successful equipment save")
		return
	var equipment := Profile.read(PATH)
	if not equipment["owned_helmet"] or not equipment["equip_vest"] or not equipment["owned_boots"] or equipment.has("owned_unknown"):
		fail("equipment whitelist")
		return
	if Profile.set_equipped("helmet",false,PATH)!=OK or Profile.read(PATH)["equip_helmet"] or Profile.set_equipped("unknown",true,PATH)==OK:
		fail("equipment selection validation")
		return
	var next = load("res://scenes/mission.tscn").instantiate()
	next.profile_path = PATH
	root.add_child(next)
	next.set_physics_process(false)
	if next.player.equipment["helmet"] or not next.player.equipment["vest"] or not next.player.equipment["boots"]:
		fail("persistent loadout on next mission")
		return
	next.queue_free()
	await process_frame
	DirAccess.remove_absolute(PATH)
	print("PASS 0.3 exploration doors, one-time loot, armor and persistent loadout")
	# Weapon loot, transactional upgrades and next-mission effective stats.
	var loot_path := "user://weapon_progression_test.cfg"
	if FileAccess.file_exists(loot_path):
		DirAccess.remove_absolute(loot_path)
	if Profile.upgrade_weapon(0,loot_path)==OK or Profile.set_start_weapon(99,loot_path)==OK:
		fail("invalid upgrade and loadout guards")
		return
	if Profile.record(false,16,0,loot_path,[],[{"weapon":0,"tier":4}])!=OK or Profile.read(loot_path)["weapon_tier_0"]!=0:
		fail("defeat cannot bank weapon rarity")
		return
	if Profile.record(true,16,500,loot_path,[],[{"weapon":0,"tier":1},{"weapon":0,"tier":2},{"weapon":99,"tier":4},{"weapon":1,"tier":9}])!=OK:
		fail("rarity record")
		return
	var loot_data := Profile.read(loot_path)
	if loot_data["weapon_tier_0"]!=2 or loot_data["weapon_tier_1"]!=0 or loot_data["parts"]!=4:
		fail("rarity maximum, duplicates and invalid loot")
		return
	if Profile.upgrade_weapon(0,loot_path)!=OK or Profile.upgrade_weapon(0,loot_path)==OK:
		fail("upgrade resource limits")
		return
	loot_data = Profile.read(loot_path)
	if loot_data["cash"]!=435 or loot_data["parts"]!=2 or loot_data["weapon_rank_0"]!=1:
		fail("upgrade deducts exactly once")
		return
	if Profile.set_start_weapon(2,loot_path)!=OK:
		fail("starter save")
		return
	var arsenal = load("res://scenes/inventory.tscn").instantiate()
	arsenal.profile_path = loot_path
	root.add_child(arsenal)
	if arsenal.body.get_child_count()!=2 or not arsenal.balance.text.contains("435"):
		fail("arsenal interface")
		return
	arsenal.queue_free()
	await process_frame
	var armed = load("res://scenes/mission.tscn").instantiate()
	armed.profile_path = loot_path
	root.add_child(armed)
	armed.set_physics_process(false)
	if armed.player.weapon!=2 or armed.player.weapon_tiers[0]!=2 or armed.player.weapon_ranks[0]!=1:
		fail("weapon loadout applied")
		return
	var improved: Dictionary = armed.player.weapon_spec(0)
	if not is_equal_approx(float(improved["damage"]),26.0*1.24) or float(improved["reload"])>=1.15 or int(improved["capacity"])!=12:
		fail("effective weapon stats")
		return
	armed.player.position = armed.level.weapon_caches[1]["at"]
	armed._collect_weapon_cache()
	armed._collect_weapon_cache()
	if armed.recovered_weapons.size()!=1 or armed.player.weapon_tiers[int(armed.recovered_weapons[0]["weapon"])]<1:
		fail("physical one-time weapon loot")
		return
	armed.finish(true)
	var recovered_item: Dictionary = armed.recovered_weapons[0]
	if int(Profile.read(loot_path)["weapon_tier_"+str(recovered_item["weapon"])])<int(recovered_item["tier"]):
		fail("extracted rarity persists")
		return
	armed.queue_free()
	await process_frame
	DirAccess.remove_absolute(loot_path)
	var test_rng := RandomNumberGenerator.new()
	test_rng.seed = 419
	var count_by_tier := [0,0,0,0,0]
	for i in range(5000):
		count_by_tier[Weapons.roll_tier(test_rng,2)] += 1
	if count_by_tier[0]!=0 or count_by_tier[4]<=0 or count_by_tier[1]<=count_by_tier[2] or count_by_tier[2]<=count_by_tier[3] or count_by_tier[3]<=count_by_tier[4]:
		fail("rarity distribution")
		return
	print("PASS 0.4 weapon rarity, loot, upgrades, arsenal and persistent loadout")
	# Special enemies must telegraph attacks, respect cover and remain dodgeable.
	var threat = load("res://scenes/mission.tscn").instantiate()
	threat.profile_path = PATH
	root.add_child(threat)
	threat.set_physics_process(false)
	threat.player.position = Vector2(400,640)
	threat.spawn_enemy("spitter",true)
	var spitter = threat.enemies.back()
	spitter.position = Vector2(200,640)
	await physics_frame
	spitter.advance(0.016)
	if spitter.windup<=0.0 or not threat.projectiles.shots.is_empty():
		fail("ranged attack anticipation")
		return
	spitter.advance(0.60)
	if threat.projectiles.shots.size()!=1 or threat.player.health!=100.0:
		fail("ranged shot is a projectile, not instant damage")
		return
	threat.projectiles.advance(0.80,threat.player)
	if not is_equal_approx(threat.player.health,89.0) or not threat.projectiles.shots.is_empty():
		fail("swept projectile hits player once: hp=%s shots=%s" % [threat.player.health,threat.projectiles.shots.size()])
		return
	threat.player.hit_guard = 0.0
	threat.player.position = Vector2(1080,200)
	await physics_frame
	threat.projectiles.launch(Vector2(600,200),Vector2.RIGHT,11.0)
	threat.projectiles.advance(1.6,threat.player)
	if not threat.projectiles.shots.is_empty() or not is_equal_approx(threat.player.health,89.0):
		fail("wall blocks ranged shot")
		return
	threat.player.position = Vector2(400,640)
	threat.spawn_enemy("charger",true)
	var charger = threat.enemies.back()
	charger.position = Vector2(260,640)
	await physics_frame
	charger.advance(0.016)
	if charger.windup<=0.0 or charger.charge_left>0.0:
		fail("charger telegraph")
		return
	charger.advance(0.8)
	if charger.charge_left<=0.0:
		fail("charger starts committed dash")
		return
	charger.hit(26.0,Vector2.LEFT*100.0)
	if charger.charge_left>0.0 or charger.stagger<=0.0:
		fail("charger attack can be interrupted")
		return
	for i in range(70):
		threat.projectiles.launch(Vector2(130,680),Vector2.RIGHT,1.0)
	if threat.projectiles.shots.size()!=threat.projectiles.LIMIT:
		fail("hostile projectile budget")
		return
	threat.projectiles.advance(2.0,threat.player)
	if not threat.projectiles.shots.is_empty():
		fail("hostile projectile cleanup")
		return
	threat._update_camera(1.0,Vector2.RIGHT,Vector2.RIGHT)
	if threat.camera_lead.length()>86.01 or threat.camera_lead.x<70.0:
		fail("bounded camera lead")
		return
	threat._update_camera(1.0,Vector2.ZERO,Vector2.ZERO)
	if threat.camera_lead.length()>0.01:
		fail("camera recenters")
		return
	threat.player.magazines[0] = 8
	threat.player.reload()
	threat._update_hud()
	if not threat.reload_bar.visible or not threat.reload_button.disabled or not threat.ammo_text.text.contains("08"):
		fail("reload status HUD")
		return
	threat.player.advance(0.5,Vector2.ZERO,Vector2.RIGHT)
	threat._update_hud()
	if threat.reload_bar.value<=0.0 or threat.reload_bar.value>=1.0:
		fail("reload progress HUD")
		return
	threat.queue_free()
	await process_frame
	print("PASS 0.5 special attacks, projectile cover, bounded camera and reload HUD")
	# New mode integration, including extraction conditions and independent token persistence.
	var mode_path := "user://mode_test.cfg"
	if FileAccess.file_exists(mode_path):
		DirAccess.remove_absolute(mode_path)
	var rescue = load("res://scenes/rescue.tscn").instantiate()
	rescue.profile_path = mode_path
	root.add_child(rescue)
	rescue.set_physics_process(false)
	await physics_frame
	if rescue.mission_mode!="rescue" or rescue.level.HEIGHT!=2640 or not is_instance_valid(rescue.vip):
		fail("rescue scene and expanded map")
		return
	var rescue_door = rescue.level.interior_doors[0]
	rescue.player.position = rescue_door.position+Vector2(0,55)
	if not rescue.interact() or not rescue.level.opening_doors.has(rescue_door):
		fail("nearby door interaction")
		return
	rescue.level.advance_doors(0.2)
	if not rescue.level.interior_doors.has(0):
		fail("door collision persists during opening")
		return
	rescue.level.advance_doors(0.4)
	if rescue.level.interior_doors.has(0):
		fail("door opens after animation")
		return
	rescue.level.open_door(0)
	rescue.level.open_door(1)
	rescue.sector = 2
	rescue.sector_clear = true
	rescue.sector_kills = rescue.QUOTAS[2]
	rescue.sector_spawned = rescue.QUOTAS[2]
	rescue.player.position = Vector2(3480,640)
	rescue._physics_process(0.016)
	if rescue.state!="active":
		fail("no extraction without rescued VIP")
		return
	rescue.player.position = rescue.vip.position+Vector2(0,45)
	if not rescue.interact() or not rescue.vip.released:
		fail("VIP release")
		return
	rescue.vip.take_damage(30.0)
	if rescue.vip.health!=70.0:
		fail("VIP health")
		return
	rescue.vip.position = Vector2(3400,640)
	rescue.player.position = Vector2(3480,640)
	rescue._physics_process(0.016)
	if rescue.state!="finished" or Profile.read(mode_path)["wins"]!=1:
		fail("VIP extraction")
		return
	rescue.queue_free()
	await process_frame
	await physics_frame
	var survival = load("res://scenes/endless.tscn").instantiate()
	survival.profile_path = mode_path
	root.add_child(survival)
	survival.set_physics_process(false)
	await physics_frame
	if survival.mission_mode!="endless" or not survival.level.doors.is_empty():
		fail("endless arena access")
		return
	for wave_index in range(3):
		var quota: int = survival._quota()
		survival.director.rest = 0.0
		survival.sector_spawned = quota
		survival.sector_kills = quota
		survival.elapsed += 20.0
		survival._advance_endless(0.016)
		if survival.director.completed!=wave_index+1 or survival.sector_spawned!=0:
			fail("endless wave advancement")
			return
	if survival.earned_tokens!=1 or survival.director.wave!=4:
		fail("endless milestone reward")
		return
	survival.finish(false)
	survival.finish(false)
	if Profile.read(mode_path)["tokens"]!=1 or Profile.read(mode_path)["best_wave"]!=3:
		fail("endless record and idempotent tokens")
		return
	survival.queue_free()
	await process_frame
	await physics_frame
	var revival = load("res://scenes/mission.tscn").instantiate()
	revival.profile_path = mode_path
	root.add_child(revival)
	revival.set_physics_process(false)
	var check_operator_065 := OS.get_environment("COLAPSO_REQUIRE_OPERATOR")=="1"
	if check_operator_065:
		revival.player.grant_run_weapon(3,1)
		if not revival.player.select_weapon(3) or not revival.player.art.uses_operator_atlas():
			fail("operator revive fixture")
			return
		revival.player.art.update_art(0.25,Vector2.ZERO,Vector2.UP)
		revival.player.art.flash = 0.06
	revival.player.health = 0.0
	revival._offer_revive()
	if revival.state!="revive_offer" or Profile.read(mode_path)["tokens"]!=1:
		fail("revive choice before spending")
		return
	if check_operator_065:
		var fallen_065 = revival.player.art
		if not fallen_065.dead or fallen_065.operator_render_column(false)!=19 or fallen_065.operator_death_row!=0 or fallen_065.flash!=0.0 or revival.player.consume_shot() or revival.player.reload():
			fail("operator knockdown cancels combat")
			return
		revival.player._process(0.30)
		if fallen_065.operator_render_column(false)!=20:
			fail("operator middle fall frame")
			return
		revival.player._process(0.35)
		if fallen_065.operator_render_column(false)!=21 or not fallen_065.uses_operator_atlas() or not is_equal_approx(fallen_065.fall,1.0):
			fail("operator final prone frame")
			return
	revival._revive()
	if check_operator_065:
		if revival.player.art.dead or revival.player.art.fall!=0.0 or not revival.player.art.uses_operator_atlas() or revival.player.art.operator_render_column(false) not in [9,10]:
			fail("operator revive restores live atlas")
			return
		print("PASS 0.65 operator knockdown and revive lifecycle")
	if revival.state!="active" or revival.player.health!=65.0 or Profile.read(mode_path)["tokens"]!=0 or not revival.revive_used:
		fail("revive transaction")
		return
	revival.player.health = 0.0
	revival._offer_revive()
	if revival.state!="finished":
		fail("single revive guard")
		return
	revival.queue_free()
	await process_frame
	DirAccess.remove_absolute(mode_path)
	var adaptive := Director.new()
	for i in range(100):
		adaptive.next_wave(10.0 if i%2==0 else 100.0,100.0+i*10.0)
	if adaptive.quota()>180 or adaptive.pressure<0.78 or adaptive.pressure>1.3 or adaptive.interval()<=0.0:
		fail("endless adaptation bounds")
		return
	print("PASS 0.6 animated doors, rescue extraction, endless adaptation and revive tokens")
	# Mission script gates and timed recovery cannot be bypassed by kill counts.
	var objective_path := "user://objective_test.cfg"
	if FileAccess.file_exists(objective_path):
		DirAccess.remove_absolute(objective_path)
	var energy = load("res://scenes/power.tscn").instantiate()
	energy.profile_path = objective_path
	root.add_child(energy)
	energy.set_physics_process(false)
	await physics_frame
	energy.spawn_timer = INF
	energy.sector_spawned = energy.QUOTAS[0]
	energy.sector_kills = energy.QUOTAS[0]
	energy._physics_process(0.016)
	if energy.sector_clear or not energy.level.doors.has(0):
		fail("power gate must require interaction")
		return
	energy.player.position = energy.devices.POWER_POINTS[0]
	if not energy.interact() or energy.interact():
		fail("generator interaction is one-time")
		return
	energy._physics_process(0.016)
	if not energy.sector_clear or energy.level.doors.has(0):
		fail("power objective unlocks gate")
		return
	energy.weather.advance(1.0,false)
	var fixed_volume: float = energy.sound.ambience.volume_db
	if energy.weather.intensity<0.8:
		fail("rain visual activation")
		return
	energy.weather.advance(1.0,true)
	energy.sound.advance(2.0)
	if energy.weather.intensity>0.01 or energy.sound.ambience.volume_db!=fixed_volume:
		fail("visual weather coverage and constant audio")
		return
	energy.queue_free()
	await process_frame
	await physics_frame
	var vaccine = load("res://scenes/vaccine.tscn").instantiate()
	vaccine.profile_path = objective_path
	root.add_child(vaccine)
	vaccine.set_physics_process(false)
	await physics_frame
	vaccine.level.open_door(0)
	vaccine.level.open_door(1)
	vaccine.sector = 2
	vaccine.sector_clear = true
	vaccine.sector_spawned = vaccine.QUOTAS[2]
	vaccine.sector_kills = vaccine.QUOTAS[2]
	vaccine.player.position = Vector2(3480,640)
	vaccine._physics_process(0.016)
	if vaccine.state!="active" or vaccine.devices.can_extract():
		fail("vaccine extraction cannot skip collection")
		return
	vaccine.player.position = vaccine.devices.VACCINE_POINT
	if not vaccine.interact() or not vaccine.devices.can_extract():
		fail("vaccine pickup starts deadline")
		return
	var remaining: float = vaccine.devices.time_left
	vaccine.toggle_pause()
	vaccine._physics_process(2.0)
	if vaccine.devices.time_left!=remaining:
		fail("vaccine timer pauses")
		return
	vaccine.toggle_pause()
	vaccine.devices.advance(91.0)
	vaccine._physics_process(0.016)
	if vaccine.state!="finished" or Profile.read(objective_path)["wins"]!=0:
		fail("expired vaccine fails mission")
		return
	vaccine.queue_free()
	await process_frame
	await physics_frame
	var sample_run = load("res://scenes/vaccine.tscn").instantiate()
	sample_run.profile_path = objective_path
	root.add_child(sample_run)
	sample_run.set_physics_process(false)
	sample_run.level.open_door(0)
	sample_run.level.open_door(1)
	sample_run.sector = 2
	sample_run.sector_clear = true
	sample_run.sector_spawned = sample_run.QUOTAS[2]
	sample_run.sector_kills = sample_run.QUOTAS[2]
	sample_run.player.position = sample_run.devices.VACCINE_POINT
	sample_run.interact()
	sample_run.player.position = Vector2(3480,640)
	sample_run._physics_process(0.016)
	if sample_run.state!="finished" or Profile.read(objective_path)["wins"]!=1:
		fail("successful timed vaccine extraction")
		return
	sample_run.queue_free()
	await process_frame
	DirAccess.remove_absolute(objective_path)
	print("PASS 0.7 power gates, timed vaccine recovery and contextual weather")
	var operation_path := "user://operation_test.cfg"
	if FileAccess.file_exists(operation_path):
		DirAccess.remove_absolute(operation_path)
	var op = load("res://scenes/operation.tscn").instantiate()
	op.profile_path = operation_path
	root.add_child(op)
	op.set_physics_process(false)
	await physics_frame
	if not op.level.authored_operation or op.level.interiors.size()!=18:
		fail("authored operation layout")
		return
	for point in [Vector2(470,640),Vector2(1660,800),Vector2(2910,640)]:
		if not op.level.spawn_cell_clear(point):
			fail("operation terminal blocked")
			return
	if op.level.path_between(Vector2(115,640),Vector2(470,640)).is_empty() or op.level.path_between(Vector2(1255,640),Vector2(1660,800)).is_empty() or op.level.path_between(Vector2(2455,640),Vector2(2910,640)).is_empty() or op.level.path_between(Vector2(2910,640),Vector2(3480,640)).is_empty():
		fail("operation local routes")
		return
	print("PASS 0.10 distinct operation environments and routes")
	op._advance_operation(5.0)
	if op.sector_spawned!=0 or op.operation.activated[0]:
		fail("operation begins with exploration")
		return
	op.player.position = op.operation.BEACONS[0]
	op._advance_operation(0.2)
	if not op.operation.activated[0] or op.sector_spawned<2 or op.sector_spawned>5 or op.enemies[0].kind!="predator":
		fail("proximity activates authored encounter")
		return
	if op.enemies[0].position.distance_to(op.player.position)<240.0 or not op.level.spawn_cell_clear(op.enemies[0].position):
		fail("operation enemy spawn must be distant and clear")
		return
	if op.interact() or not op.level.doors.has(0):
		fail("terminal requires secured encounter")
		return
	for live_067 in op.enemies.duplicate():
		op._damage(live_067,1000.0)
	op.sector_spawned = op._quota()
	op.sector_kills = op._quota()
	op._advance_operation(0.2)
	if not op.operation.secured[0] or not op.level.doors.has(0):
		fail("clearing encounter alone does not open gate")
		return
	if not op.interact() or op.level.doors.has(0) or op.interact():
		fail("one-time secured terminal opens gate")
		return
	op.player.position = Vector2(1300,640)
	op._advance_operation(0.016)
	if op.sector!=1 or op.operation.activated[1] or op.sector_spawned!=0:
		fail("next sector requires new trigger")
		return
	op.queue_free()
	await process_frame
	if FileAccess.file_exists(operation_path):
		DirAccess.remove_absolute(operation_path)
	print("PASS 0.8 authored operation trigger, encounter composition and terminal gates")
	print("PASS 0.9 directional movement and safe operation spawn")
	var horde_script = preload("res://systems/horde.gd")
	var neighbors: Array[Vector2] = [Vector2(20,0)]
	var repel: Vector2 = horde_script.separation(Vector2.ZERO,neighbors,0)
	if repel.x>=0.0 or repel.length()>0.851:
		fail("bounded horde separation")
		return
	var left: Vector2 = horde_script.approach_offset("runner",0,Vector2.ZERO,Vector2(300,0))
	var right: Vector2 = horde_script.approach_offset("runner",1,Vector2.ZERO,Vector2(300,0))
	if left.y*right.y>=0.0 or horde_script.approach_offset("brute",0,Vector2.ZERO,Vector2(300,0))!=Vector2.ZERO or horde_script.approach_offset("runner",0,Vector2.ZERO,Vector2(100,0))!=Vector2.ZERO:
		fail("horde roles and near-target convergence")
		return
	var arena = load("res://scenes/mission.tscn").instantiate()
	arena.profile_path = PATH
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.player.position = Vector2(1300,640)
	arena.spawn_enemy("walker",true)
	# Spawn explicitly in the closed first sector for this isolated test.
	if arena.enemies.is_empty():
		arena.player.position = Vector2(300,640)
		arena.spawn_enemy("walker",true)
		arena.player.position = Vector2(1300,640)
	if arena.enemies.is_empty():
		fail("horde test fixture")
		return
	var blocked = arena.enemies[0]
	blocked.position = Vector2(1080,640)
	await physics_frame
	blocked.advance(0.016)
	if blocked.velocity.length()>0.1 or not blocked.path.is_empty():
		fail("unreachable enemy waits for valid route")
		return
	arena.level.open_door(0)
	await physics_frame
	blocked.nav_timer = 0.0
	blocked.advance(0.016)
	if blocked.path.is_empty() or blocked.velocity.length()<=0.1:
		fail("enemy resumes pursuit when route opens")
		return
	arena.queue_free()
	await process_frame
	print("PASS 0.12 horde separation, flank roles and blocked-route recovery")
	if horde_script.pack_size(4,180,60)!=4 or horde_script.pack_size(4,1,0)!=1 or horde_script.pack_size(0,180,64)!=0:
		fail("horde pack quota and active cap")
		return
	if horde_script.approach_offset("predator",0,Vector2.ZERO,Vector2(300,0))!=Vector2.ZERO or horde_script.approach_offset("predator",1,Vector2.ZERO,Vector2(300,0)).length()<100.0 or horde_script.approach_offset("predator",2,Vector2.ZERO,Vector2(300,0)).length()<100.0 or horde_script.approach_offset("predator",1,Vector2.ZERO,Vector2(300,0)).dot(horde_script.approach_offset("predator",2,Vector2.ZERO,Vector2(300,0)))>=0.0:
		fail("live predator flank roles")
		return
	var horde_scene_067 = load("res://scenes/mission.tscn").instantiate()
	horde_scene_067.profile_path = PATH
	root.add_child(horde_scene_067)
	horde_scene_067.set_physics_process(false)
	horde_scene_067.player.position = Vector2(470,640)
	await physics_frame
	horde_scene_067._spawn_horde_pack(4)
	if horde_scene_067.enemies.size()<4 or horde_scene_067.enemies.size()>8 or horde_scene_067.sector_spawned!=horde_scene_067.enemies.size():
		fail("real grouped spawn")
		return
	var octants_067 := {}
	for live_067 in horde_scene_067.enemies:
		var distance_067: float = live_067.position.distance_to(horde_scene_067.player.position)
		if distance_067<180.0 or not horde_scene_067.level.spawn_cell_clear(live_067.position) or horde_scene_067.level.path_between(live_067.position,horde_scene_067.player.position).is_empty():
			fail("real horde entry safety")
			return
		octants_067[horde_script.spawn_octant(horde_scene_067.player.position,live_067.position)] = true
		for other_067 in horde_scene_067.enemies:
			if live_067!=other_067 and live_067.position.distance_to(other_067.position)<47.9:
				fail("overlapping horde entry")
				return
	if octants_067.size()<2:
		fail("horde must approach from distinct directions")
		return
	horde_scene_067.horde.refresh(0.2,horde_scene_067.enemies)
	for live_067 in horde_scene_067.enemies:
		if live_067.crowd_steering.length()>0.851:
			fail("spatial separation bound")
			return
	horde_scene_067.queue_free()
	await process_frame
	print("PASS 0.67 grouped spawning, distinct entries, live flank roles and cap")
	var lane_a_070: Array[Vector2] = [Vector2(30,0)]
	var lane_b_070: Array[Vector2] = [Vector2(30,40),Vector2(-30,0)]
	var lane_c_070: Array[Vector2] = [Vector2(52,0)]
	var queue_factor_070: float = horde_script.following_factor(Vector2.ZERO,Vector2.RIGHT,lane_a_070)
	if queue_factor_070<0.32 or queue_factor_070>=0.60 or horde_script.following_factor(Vector2.ZERO,Vector2.RIGHT,lane_b_070)!=1.0 or horde_script.following_factor(Vector2.ZERO,Vector2.RIGHT,lane_c_070)<=queue_factor_070:
		fail("horde queue slowdown and lateral lane freedom")
		return
	var turn_route_070 := PackedVector2Array([Vector2(5,0),Vector2(0,-80),Vector2(100,-80)])
	if not horde_script.lane_heading(Vector2.ZERO,turn_route_070,Vector2(100,0)).is_equal_approx(Vector2.UP):
		fail("horde follows actual route around corner")
		return
	var queue_scene_070 = load("res://scenes/mission.tscn").instantiate()
	queue_scene_070.profile_path = PATH
	root.add_child(queue_scene_070)
	queue_scene_070.set_physics_process(false)
	queue_scene_070.player.position = Vector2(850,640)
	await physics_frame
	queue_scene_070.spawn_enemy("predator")
	queue_scene_070.spawn_enemy("predator")
	if queue_scene_070.enemies.size()!=2:
		fail("horde lane fixture")
		return
	var follower_070 = queue_scene_070.enemies[0]
	var leader_070 = queue_scene_070.enemies[1]
	if follower_070.behavior_role!="pursuer" or leader_070.behavior_role!="flank_left":
		fail("live spawned monster personalities")
		return
	follower_070.position = Vector2(470,640)
	leader_070.position = Vector2(500,640)
	follower_070.path = PackedVector2Array([Vector2(650,640)])
	leader_070.path = PackedVector2Array([Vector2(650,640)])
	queue_scene_070.horde.refresh(0.2,queue_scene_070.enemies)
	if follower_070.crowd_follow_factor>=0.60 or leader_070.crowd_follow_factor!=1.0 or follower_070.flank_offset!=Vector2.ZERO:
		fail("real enemies queue instead of crowding leader")
		return
	leader_070.position = Vector2(500,690)
	queue_scene_070.horde.refresh(0.2,queue_scene_070.enemies)
	if follower_070.crowd_follow_factor!=1.0:
		fail("queue releases when lane clears")
		return
	queue_scene_070.queue_free()
	await process_frame
	print("PASS 0.70 lane following, corner heading and live queue release")
	var roles_071 := {}
	for slot_071 in range(8):
		roles_071[horde_script.behavior_role("predator",slot_071)] = true
	if roles_071.size()!=5 or horde_script.behavior_role("brute",0)!="breaker" or horde_script.behavior_role("brute",1)!="juggernaut":
		fail("stable monster personality distribution")
		return
	var intercept_071: Vector2 = horde_script.behavior_offset("interceptor","predator",3,Vector2.ZERO,Vector2(350,0),Vector2(0,300))
	if not intercept_071.is_equal_approx(Vector2(0,110)) or horde_script.behavior_offset("interceptor","predator",3,Vector2.ZERO,Vector2(100,0),Vector2(0,300))!=Vector2.ZERO:
		fail("bounded interception and close convergence")
		return
	if horde_script.pursuit_speed_factor("stalker",300.0)!=0.84 or horde_script.pursuit_speed_factor("stalker",100.0)!=1.0:
		fail("stalker distant pace and close aggression")
		return
	var pacing_071 = horde_script.new()
	pacing_071.advance_pacing(0.1,0.1,20,0.0)
	if pacing_071.live_pressure<0.989:
		fail("pacing cannot change abruptly")
		return
	pacing_071.advance_pacing(10.0,0.1,20,0.0)
	if not is_equal_approx(pacing_071.live_pressure,0.78) or pacing_071.pacing_phase!="recovery" or pacing_071.effective_pressure(0.78)<0.78:
		fail("bounded recovery pacing")
		return
	pacing_071.advance_pacing(10.0,1.0,0,1.0)
	if not is_equal_approx(pacing_071.live_pressure,1.25) or pacing_071.pacing_phase!="assault" or pacing_071.effective_pressure(1.30)>1.30:
		fail("bounded assault pacing")
		return
	var ammo_071 = horde_script.new()
	ammo_071.advance_pacing(10.0,1.0,0,0.05)
	if ammo_071.live_pressure>=pacing_071.live_pressure:
		fail("ammo shortage moderates spawn cadence")
		return
	print("PASS 0.71 stable monster roles, bounded interception and smoothed ammo-aware pacing")
	var pursuit_072 = preload("res://systems/enemy.gd")
	if not pursuit_072.should_pursue(20.0,34.0,false) or pursuit_072.should_pursue(20.0,34.0,true) or not pursuit_072.should_pursue(100.0,34.0,true):
		fail("nearby occluded target still requires pursuit")
		return
	if pursuit_072.route_target_moved(Vector2.INF,Vector2.ZERO,1.0) or pursuit_072.route_target_moved(Vector2.ZERO,Vector2(100,0),0.1) or pursuit_072.route_target_moved(Vector2.ZERO,Vector2(90,0),0.5) or not pursuit_072.route_target_moved(Vector2.ZERO,Vector2(100,0),0.25):
		fail("bounded moving-target route refresh")
		return
	print("PASS 0.72 occluded pursuit and bounded moving-target repath")
	var support_front_073: Array[Vector2] = [Vector2(30,0)]
	var support_side_073 := Vector2.RIGHT.orthogonal()
	var support_busy_073: Array[Vector2] = [Vector2(30,0),Vector2(20,0)+support_side_073*30.0]
	var support_busy_other_073: Array[Vector2] = [Vector2(30,0),Vector2(20,0)-support_side_073*30.0]
	var support_empty_073: Array[Vector2] = []
	var support_a_073: Vector2 = horde_script.close_support_direction(Vector2.ZERO,Vector2(110,0),support_front_073,0)
	var support_b_073: Vector2 = horde_script.close_support_direction(Vector2.ZERO,Vector2(110,0),support_front_073,1)
	var support_c_073: Vector2 = horde_script.close_support_direction(Vector2.ZERO,Vector2(110,0),support_busy_073,1)
	var support_d_073: Vector2 = horde_script.close_support_direction(Vector2.ZERO,Vector2(110,0),support_busy_other_073,0)
	if support_a_073.dot(support_side_073)>=0.0 or support_b_073.dot(support_side_073)<=0.0 or support_a_073.x<=0.0 or support_b_073.x<=0.0 or support_c_073.dot(support_side_073)>=0.0 or support_d_073.dot(support_side_073)<=0.0:
		fail("close support uses opposite and less occupied sides")
		return
	if horde_script.close_support_direction(Vector2.ZERO,Vector2(110,0),support_empty_073,0)!=Vector2.ZERO or horde_script.close_support_direction(Vector2.ZERO,Vector2(60,0),support_front_073,0)!=Vector2.ZERO or horde_script.close_support_direction(Vector2.ZERO,Vector2(170,0),support_front_073,0)!=Vector2.ZERO:
		fail("close support only in crowded approach band")
		return
	var support_scene_073 = load("res://scenes/mission.tscn").instantiate()
	support_scene_073.profile_path = PATH
	root.add_child(support_scene_073)
	support_scene_073.set_physics_process(false)
	support_scene_073.player.position = Vector2(850,640)
	await physics_frame
	support_scene_073.spawn_enemy("predator")
	support_scene_073.spawn_enemy("predator")
	if support_scene_073.enemies.size()!=2:
		fail("close support fixture")
		return
	support_scene_073.player.position = Vector2(580,640)
	var support_follower_073 = support_scene_073.enemies[0]
	var support_leader_073 = support_scene_073.enemies[1]
	support_follower_073.position = Vector2(470,640)
	support_leader_073.position = Vector2(500,640)
	support_scene_073.horde.refresh(0.2,support_scene_073.enemies)
	if support_follower_073.crowd_support.length()<0.99 or support_leader_073.crowd_support!=Vector2.ZERO:
		fail("live close support assignment")
		return
	support_leader_073.position = Vector2(500,690)
	support_scene_073.horde.refresh(0.2,support_scene_073.enemies)
	if support_follower_073.crowd_support!=Vector2.ZERO:
		fail("live close support release")
		return
	support_scene_073.queue_free()
	await process_frame
	print("PASS 0.73 close crowd support, side choice and live release")
	var test_horde_074 = horde_script.new()
	if horde_script.surge_pack_size(4,180,0,1.25)!=10 or horde_script.surge_pack_size(4,180,0,1.0)!=8 or horde_script.surge_pack_size(4,1,0,1.25)!=1 or horde_script.surge_pack_size(4,180,64,1.25)!=0:
		fail("surge pack bounded by pressure and quotas")
		return
	if horde_script.entry_crowd_cost(3,2)<=horde_script.entry_crowd_cost(1,2) or horde_script.entry_crowd_cost(1,3)<=horde_script.entry_crowd_cost(1,0):
		fail("spawn direction saturation penalty")
		return
	var headings_074: Array[Vector2] = horde_script.recovery_headings(Vector2.RIGHT,0)
	if headings_074.size()!=6 or not horde_script.recovery_headings(Vector2.ZERO,0).is_empty():
		fail("bounded local recovery candidates")
		return
	for heading_074 in headings_074:
		if not is_equal_approx(heading_074.length(),1.0) or heading_074.dot(Vector2.RIGHT)<=0.0:
			fail("recovery must maintain forward progress")
			return
	var scene_074 = load("res://scenes/mission.tscn").instantiate()
	scene_074.profile_path = PATH
	root.add_child(scene_074)
	scene_074.set_physics_process(false)
	scene_074.player.position = Vector2(850,640)
	await physics_frame
	for i_074 in range(4):
		scene_074.spawn_enemy("predator")
	if scene_074.enemies.size()!=4:
		fail("coordination fixture")
		return
	var victim_074: Node2D = scene_074.player
	for i_074 in range(4):
		var actor_074 = scene_074.enemies[i_074]
		actor_074.position = victim_074.position+Vector2(-80.0-float(i_074)*10.0,0)
		actor_074.attack_target = victim_074
	test_horde_074.refresh(0.2,scene_074.enemies)
	var first_074 = scene_074.enemies[0]
	var second_074 = scene_074.enemies[1]
	var third_074 = scene_074.enemies[2]
	first_074.windup = 0.5
	second_074.windup = 0.5
	if test_horde_074.can_commit_attack(third_074,victim_074):
		fail("same-direction attack saturation")
		return
	third_074.position = victim_074.position+Vector2(80,0)
	if not test_horde_074.can_commit_attack(third_074,victim_074):
		fail("other direction can attack")
		return
	third_074.position = victim_074.position+Vector2(-100,0)
	first_074.windup = 0.0
	if not test_horde_074.can_commit_attack(third_074,victim_074):
		fail("attack reservation releases immediately")
		return
	var cover_074 := Node2D.new()
	scene_074.add_child(cover_074)
	first_074.breach_target = cover_074
	second_074.breach_target = cover_074
	first_074.breach_left = 0.4
	second_074.breach_left = 0.4
	if test_horde_074.can_commit_breach(third_074,cover_074):
		fail("breach reservation cap")
		return
	first_074.breach_left = 0.0
	if not test_horde_074.can_commit_breach(third_074,cover_074):
		fail("breach reservation release")
		return
	var cache_start_074 := Vector2(470,640)
	var cache_end_074 := Vector2(650,640)
	var initial_route_074: PackedVector2Array = scene_074.level.path_between(cache_start_074,cache_end_074)
	var hits_074: int = scene_074.level.route_cache_hits
	var cached_route_074: PackedVector2Array = scene_074.level.path_between(cache_start_074,cache_end_074)
	if initial_route_074.is_empty() or cached_route_074!=initial_route_074 or scene_074.level.route_cache_hits!=hits_074+1:
		fail("exact route cache reuse")
		return
	cached_route_074.clear()
	if scene_074.level.path_between(cache_start_074,cache_end_074)!=initial_route_074:
		fail("route cache mutation isolation")
		return
	scene_074.level._rebuild_obstacles()
	if not scene_074.level.route_cache.is_empty():
		fail("geometry invalidates shared routes")
		return
	scene_074.queue_free()
	await process_frame
	print("PASS 0.74 coordinated attacks, breaches, recovery, surge and route cache")
	var exploration_068 = horde_script.new()
	exploration_068.advance_exploration(1.0,180.0)
	if exploration_068.ambush_ready("room:1",0.0,0,0,0) or not exploration_068.ambush_ready("room:1",1.0,0,0,0):
		fail("exploration requires actual movement")
		return
	exploration_068.commit_ambush("room:1")
	exploration_068.advance_exploration(8.0,180.0)
	if exploration_068.ambush_ready("room:1",1.0,0,3,0) or not exploration_068.ambush_ready("room:2",1.0,0,3,0) or exploration_068.ambush_ready("room:2",1.0,10,3,0) or exploration_068.ambush_ready("room:2",1.0,0,24,0):
		fail("ambush one-time zones and bounded budget")
		return
	if horde_script.ambush_pack_size(3,35,9)!=1 or horde_script.combat_pressure(0.2,20)>=horde_script.combat_pressure(1.0,0):
		fail("ambush capacity and dynamic pressure")
		return
	print("PASS 0.68 exploration movement, zone cooldown and combat pressure")
	var no_hearing = horde_script.new()
	if no_hearing.has_method("register_noise") or no_hearing.has_method("noise_ready") or no_hearing.ambush_ready("room:1",0.0,0,0,0):
		fail("no noise-triggered ambush")
		return
	no_hearing.advance_exploration(10.0,0.0)
	if no_hearing.ambush_ready("room:1",0.0,0,0,0) or horde_script.reinforcement_size(2)!=3 or horde_script.reinforcement_size(3)!=5:
		fail("stationary no ambush and boss budget")
		return
	print("PASS 0.96.2 no sound-triggered ambush; reinforcement phase sizes unchanged")
	var classes = preload("res://systems/classes.gd")
	var training_path := "user://training_test.cfg"
	if FileAccess.file_exists(training_path):
		DirAccess.remove_absolute(training_path)
	if Profile.train("medic","active",training_path)==OK:
		fail("training cannot spend unearned points")
		return
	if Profile.record(true,40,0,training_path)!=OK or classes.available(Profile.read(training_path))!=3:
		fail("legacy XP converts to training points")
		return
	if Profile.train("medic","active",training_path)!=OK or Profile.select_class("medic",training_path)!=OK:
		fail("training persistence")
		return
	var class_arena = load("res://scenes/mission.tscn").instantiate()
	class_arena.profile_path = training_path
	root.add_child(class_arena)
	class_arena.set_physics_process(false)
	await physics_frame
	var trainee = class_arena.player
	if trainee.class_id!="medic" or trainee.active_rank!=1 or trainee.activate_ability():
		fail("class load and full-health ability guard")
		return
	trainee.health = 50.0
	if not trainee.activate_ability() or trainee.health!=85.0 or trainee.activate_ability():
		fail("medic healing and cooldown")
		return
	trainee.configure_class({"class_id":"heavy","skill_heavy_passive":1})
	trainee.health = 100.0
	if not trainee.activate_ability() or trainee.damage_reduction()<0.45:
		fail("heavy fortification")
		return
	trainee.configure_class({"class_id":"assault"})
	var normal_interval: float = trainee.weapon_spec()["interval"]
	if not trainee.activate_ability() or float(trainee.weapon_spec()["interval"])>=normal_interval:
		fail("assault rapid fire")
		return
	trainee.advance(40.0,Vector2.ZERO,Vector2.RIGHT)
	if trainee.ability_left!=0.0 or trainee.ability_cooldown!=0.0:
		fail("ability timer expiry")
		return
	# New class abilities must preserve all original skills and share energy.
	var ability_rules_0979 = preload("res://systems/class_abilities.gd")
	if classes.SKILLS.size()!=9 or classes.can_train({"xp":5000},"assault","support"):
		fail("new skill prerequisites")
		return
	trainee.configure_class({"class_id":"assault","skill_assault_tactical":2,"skill_assault_support":3})
	if not trainee.activate_secondary("tactical") or not is_equal_approx(trainee.ability_energy,75.0) or trainee.movement_ability_factor()<=1.2 or trainee.activate_secondary("tactical"):
		fail("sprint energy, speed and cooldown")
		return
	var spread_before_0979: float = trainee.weapon_spec()["spread"]
	if not trainee.activate_secondary("support") or trainee.weapon_spec()["spread"]>=spread_before_0979 or not is_equal_approx(trainee.ability_energy,35.0):
		fail("focus shared energy and weapon cache invalidation")
		return
	if not trainee.activate_ability() or trainee.ability_energy!=5.0:
		fail("primary shares secondary energy pool")
		return
	trainee.advance_abilities(1.0)
	if trainee.ability_energy!=5.0:
		fail("energy regeneration delay")
		return
	trainee.advance_abilities(2.0)
	if not is_equal_approx(trainee.ability_energy,11.0):
		fail("energy regeneration accounts for partial delay")
		return
	trainee.advance_abilities(60.0)
	if trainee.ability_energy!=ability_rules_0979.MAX_ENERGY or trainee.movement_ability_factor()!=1.0 or not is_equal_approx(float(trainee.weapon_spec()["spread"]),spread_before_0979):
		fail("ability expiry and capped regeneration")
		return
	trainee.configure_class({"class_id":"medic","skill_medic_tactical":2,"skill_medic_support":2})
	trainee.health = 50.0
	if not trainee.activate_secondary("tactical"):
		fail("continuous treatment activation")
		return
	trainee.advance_abilities(8.0)
	if not is_equal_approx(trainee.health,75.0):
		fail("continuous treatment stops at duration")
		return
	if trainee.activate_secondary("support"):
		fail("area ability requires validated target")
		return
	trainee.configure_class({"class_id":"heavy","skill_heavy_support":3})
	var before_barrier_0979: float = trainee.damage_reduction("blast")
	if not trainee.activate_secondary("support") or trainee.damage_reduction("blast")<=before_barrier_0979 or trainee.movement_ability_factor()>=1.0:
		fail("kinetic barrier mitigation and mobility tradeoff")
		return
	print("PASS 0.97.9 three class abilities, shared energy, independent cooldown and timed effects")
	class_arena.queue_free()
	await process_frame
	DirAccess.remove_absolute(training_path)
	print("PASS 0.13 class selection, training persistence and active abilities")
	var lighting = load("res://scenes/operation.tscn").instantiate()
	lighting.profile_path = PATH
	root.add_child(lighting)
	lighting.set_physics_process(false)
	await physics_frame
	lighting.set_environment_period(0)
	lighting.sector = 2
	lighting.player.position = Vector2(2910,640)
	lighting._update_environment_lighting(1.0,false)
	if lighting.scene_lights.size()!=3 or lighting.scene_lights[0].position.x<2400.0 or lighting.ambient_light.color.b<=lighting.ambient_light.color.r:
		fail("sector lighting pool")
		return
	var ambient_db: float = lighting.sound.ambience.volume_db
	lighting.sound.play_at("pistol",lighting.player.position,-5.0)
	lighting.sound.advance(1.0)
	if lighting.sound.ambience.volume_db!=ambient_db or not lighting.sound.voices[0] is AudioStreamPlayer:
		fail("fixed audio gain and nonpositional voice")
		return
	lighting.queue_free()
	await process_frame
	print("PASS 0.96.2 sector lighting and fixed audio gain")
	var arsenal_path := "user://expanded_arsenal_test.cfg"
	if FileAccess.file_exists(arsenal_path):
		DirAccess.remove_absolute(arsenal_path)
	if Weapons.DATA.size()!=16 or Profile.set_start_weapon(3,arsenal_path)==OK or Profile.set_start_weapon(15,arsenal_path)==OK:
		fail("new weapon lock")
		return
	if Profile.record(false,0,0,arsenal_path,[],[{"weapon":3,"tier":2}])!=OK or Weapons.unlocked(3,Profile.read(arsenal_path)):
		fail("defeat cannot unlock weapon")
		return
	if Profile.record(true,0,0,arsenal_path,[],[{"weapon":3,"tier":2},{"weapon":5,"tier":1}])!=OK or Profile.set_start_weapon(5,arsenal_path)!=OK:
		fail("new weapon extraction unlock")
		return
	var expanded = load("res://scenes/operation.tscn").instantiate()
	expanded.profile_path = arsenal_path
	root.add_child(expanded)
	expanded.set_physics_process(false)
	await physics_frame
	var equipped = expanded.player
	if equipped.weapon!=5 or equipped.magazines.size()!=Weapons.DATA.size() or equipped.available_weapons[4]:
		fail("expanded loadout migration")
		return
	equipped.set_rarity(4,2)
	if not equipped.available_weapons[4] or equipped.magazines[4]!=6:
		fail("weapon usable in current operation")
		return
	equipped.switch_weapon()
	if equipped.weapon!=0:
		fail("expanded weapon cycle")
		return
	var new_cache := false
	for item in expanded.level.weapon_caches:
		if int(item["weapon"])>=3:
			new_cache = true
	if not new_cache:
		fail("operation contains new weapons")
		return
	var prop_types: Array[String] = []
	for prop in expanded.level.props:
		prop_types.append(str(prop["kind"]))
	for required in ["cargo","barrier","wreck"]:
		if required not in prop_types:
			fail("missing distinctive operation prop "+required)
			return
	if equipped.weapon_spec(0)["capacity"]!=12 or equipped.weapon_spec(5)["capacity"]!=5:
		fail("cached weapon stats")
		return
	expanded.queue_free()
	await process_frame
	DirAccess.remove_absolute(arsenal_path)
	print("PASS 0.15 six weapons, extraction unlocks and save migration")
	var boss_path := "user://boss_armor_test.cfg"
	if FileAccess.file_exists(boss_path):
		DirAccess.remove_absolute(boss_path)
	if Profile.upgrade_armor("vest",boss_path)==OK:
		fail("locked armor upgrade")
		return
	if Profile.record(true,32,500,boss_path,["vest"])!=OK or Profile.upgrade_armor("vest",boss_path)!=OK:
		fail("armor upgrade purchase")
		return
	var armor_data := Profile.read(boss_path)
	if armor_data["armor_rank_vest"]!=1 or armor_data["cash"]!=420 or armor_data["parts"]!=1:
		fail("armor rank and currency conservation")
		return
	var finale = load("res://scenes/operation.tscn").instantiate()
	finale.profile_path = boss_path
	root.add_child(finale)
	finale.set_physics_process(false)
	await physics_frame
	if not is_equal_approx(finale.player.damage_reduction(),0.18):
		fail("upgraded armor applied")
		return
	finale.sector = 2
	finale.player.position = Vector2(2910,640)
	finale.operation.activated[2] = true
	finale.sector_spawned = finale._quota()-1
	finale.sector_kills = finale._quota()-1
	finale.spawn_timer = 0.0
	finale._advance_operation(0.016)
	if not is_instance_valid(finale.active_boss) or finale.enemies.size()!=1:
		fail("authored boss spawns as final encounter")
		return
	var warden = finale.active_boss
	warden.position = Vector2(3000,640)
	await physics_frame
	finale._update_hud()
	if not finale.boss_panel.visible or finale.boss_health.max_value!=950.0:
		fail("boss health HUD")
		return
	warden.hit(340.0,Vector2.RIGHT*100.0)
	if warden.phase!=2:
		fail("boss phase two")
		return
	finale._advance_boss_reinforcements(0.016)
	if finale.boss_reinforcement_spawned<1 or finale.boss_reinforcement_spawned>3 or finale.sector_spawned!=finale._quota() or finale.sector_kills!=finale._quota()-1:
		fail("boss reinforces without increasing objective quota")
		return
	var spawned_069: int = finale.boss_reinforcement_spawned
	for add_069 in finale.enemies.duplicate():
		if add_069!=warden:
			if not add_069.reinforcement_encounter:
				fail("boss reinforcement identity")
				return
			finale._damage(add_069,9999.0)
	if finale.sector_kills!=finale._quota()-1:
		fail("reinforcement deaths cannot complete quota")
		return
	# Existing reward fixture checks a single boss kill; clear pending
	# reinforcements in this isolated test before proceeding.
	finale.boss_reinforcement_pending = 0
	finale.boss_reinforcement_phase = 3
	print("PASS 0.69 real boss phase reinforcements and separate counters")
	warden.hit(320.0,Vector2.RIGHT*100.0)
	if warden.phase!=3:
		fail("boss phase three")
		return
	warden.begin_special("pulse")
	finale.player.position = Vector2(3200,640)
	warden.advance(1.2)
	if finale.player.health!=100.0:
		fail("telegraphed pulse is dodgeable")
		return
	finale.player.position = Vector2(2910,640)
	await physics_frame
	warden.begin_special("fan")
	var shots_before: int = finale.projectiles.shots.size()
	warden.advance(1.0)
	if finale.projectiles.shots.size()!=shots_before+7:
		fail("boss third phase fan")
		return
	if finale.interact():
		fail("boss gates terminal until defeated")
		return
	finale._damage(warden,1000.0)
	finale._advance_operation(0.016)
	if finale.boss_defeated!=1 or not finale.operation.secured[2] or finale.recovered_weapons.size()!=1 or finale.boss_panel.visible:
		fail("boss defeat and unique reward")
		return
	if not finale.interact():
		fail("boss defeat unlocks terminal")
		return
	finale.player.position = Vector2(3480,640)
	finale._advance_operation(0.016)
	var boss_saved := Profile.read(boss_path)
	if finale.state!="finished" or boss_saved["boss_kills"]!=1 or boss_saved["weapon_tier_5"]!=3 or boss_saved["cash"]!=570 or boss_saved["parts"]<6:
		fail("boss reward banked on extraction")
		return
	finale.finish(true)
	if Profile.read(boss_path)["boss_kills"]!=1:
		fail("boss reward cannot duplicate")
		return
	finale.queue_free()
	await process_frame
	DirAccess.remove_absolute(boss_path)
	print("PASS 0.16 three-phase boss, extraction reward and armor upgrades")
	var workshop_path := "user://workshop_survival_test.cfg"
	if FileAccess.file_exists(workshop_path):
		DirAccess.remove_absolute(workshop_path)
	if Profile.upgrade_mod(0,"power",workshop_path)==OK or Profile.select_mod(0,"power",workshop_path)==OK:
		fail("mod purchase and installation guards")
		return
	if Profile.record(true,80,500,workshop_path)!=OK or Profile.upgrade_mod(0,"power",workshop_path)!=OK or Profile.select_mod(0,"power",workshop_path)!=OK:
		fail("mod purchase and persistent selection")
		return
	var workshop_data := Profile.read(workshop_path)
	if workshop_data["cash"]!=405 or workshop_data["parts"]!=6 or Weapons.mod_choice(workshop_data,0)!="power":
		fail("mod currency conservation")
		return
	var arena_mod = load("res://scenes/endless.tscn").instantiate()
	arena_mod.profile_path = workshop_path
	root.add_child(arena_mod)
	arena_mod.set_physics_process(false)
	await physics_frame
	if not is_equal_approx(float(arena_mod.player.weapon_spec(0)["damage"]),27.3):
		fail("mod effect in gameplay")
		return
	arena_mod.director.wave = 5
	arena_mod.director.completed = 4
	arena_mod.sector_spawned = arena_mod._quota()-1
	arena_mod.sector_kills = arena_mod._quota()-1
	arena_mod.spawn_timer = 0.0
	arena_mod._advance_endless(0.016)
	if not is_instance_valid(arena_mod.active_boss) or arena_mod.active_boss.variant!="herald" or arena_mod.active_boss.health!=arena_mod.active_boss.max_health:
		fail("survival boss and scaled health")
		return
	var herald = arena_mod.active_boss
	herald.begin_special("nova")
	herald.advance(1.2)
	if arena_mod.projectiles.shots.size()!=8:
		fail("herald radial attack")
		return
	arena_mod._damage(herald,10000.0)
	arena_mod._advance_endless(0.016)
	if arena_mod.director.completed!=5 or arena_mod.survival_bosses!=1:
		fail("survival boss wave completion")
		return
	arena_mod.finish(false)
	var bank := Profile.read(workshop_path)
	if bank["survival_bosses"]!=1 or bank["parts"]!=11:
		fail("completed survival elite reward")
		return
	arena_mod.finish(false)
	if Profile.read(workshop_path)["parts"]!=11:
		fail("survival reward duplicate")
		return
	arena_mod.queue_free()
	await process_frame
	DirAccess.remove_absolute(workshop_path)
	print("PASS 0.17 workshop modules and recurring survival bosses")
	var elemental_path := "user://elemental_mastery_test.cfg"
	if FileAccess.file_exists(elemental_path):
		DirAccess.remove_absolute(elemental_path)
	if Profile.record(true,100,900,elemental_path)!=OK or Profile.train("assault","mastery",elemental_path)==OK:
		fail("mastery prerequisites")
		return
	if Profile.train("assault","passive",elemental_path)!=OK or Profile.train("assault","passive",elemental_path)!=OK or Profile.train("assault","mastery",elemental_path)!=OK:
		fail("mastery purchase")
		return
	if Profile.upgrade_mod(0,"fire",elemental_path)!=OK or Profile.select_mod(0,"fire",elemental_path)!=OK:
		fail("element module persistence")
		return
	var elemental = load("res://scenes/mission.tscn").instantiate()
	elemental.profile_path = elemental_path
	root.add_child(elemental)
	elemental.set_physics_process(false)
	await physics_frame
	if elemental.player.mastery_rank!=1 or elemental.player.weapon_spec()["element"]!="fire":
		fail("mastery and elemental loadout")
		return
	elemental.spawn_enemy("regenerator",true)
	var regen = elemental.enemies.back()
	regen.hit(20.0)
	var wounded: float = regen.health
	regen.advance_status(1.0)
	if regen.health!=wounded:
		fail("regeneration hit delay")
		return
	regen.advance_status(2.5)
	if regen.health<=wounded or regen.health>regen.health_ceiling:
		fail("regeneration capped")
		return
	regen.apply_element("fire",3)
	regen.apply_element("fire",1)
	if regen.burn_dps!=9.0 or regen.advance_status(1.0)!=9.0 or regen.burn_left!=2.0:
		fail("burn is bounded and strongest wins")
		return
	regen.apply_element("frost",3)
	elemental.spawn_enemy("frostguard",true)
	var guard = elemental.enemies.back()
	guard.apply_element("frost",3)
	if not is_equal_approx(regen.frost_slow,0.24) or not is_equal_approx(guard.frost_slow,0.084):
		fail("element resistance")
		return
	guard.advance_status(2.1)
	if guard.frost_slow!=0.0:
		fail("frost expiration")
		return
	regen.health = 1.0
	var kills_before: int = elemental.kills
	elemental._damage(regen,regen.advance_status(0.5),Vector2.ZERO,true)
	if not regen.dead or elemental.kills!=kills_before+1:
		fail("elemental kill accounting")
		return
	elemental.queue_free()
	await process_frame
	DirAccess.remove_absolute(elemental_path)
	print("PASS 0.18 mastery, elemental modules, regeneration and resistance")
	var campaign_path := "user://campaign_progress_test.cfg"
	if FileAccess.file_exists(campaign_path):
		DirAccess.remove_absolute(campaign_path)
	var campaign = preload("res://systems/campaign.gd")
	if not campaign.unlocked(Profile.read(campaign_path),0) or campaign.unlocked(Profile.read(campaign_path),1):
		fail("campaign initial unlock")
		return
	if Profile.record(false,0,0,campaign_path,[],[],0,0,0,0,0,100.0,90.0)!=OK or campaign.unlocked(Profile.read(campaign_path),1):
		fail("failed mission cannot unlock campaign")
		return
	if Profile.record(true,0,0,campaign_path,[],[],0,0,0,0,0,300.0,85.0)!=OK:
		fail("campaign first completion")
		return
	var progress := Profile.read(campaign_path)
	if progress["campaign_stars_0"]!=3 or progress["cash"]!=80 or progress["parts"]!=2 or not campaign.unlocked(progress,1):
		fail("campaign first reward and unlock")
		return
	Profile.record(true,0,0,campaign_path,[],[],0,0,0,0,0,250.0,60.0)
	progress = Profile.read(campaign_path)
	if progress["cash"]!=80 or progress["campaign_stars_0"]!=3 or progress["campaign_time_0"]!=250.0:
		fail("campaign replay reward and personal record")
		return
	for index in range(campaign.STAGES.size()):
		var chapter = load(campaign.scene_path(index)).instantiate()
		chapter.profile_path = campaign_path
		root.add_child(chapter)
		chapter.set_physics_process(false)
		await physics_frame
		if chapter.campaign_stage!=index or chapter.mission_mode!=campaign.STAGES[index]["mode"] or (chapter.level.world_plan.is_empty() if campaign.is_open(index) else chapter.level.interiors.size()!=18):
			fail("campaign chapter configuration")
			return
		if campaign.is_open(index):
			for site in chapter.level.world_sites:
				if not chapter.level.spawn_cell_clear(site) or chapter.level.path_between(chapter.level.world_entry,site).is_empty():
					fail("campaign global traversal")
					return
			if index>=5:
				if chapter.level.annex_rooms.size()!=10 or chapter.level.path_between(chapter.level.world_entry,chapter.level.world_exit).is_empty():
					fail("expansion distinct world routes")
					return
				var goals_0986 = chapter.field_objectives
				if goals_0986.available(2) or not goals_0986.begin(goals_0986.sites[0]):
					fail("expansion final objective dependency")
					return
				var required_0986: float = goals_0986.required_hold()
				if required_0986<=0.0 or goals_0986.complete() or goals_0986.advance_hold(required_0986*0.5,goals_0986.sites[0],true):
					fail("expansion hold cannot complete early")
					return
				if goals_0986.advance_hold(required_0986,goals_0986.sites[0]+Vector2(200,0),true) or goals_0986.hold_left!=required_0986:
					fail("leaving terminal resets hold")
					return
				if not goals_0986.advance_hold(required_0986,goals_0986.sites[0],true) or not goals_0986.complete():
					fail("expansion hold completion")
					return
				if index==6:
					goals_0986.done.assign([true,true,true])
					goals_0986.advance(150.1)
					if not goals_0986.failed or goals_0986.can_extract():
						fail("rail extraction deadline")
						return
			chapter.queue_free()
			await process_frame
			continue
		for s in range(3):
			var x := float(s)*1200.0
			var start := Vector2(x+115,640)
			var goal := Vector2(x+1080,640)
			if not chapter.level.spawn_cell_clear(start) or not chapter.level.spawn_cell_clear(goal) or chapter.level.path_between(start,goal).is_empty():
				fail("campaign local traversal")
				return
			if index in [1,3] and not chapter.level.spawn_cell_clear(Vector2(x+590,800)):
				fail("campaign objective blocked")
				return
		chapter.queue_free()
		await process_frame
	if campaign.STAGES.size()!=7 or campaign.max_stars()!=21 or campaign.unlocked(Profile.read(campaign_path),5):
		fail("expanded campaign catalog and legacy unlocks")
		return
	for chapter_0986 in range(1,5):
		if Profile.record(true,0,0,campaign_path,[],[],0,0,0,0,chapter_0986,300.0,85.0)!=OK:
			fail("legacy campaign completion unlocks expansion")
			return
	if not campaign.unlocked(Profile.read(campaign_path),5) or campaign.unlocked(Profile.read(campaign_path),6):
		fail("expansion unlock ordering")
		return
	DirAccess.remove_absolute(campaign_path)
	print("PASS 0.98.6 two new regions, terminal holds, timed extraction and preserved unlocks")
	var difficulty_0987 = preload("res://systems/difficulty.gd")
	var difficulty_path_0987 := "user://difficulty_0987.cfg"
	DirAccess.remove_absolute(difficulty_path_0987)
	if Profile.read(difficulty_path_0987)["difficulty_id"]!="normal" or Profile.set_difficulty("invalid",difficulty_path_0987)==OK or Profile.set_difficulty("hard",difficulty_path_0987)!=OK:
		fail("difficulty default and validated setting")
		return
	if Profile.record(false,10,100,difficulty_path_0987,[],[],0,0,0,0,-1,0.0,100.0,[],{},"hard")!=OK:
		fail("difficulty loss save")
		return
	var loss_0987 := Profile.read(difficulty_path_0987)
	if loss_0987["cash"]!=100 or loss_0987["xp"]!=50 or loss_0987["difficulty_id"]!="hard":
		fail("no difficulty premium on uncompleted run")
		return
	if Profile.record(true,10,100,difficulty_path_0987,[],[],0,0,0,0,0,300.0,85.0,[],{},"hard")!=OK:
		fail("difficulty extraction save")
		return
	var win_0987 := Profile.read(difficulty_path_0987)
	if win_0987["cash"]!=300 or win_0987["xp"]!=330 or win_0987["campaign_hard_stars_0"]!=3 or win_0987["campaign_normal_stars_0"]!=0 or win_0987["campaign_stars_0"]!=3:
		fail("difficulty reward and isolated campaign records")
		return
	if Profile.record(false,0,0,difficulty_path_0987,[],[],0,6,0,0,-1,0.0,100.0,[],{},"nightmare")!=OK:
		fail("difficulty survival record save")
		return
	var record_0987 := Profile.read(difficulty_path_0987)
	if record_0987["best_wave_nightmare"]!=6 or record_0987["best_wave_hard"]!=0 or record_0987["best_wave"]!=6:
		fail("difficulty independent survival records")
		return
	if difficulty_0987.wave_modifier("hard",6)!="armored" or difficulty_0987.wave_modifier("nightmare",9)!="rush" or difficulty_0987.wave_modifier("nightmare",12)!="frenzy" or not difficulty_0987.wave_modifier("nightmare",15).is_empty():
		fail("difficulty wave modifier rotation")
		return
	DirAccess.remove_absolute(difficulty_path_0987)
	print("PASS 0.98.7 difficulty choice, reward eligibility, independent records and modifiers")
	var challenge_path_0989 := "user://challenge_integration_0989.cfg"
	DirAccess.remove_absolute(challenge_path_0989)
	var siege_0989 = load("res://scenes/challenge_siege.tscn").instantiate()
	siege_0989.profile_path = challenge_path_0989
	root.add_child(siege_0989)
	siege_0989.set_physics_process(false)
	await physics_frame
	siege_0989.player.class_id = "medic"
	siege_0989.player.logistics_rank = 3
	siege_0989.player.health = 40.0
	for wave_0989 in range(5):
		siege_0989.director.rest = 0.0
		siege_0989.sector_spawned = siege_0989._quota()
		siege_0989.sector_kills = siege_0989._quota()
		siege_0989.elapsed += 20.0
		siege_0989._advance_endless(0.016)
		if not is_equal_approx(siege_0989.player.health,40.0) or siege_0989.director.completed!=wave_0989+1:
			fail("siege medic checkpoint healing or wave advance")
			return
	var siege_data_0989 := Profile.read(challenge_path_0989)
	if siege_0989.state!="finished" or int(siege_data_0989["challenge_siege_normal_wins"])!=1 or int(siege_data_0989["best_wave"])!=0:
		fail("challenge scene completion and isolated record")
		return
	siege_0989.finish(true)
	if int(Profile.read(challenge_path_0989)["challenge_siege_normal_wins"])!=1:
		fail("challenge duplicate finish")
		return
	siege_0989.queue_free()
	await process_frame
	var rush_0989 = load("res://scenes/challenge_rush.tscn").instantiate()
	rush_0989.profile_path = challenge_path_0989
	root.add_child(rush_0989)
	rush_0989.set_physics_process(false)
	await physics_frame
	rush_0989.elapsed = 240.1
	rush_0989._advance_endless(0.016)
	if rush_0989.state!="finished" or int(Profile.read(challenge_path_0989)["challenge_rush_normal_wins"])!=0:
		fail("challenge scene deadline failure")
		return
	rush_0989.queue_free()
	await process_frame
	DirAccess.remove_absolute(challenge_path_0989)
	print("PASS 0.98.9 challenge scenes, medic no-heal guard, deadline and idempotent finish")
	var daily_0990 = preload("res://systems/daily_challenge.gd")
	var challenges_0990 = preload("res://systems/challenges.gd")
	var contracts_0990 = preload("res://systems/field_contracts.gd")
	var daily_path_0990 := "user://daily_integration_0990.cfg"
	DirAccess.remove_absolute(daily_path_0990)
	var daily_scene_0990 = load("res://scenes/challenge_daily.tscn").instantiate()
	daily_scene_0990.profile_path = daily_path_0990
	root.add_child(daily_scene_0990)
	daily_scene_0990.set_physics_process(false)
	await physics_frame
	var snapshot_day_0990: int = daily_scene_0990.daily_day
	if snapshot_day_0990<0 or daily_scene_0990.director.daily_day!=snapshot_day_0990 or daily_scene_0990.challenge_id!=daily_0990.contract(snapshot_day_0990):
		fail("daily scene snapshot")
		return
	var target_0990 := int(challenges_0990.value(daily_scene_0990.challenge_id,"waves",0))
	for i_0990 in range(target_0990):
		daily_scene_0990.director.rest = 0.0
		daily_scene_0990.sector_spawned = daily_scene_0990._quota()
		daily_scene_0990.sector_kills = daily_scene_0990._quota()
		daily_scene_0990.elapsed += 20.0
		daily_scene_0990._advance_endless(0.016)
	var daily_save_0990 := Profile.read(daily_path_0990)
	if daily_scene_0990.state!="finished" or int(daily_save_0990["challenge_daily_claimed_day"])!=snapshot_day_0990 or int(daily_save_0990["cash"])!=100 or int(daily_save_0990["best_wave"])!=0:
		fail("daily scene isolated completion")
		return
	daily_scene_0990.queue_free()
	await process_frame
	DirAccess.remove_absolute(daily_path_0990)
	if contracts_0990.catalog(5)!=["supply","cargo","containment"] or contracts_0990.catalog(6)!=["medical","relay","signal"] or contracts_0990.catalog(0)!=contracts_0990.IDS:
		fail("regional optional contract catalog")
		return
	var contract_fixture_0990 = contracts_0990.new()
	for id_0990 in ["medical","cargo","signal"]:
		contract_fixture_0990.entries.assign([{"id":id_0990,"at":Vector2.ZERO,"done":false}])
		if not contract_fixture_0990.begin(0):
			fail("regional contract start")
			return
		var duration_0990 := float(contracts_0990.DATA[id_0990]["duration"])
		if not contract_fixture_0990.advance(duration_0990*0.5,Vector2.ZERO,true).is_empty() or not contract_fixture_0990.advance(duration_0990,Vector2(150,0),true).is_empty():
			fail("regional contract early completion or cancellation")
			return
		if not contract_fixture_0990.begin(0):
			fail("regional contract retry")
			return
		var reward_0990: Dictionary = contract_fixture_0990.advance(duration_0990,Vector2.ZERO,true)
		if reward_0990.get("id","")!=id_0990 or contract_fixture_0990.begin(0):
			fail("regional contract single reward")
			return
	contract_fixture_0990.free()
	print("PASS 0.99.0 daily scene snapshot and regional contract guards")
	var event_path_0991 := "user://event_menu_0991.cfg"
	DirAccess.remove_absolute(event_path_0991)
	if Profile.record(true,0,0,event_path_0991)!=OK:
		fail("event menu fixture save")
		return
	var event_menu_0991 = load("res://scenes/events.tscn").instantiate()
	event_menu_0991.profile_path = event_path_0991
	root.add_child(event_menu_0991)
	await process_frame
	var milestone_button_0991 = event_menu_0991.find_child("Milestone_first_extract",true,false)
	var locked_button_0991 = event_menu_0991.find_child("Milestone_veteran",true,false)
	if not is_instance_valid(milestone_button_0991) or milestone_button_0991.disabled or not is_instance_valid(locked_button_0991) or not locked_button_0991.disabled:
		fail("event menu eligibility")
		return
	milestone_button_0991.pressed.emit()
	await process_frame
	var claimed_button_0991 = event_menu_0991.find_child("Milestone_first_extract",true,false)
	if not is_instance_valid(claimed_button_0991) or not claimed_button_0991.disabled or not bool(Profile.read(event_path_0991)["event_milestone_first_extract"]):
		fail("event menu claim and refresh")
		return
	event_menu_0991.queue_free()
	await process_frame
	DirAccess.remove_absolute(event_path_0991)
	print("PASS 0.99.1 event menu eligibility, claim and refresh")
	var special_path_0992 := "user://special_encounter_0992.cfg"
	DirAccess.remove_absolute(special_path_0992)
	var perimeter_0992 = load("res://scenes/challenge_perimeter.tscn").instantiate()
	perimeter_0992.profile_path = special_path_0992
	root.add_child(perimeter_0992)
	perimeter_0992.set_physics_process(false)
	await physics_frame
	var special_0992 = perimeter_0992.special_encounter
	if not is_instance_valid(special_0992) or perimeter_0992._feedback_goal()!=special_0992.position:
		fail("perimeter scene marker")
		return
	perimeter_0992.sector_spawned = perimeter_0992._quota()
	perimeter_0992.sector_kills = perimeter_0992._quota()
	perimeter_0992.player.position = special_0992.position+Vector2(200,0)
	perimeter_0992._advance_endless(15.0)
	if perimeter_0992.director.completed!=0 or special_0992.held!=0.0:
		fail("perimeter outside cannot advance")
		return
	perimeter_0992.player.position = special_0992.position
	perimeter_0992._advance_endless(7.0)
	if perimeter_0992.director.completed!=0 or not is_equal_approx(special_0992.held,7.0):
		fail("perimeter partial hold")
		return
	perimeter_0992._advance_endless(8.0)
	if perimeter_0992.director.completed!=1 or special_0992.held!=0.0:
		fail("perimeter confirmed wave and reset")
		return
	perimeter_0992.queue_free()
	await process_frame
	var countdown_0992 = load("res://scenes/challenge_countdown.tscn").instantiate()
	countdown_0992.profile_path = special_path_0992
	root.add_child(countdown_0992)
	countdown_0992.set_physics_process(false)
	await physics_frame
	countdown_0992.director.rest = 4.0
	countdown_0992._advance_endless(3.0)
	if countdown_0992.special_encounter.wave_left!=100.0:
		fail("countdown rest exclusion")
		return
	countdown_0992.director.rest = 0.0
	countdown_0992._advance_endless(100.1)
	if countdown_0992.state!="finished" or int(Profile.read(special_path_0992)["challenge_countdown_normal_wins"])!=0:
		fail("countdown deadline failure")
		return
	countdown_0992.queue_free()
	await process_frame
	var hunt_0992 = load("res://scenes/challenge_hunt.tscn").instantiate()
	hunt_0992.profile_path = special_path_0992
	root.add_child(hunt_0992)
	hunt_0992.set_physics_process(false)
	await physics_frame
	hunt_0992.director.wave = 2
	hunt_0992.sector_spawned = hunt_0992._quota()-1
	hunt_0992.sector_kills = hunt_0992._quota()-1
	hunt_0992.spawn_timer = 0.0
	hunt_0992._advance_endless(0.016)
	if not is_instance_valid(hunt_0992.active_boss) or hunt_0992.active_boss.variant!="herald":
		fail("special hunt boss actual spawn")
		return
	hunt_0992._damage(hunt_0992.active_boss,10000.0)
	hunt_0992._advance_endless(0.016)
	if hunt_0992.director.completed!=1 or hunt_0992.survival_bosses!=1:
		fail("special hunt boss kill")
		return
	hunt_0992.queue_free()
	await process_frame
	DirAccess.remove_absolute(special_path_0992)
	print("PASS 0.99.2 special encounter scene gates, countdown and boss spawn")
	print("PASS 0.19 campaign progression, rewards and chapter routes")
	var command = load("res://scenes/menu.tscn").instantiate()
	root.add_child(command)
	await process_frame
	if not is_instance_valid(command.primary_button) or command.mode_buttons.size()!=6 or not is_instance_valid(command.multiplayer_button) or command.nav_buttons.size()!=3 or not is_instance_valid(command.preview):
		fail("command dashboard navigation and operator preview")
		return
	if command.preview.weapon!=int(command.career["weapon_start"]) or command.preview.weapon_tier!=int(command.career["weapon_tier_"+str(command.preview.weapon)]):
		fail("operator preview reflects equipped loadout")
		return
	# Wait for deferred Container sorting in headless and reject oversized layout.
	await process_frame
	await process_frame
	var menu_view_093: Rect2 = command.get_viewport_rect()
	if command.dashboard.get_global_rect().end.x>menu_view_093.size.x+1.0 or command.footer.get_global_rect().end.y>menu_view_093.size.y+1.0:
		fail("command dashboard exceeds viewport: %s / %s" % [command.dashboard.get_global_rect(),command.footer.get_global_rect()])
		return
	command.queue_free()
	await process_frame
	for name in ["inventory","training","workshop","campaign"]:
		var screen = load("res://scenes/"+name+".tscn").instantiate()
		root.add_child(screen)
		await process_frame
		if screen.theme==null or screen.get_child_count()<2:
			fail("shared interface theme "+name)
			return
		screen.queue_free()
		await process_frame
	print("PASS 0.20 command dashboard and themed navigation")
	print("PASS 0.96.3 three-column responsive command layout")
	var ui_093 = preload("res://systems/ui_theme.gd")
	var atlas_093 = preload("res://systems/ui_atlas.gd")
	if atlas_093.REGIONS.size()!=85 or not ui_093.build().get_stylebox("normal","Button") is StyleBoxTexture:
		fail("UI kit manifest and vector skin")
		return
	var modern_manifest_0963: String = atlas_093.MODERN_PATH+"manifest.json"
	if not FileAccess.file_exists(modern_manifest_0963):
		fail("required modern UI manifest missing")
		return
	var modern_data_0963: Variant = JSON.parse_string(FileAccess.get_file_as_string(modern_manifest_0963))
	if not modern_data_0963 is Dictionary or not modern_data_0963.get("assets") is Dictionary or modern_data_0963["assets"].size()!=210:
		fail("required 210 modern UI assets")
		return
	for modern_id_0963 in modern_data_0963["assets"]:
		var modern_tex_0963: Texture2D = atlas_093.modern(str(modern_id_0963))
		var modern_size_0963: Array = modern_data_0963["assets"][modern_id_0963]["size"]
		if modern_tex_0963==null or Vector2i(modern_tex_0963.get_size())!=Vector2i(int(modern_size_0963[0]),int(modern_size_0963[1])) or atlas_093.art(str(modern_id_0963))!=modern_tex_0963:
			fail("modern art missing, wrong size or fallback selected: "+str(modern_id_0963))
			return
	print("PASS 0.96.3 all 210 modern UI textures loaded at native dimensions")
	if atlas_093.available():
		for key_093 in atlas_093.catalog_ids():
			var texture_093: Texture2D = atlas_093.art(key_093)
			if texture_093==null or texture_093.get_size().x<=8 or texture_093.get_size().y<=8:
				fail("invalid UI crop "+str(key_093))
				return
	var dossier_093 = load("res://scenes/dossier.tscn").instantiate()
	dossier_093.profile_path = PATH
	root.add_child(dossier_093)
	await process_frame
	for tab_093 in range(3):
		dossier_093.show_section(tab_093)
		if dossier_093.section!=tab_093 or dossier_093.list.get_child_count()<4:
			fail("dossier navigation")
			return
	dossier_093.show_section(2)
	if dossier_093.list.get_child_count()<21:
		fail("dossier missing nine infected, five elites, two bosses or planned entries")
		return
	print("PASS 0.97.5 dossier threat and elite catalog")
	dossier_093.show_section(4)
	if dossier_093.section!=4 or dossier_093.list.get_child_count()!=30:
		fail("mastery dossier all tracks and progress meters")
		return
	dossier_093.show_section(3)
	if dossier_093.catalog_grid==null or dossier_093.catalog_grid.get_child_count()!=atlas_093.catalog_ids().size() or dossier_093.skin_grid==null or dossier_093.skin_grid.get_child_count()!=10:
		fail("complete visual catalog")
		return
	if root.content_scale_aspect!=Window.CONTENT_SCALE_ASPECT_EXPAND:
		fail("fullscreen aspect must expand")
		return
	print("PASS 0.94 complete asset catalog and expanded display")
	dossier_093.queue_free()
	await process_frame
	print("PASS 0.93 shared UI skins, atlas regions and offline dossier")
	var visual = load("res://scenes/operation.tscn").instantiate()
	visual.profile_path = PATH
	root.add_child(visual)
	visual.set_physics_process(false)
	await physics_frame
	if not visual._feedback_goal().is_equal_approx(visual.operation.BEACONS[0]):
		fail("contextual waypoint")
		return
	visual.operation.activated[0] = true
	if visual._feedback_goal().is_finite():
		fail("no waypoint during ambush")
		return
	visual.player.take_damage(12.0)
	if visual.feedback_layer.damage_left<=0.0:
		fail("damage feedback signal")
		return
	visual.feedback_layer.notify_hit(true)
	visual.feedback_layer.notify_hit(false)
	if not visual.feedback_layer.confirmed_kill:
		fail("kill marker priority")
		return
	visual.feedback_layer.advance(1.0,false,Vector2.INF)
	if visual.feedback_layer.hit_left!=0.0 or visual.feedback_layer.damage_left!=0.0:
		fail("feedback expiration")
		return
	for i in range(30):
		visual.fx.blast(Vector2(500+i,600))
	if visual.fx.scorch.size()!=visual.fx.MAX_SCORCH or visual.fx.particles.size()>visual.fx.MAX_PARTICLES:
		fail("bounded explosion effects")
		return
	# Cache preserves the existing capacity and ordering, and never needs
	# recreation for an unrelated dynamic effect update.
	if not is_instance_valid(visual.fx.ground_decals) or not visual.fx.ground_decals.show_behind_parent:
		fail("persistent decal canvas order")
		return
	for hit_0956 in range(40):
		visual.fx.blood(Vector2(500+hit_0956,600),true)
	if visual.fx.stains.size()!=visual.fx.MAX_STAINS:
		fail("persistent decal blood capacity")
		return
	var decal_count_0956: int = visual.fx.stains.size()
	visual.fx.set_decal_reference(true)
	if visual.fx.ground_decals.visible or visual.fx.stains.size()!=decal_count_0956:
		fail("persistent decal A/B reference")
		return
	visual.fx.set_decal_reference(false)
	if not visual.fx.ground_decals.visible or visual.fx.stains.size()!=decal_count_0956:
		fail("persistent decal cache restore")
		return
	visual.toggle_pause()
	if visual.controls.enabled or visual.feedback_layer.active:
		fail("pause blocks feedback and controls")
		return
	visual.toggle_pause()
	if not visual.controls.enabled or not visual.feedback_layer.active:
		fail("resume enables controls")
		return
	visual.queue_free()
	await process_frame
	print("PASS 0.21 contextual HUD, feedback and bounded blast effects")
	var animation = load("res://scenes/mission.tscn").instantiate()
	animation.profile_path = PATH
	root.add_child(animation)
	animation.set_physics_process(false)
	await physics_frame
	var operator_art = animation.player.art
	operator_art.update_art(0.10,Vector2.RIGHT,Vector2.RIGHT)
	if not operator_art.moving_visual or operator_art.foot_pose!="run":
		fail("velocity-driven animation")
		return
	var phase: float = operator_art.stride_phase
	operator_art.update_art(0.005,Vector2.ZERO,Vector2.RIGHT)
	if not operator_art.moving_visual or operator_art.stride_phase==phase:
		fail("movement hysteresis")
		return
	operator_art.update_art(0.3,Vector2.ZERO,Vector2.RIGHT)
	if operator_art.moving_visual or operator_art.foot_pose!="idle":
		fail("movement settles")
		return
	animation.player.consume_shot()
	operator_art.update_art(0.07,Vector2.ZERO,Vector2.RIGHT)
	if operator_art.flash!=0.0 or operator_art.shot_pose_left<=0.0:
		fail("shot recovery outlasts muzzle flash")
		return
	if not animation.player.reload() or not operator_art.reload_active:
		fail("reload first-frame pose")
		return
	animation.player.switch_weapon()
	if operator_art.reload_active or operator_art.reload_pose!=0.0:
		fail("cancelled reload animation")
		return
	# Separate locomotion and aim, including walking while reloading.
	for direction_063 in range(8):
		var heading_063 := Vector2.from_angle(float(direction_063-2)*PI/4.0)
		operator_art.update_art(0.25,heading_063,Vector2.RIGHT)
		if operator_art.operator_aim_row!=2 or operator_art.operator_move_row!=direction_063:
			fail("operator independent movement and aim rows")
			return
		for weapon_063 in range(Weapons.DATA.size()):
			var family_063: String = Weapons.DATA[weapon_063]["pose"]
			var interval_063: float = float(Weapons.DATA[weapon_063]["interval"])
			operator_art.clear_weapon_animation()
			operator_art.begin_shot(interval_063)
			if operator_art.operator_upper_state(true)!="shoot" or operator_art.operator_upper_frame("shoot",3)!=0:
				fail("operator shot start")
				return
			operator_art.shot_pose_left = operator_art.shot_pose_duration*0.12
			if operator_art.operator_upper_frame("shoot",3)!=2:
				fail("operator rapid shot final pose")
				return
			operator_art.flash = 0.06
			operator_art.begin_reload()
			operator_art.reload_pose = 0.5
			if operator_art.flash!=0.0 or operator_art.shot_pose_left!=0.0 or operator_art.operator_upper_state(true)!="reload" or operator_art.operator_upper_frame("reload",15)!=7 or operator_art.operator_lower_key(true)=="idle":
				fail("operator reload and independent gait")
				return
			if OS.get_environment("COLAPSO_REQUIRE_SURVIVOR")=="1" and not operator_art.survivor_frames.has("survivor_"+family_063+"_reload"):
				fail("operator weapon family unavailable")
				return
	operator_art.flash = 0.06
	operator_art.recoil = 4.0
	animation.player.switch_weapon()
	if operator_art.flash!=0.0 or operator_art.recoil!=0.0 or operator_art.reload_active or animation.player.reload_duration!=0.0:
		fail("operator weapon switch visual cleanup")
		return
	print("PASS 0.63 independent aim and gait, all weapons, shot and reload transitions")
	if OS.get_environment("COLAPSO_REQUIRE_OPERATOR")=="1":
		animation.player.grant_run_weapon(3,1)
		if not animation.player.select_weapon(3) or not operator_art.uses_operator_atlas():
			fail("operator carbine atlas not active in gameplay")
			return
		var operator_texture_064: Texture2D = operator_art.operator_atlas
		if operator_texture_064.resource_path!="res://assets/art/operator_runtime/operator.png" or operator_texture_064.get_size()!=Vector2(2816,1024):
			fail("operator exact runtime atlas")
			return
		for dir_064 in range(8):
			var aim_064 := Vector2.from_angle(float(dir_064-2)*PI/4.0)
			operator_art.clear_weapon_animation()
			operator_art.update_art(0.25,Vector2.RIGHT,aim_064)
			var row_064: int = operator_art.operator_render_row(true)
			if row_064!=dir_064 or operator_art.operator_render_column(true) not in range(3,9):
				fail("operator directional movement")
				return
			operator_art.begin_shot(0.17)
			var firing_064: int = operator_art.operator_render_column(true)
			if firing_064 not in [9,10] or operator_art.operator_render_row(true)!=(2 if dir_064==3 else (6 if dir_064==5 else dir_064)):
				fail("operator clean shot pose and corrected direction")
				return
			operator_art.begin_reload()
			operator_art.reload_pose = 0.5
			if operator_art.operator_render_column(true)!=15:
				fail("operator reload pose")
				return
		operator_art.flash = 0.06
		animation.player.switch_weapon(-1)
		if operator_art.uses_operator_atlas() or operator_art.flash!=0.0 or animation.player.reload_duration!=0.0:
			fail("operator previous weapon cleanup and appropriate rig")
			return
		if not animation.player.select_weapon(3) or not operator_art.uses_operator_atlas():
			fail("operator return to carbine")
			return
		print("PASS 0.64 real operator carbine atlas, eight aim directions and weapon transitions")
		# Exercise all 64 simultaneous movement/aim combinations without
		# mistaking the existence of a full-body texture for correct rendering.
		for aim_row_087 in range(8):
			var aim_087 := Vector2.from_angle(float(aim_row_087-2)*PI/4.0)
			for move_row_087 in range(8):
				var travel_087 := Vector2.from_angle(float(move_row_087-2)*PI/4.0)
				operator_art.clear_weapon_animation()
				operator_art.update_art(0.25,travel_087,aim_087)
				if not operator_art.operator_draws_full_body(true):
					fail("operator carbine identity during independent movement and aim")
					return
				operator_art.begin_shot(0.12)
				if not operator_art.operator_draws_full_body(true):
					fail("moving operator fires with same body atlas")
					return
				operator_art.begin_reload()
				operator_art.reload_pose = 0.5
				if not operator_art.operator_draws_full_body(true) or operator_art.operator_lower_key(true)=="idle":
					fail("moving operator reload preserves foot motion")
					return
		operator_art.clear_weapon_animation()
		operator_art.update_art(0.3,Vector2.ZERO,Vector2.RIGHT)
		if not operator_art.operator_draws_full_body(false):
			fail("stationary carbine retains approved atlas")
			return
		# A single terminal body animation for every weapon, locked to
		# the facing at knockdown. No old standing rig on pistol death.
		for gun_087 in range(Weapons.DATA.size()):
			animation.player.grant_run_weapon(gun_087,1)
			if not animation.player.select_weapon(gun_087):
				fail("operator weapon fixture")
				return
			var heading_087 := Vector2.from_angle(float(gun_087-2)*PI/4.0)
			operator_art.update_art(0.25,Vector2.ZERO,heading_087)
			animation.player.health = 0.0
			animation.player.mark_downed()
			if not operator_art.dead or not operator_art.operator_draws_full_body(false) or operator_art.operator_death_row!=posmod(gun_087,8) or animation.player.select_weapon(0):
				fail("all weapons use locked terminal operator pose")
				return
			operator_art.update_art(0.31,Vector2.ZERO,-heading_087)
			if operator_art.operator_render_column(false)!=20:
				fail("operator fall intermediate")
				return
			operator_art.update_art(0.35,Vector2.ZERO,-heading_087)
			if operator_art.operator_render_column(false)!=21 or operator_art.operator_death_row!=posmod(gun_087,8) or not is_equal_approx(operator_art.fall,1.0):
				fail("operator persistent prone direction")
				return
			animation.player.health = 100.0
			animation.player.restore_after_revive()
			if operator_art.dead or operator_art.fall!=0.0 or operator_art.operator_layered_hold!=0.0 or operator_art.reload_active:
				fail("operator revive clean visual state")
				return
		animation.player.select_weapon(3)
		print("PASS 0.87 operator twin-stick combinations and all weapon knockdowns")
	animation.spawn_enemy("walker",true)
	var animated_enemy = animation.enemies.back()
	animated_enemy.art.finish_attack()
	if animated_enemy.art.strike_left<=0.0:
		fail("attack follow-through")
		return
	animated_enemy.hit(25.0,Vector2.RIGHT*120.0)
	if animated_enemy.art.strike_left!=0.0 or animated_enemy.art.impact_offset.x<=0.0:
		fail("directional stagger feedback")
		return
	animation._damage(animated_enemy,999.0,Vector2.RIGHT*200.0)
	if not animated_enemy.art.dead or animated_enemy.art.fall!=0.0 or animated_enemy.art.death_travel>22.0:
		fail("directional death initiation")
		return
	animated_enemy.art.update_art(0.5,Vector2.ZERO,Vector2.ZERO)
	if animated_enemy.art.fall!=1.0:
		fail("death settles")
		return
	animation.queue_free()
	await process_frame
	print("PASS 0.22 animation transitions, follow-through and directional death")
	var art_script_044 = load("res://systems/actor_art.gd")
	var profiles_044 := {}
	for kind_044 in ["walker","runner","brute","spitter","charger","shielded","bloater","regenerator","frostguard"]:
		var actor_044 = art_script_044.new()
		actor_044.kind = kind_044
		root.add_child(actor_044)
		profiles_044[str(actor_044.visual_profile)] = true
		actor_044.stride_phase = 0.0
		actor_044.update_art(0.1,Vector2.RIGHT,Vector2.RIGHT)
		if not actor_044.moving_visual or actor_044.stride_phase<=0.0:
			fail("infected locomotion profile")
			return
		actor_044.queue_free()
	if profiles_044.size()!=9 or art_script_044.motion_profile("runner")[0]<=art_script_044.motion_profile("brute")[0]:
		fail("distinct infected gait profiles")
		return
	if art_script_044.attack_extension(0.5,1.0,0.0,0.1)!=0.5 or art_script_044.attack_extension(0.0,1.0,0.05,0.1)!=0.5:
		fail("continuous attack curve")
		return
	await process_frame
	print("PASS 0.44 nine infected motion profiles and continuous attack recovery")
	var identity = load("res://scenes/mission.tscn").instantiate()
	identity.profile_path = PATH
	root.add_child(identity)
	identity.set_physics_process(false)
	await physics_frame
	var skins: Array[Texture2D] = []
	for id in ["assault","medic","heavy"]:
		identity.player.configure_class({"class_id":id})
		identity.player.configure_armor({"armor_rank_vest":3})
		if identity.player.art.class_id!=id or identity.player.art.armor_ranks["vest"]!=3:
			fail("operator identity synchronization")
			return
		skins.append(identity.player.art.identity_texture())
	if skins[0]==skins[1] or skins[0]==skins[2] or skins[1]==skins[2]:
		fail("unique class equipment assets")
		return
	identity.player.health = 50.0
	if not identity.player.activate_ability() or identity.player.art.ability_glow<=0.0:
		fail("class activation visual")
		return
	var textures: Array[Texture2D] = []
	for enemy_kind in ["brute","bloater","charger","shielded"]:
		identity.spawn_enemy(enemy_kind,true)
		textures.append(identity.enemies.back().art.body_texture())
	if textures[0]==textures[1] or textures[2]==textures[3]:
		fail("distinct special infected assets")
		return
	identity.queue_free()
	await process_frame
	print("PASS 0.23 unique class kits, armor ranks and infected silhouettes")
	var gear_actor_048 = load("res://systems/actor_art.gd").new()
	root.add_child(gear_actor_048)
	if gear_actor_048.gear_textures.size()!=6:
		fail("six tactical equipment renders")
		return
	for key_048 in gear_actor_048.GEAR_KEYS:
		var texture_048: Texture2D = gear_actor_048.gear_textures[key_048]
		if maxi(texture_048.get_width(),texture_048.get_height())<256 or maxi(texture_048.get_width(),texture_048.get_height())>512:
			fail("tactical texture budget")
			return
	gear_actor_048.configure_identity("medic",{"vest":3})
	if gear_actor_048.identity_texture()!=gear_actor_048.gear_textures["class_medic"]:
		fail("rendered equipment selection")
		return
	gear_actor_048.queue_free()
	await process_frame
	print("PASS 0.48 rendered class kits and three armor pieces")
	var demolition = load("res://scenes/mission.tscn").instantiate()
	demolition.profile_path = PATH
	root.add_child(demolition)
	demolition.set_physics_process(false)
	await physics_frame
	var fixture := Rect2(490,585,80,30)
	var center := fixture.get_center()
	if not demolition.level.spawn_cell_clear(center):
		fail("destruction fixture initially blocked")
		return
	demolition.level._prop(fixture,"barricade")
	var wood: Object = demolition.level.props.back()["body"]
	var revision: int = demolition.level.nav_revision
	await physics_frame
	demolition._hit_prop(wood,40.0)
	if not demolition.level.damageables.has(wood) or demolition.level.damageables[wood]["hp"]!=55.0 or demolition.level.spawn_cell_clear(center):
		fail("partial barricade damage preserves collision")
		return
	demolition._hit_prop(wood,60.0,Vector2.RIGHT*100.0)
	if demolition.level.damageables.has(wood) or not demolition.level.spawn_cell_clear(center) or demolition.level.nav_revision<=revision or demolition.fx.fragments.is_empty():
		fail("destruction opens route and emits debris")
		return
	var count_before: int = demolition.level.rubble.size()
	demolition._hit_prop(wood,1000.0)
	if demolition.level.rubble.size()!=count_before:
		fail("destruction cannot duplicate")
		return
	# Real zombie hit against a fresh barricade, using the existing
	# collision ray, animation, signal and destruction pipeline.
	demolition.level._prop(fixture,"barricade")
	var breach_069: Object = demolition.level.props.back()["body"]
	var breacher_069 = preload("res://systems/enemy.gd").new()
	breacher_069.kind = "brute"
	breacher_069.level = demolition.level
	breacher_069.target = demolition.player
	breacher_069.position = Vector2(455,600)
	demolition.player.position = Vector2(600,600)
	demolition.add_child(breacher_069)
	breacher_069.breach_hit.connect(demolition._hit_prop)
	await physics_frame
	if not demolition.level.can_enemy_breach(breach_069) or not breacher_069._try_breach(Vector2.RIGHT*145.0):
		fail("zombie commits barricade attack")
		return
	var health_069: float = demolition.player.health
	breacher_069.advance(0.70)
	if not demolition.level.damageables.has(breach_069) or demolition.level.damageables[breach_069]["hp"]!=61.0 or demolition.player.health!=health_069:
		fail("barricade contact damages cover only")
		return
	for strike_069 in range(2):
		breacher_069.attack_timer = 0.0
		breacher_069.art.cancel_attack()
		if not breacher_069._try_breach(Vector2.RIGHT*145.0):
			fail("repeat barricade attack")
			return
		breacher_069.advance(0.70)
	if demolition.level.damageables.has(breach_069) or not demolition.level.spawn_cell_clear(center):
		fail("zombie opens destroyed barricade route")
		return
	for gate_069 in demolition.level.doors.values():
		if demolition.level.can_enemy_breach(gate_069):
			fail("mission gate must not be breached")
			return
	breacher_069.queue_free()
	await process_frame
	print("PASS 0.69 real zombie barricade attack and protected mission gates")
	demolition.level._prop(Rect2(690,585,80,30),"barrier")
	var concrete: Object = demolition.level.props.back()["body"]
	await physics_frame
	demolition._hit_prop(concrete,90.0)
	if not demolition.level.damageables.has(concrete) or demolition.level.damageables[concrete]["hp"]!=90.0:
		fail("concrete blast resistance")
		return
	demolition._hit_prop(concrete,90.0)
	if demolition.level.damageables.has(concrete) or demolition.level.rubble_materials.back()!="concrete" or not demolition.drops.is_empty():
		fail("concrete debris and no currency exploit")
		return
	for i in range(12):
		demolition.fx.shatter(center,"wood",Vector2(30,20))
	if demolition.fx.fragments.size()!=demolition.fx.MAX_FRAGMENTS:
		fail("fragment budget")
		return
	demolition.fx.advance(1.0)
	if not demolition.fx.fragments.is_empty():
		fail("fragment cleanup")
		return
	demolition.queue_free()
	await process_frame
	print("PASS 0.24 destructible cover, material damage, navigation and debris budgets")
	var armory_path := "user://expanded_penetration_test.cfg"
	if FileAccess.file_exists(armory_path):
		DirAccess.remove_absolute(armory_path)
	if Profile.set_start_weapon(7,armory_path)==OK or Profile.record(true,0,0,armory_path,[],[{"weapon":6,"tier":1},{"weapon":7,"tier":1}])!=OK or Profile.set_start_weapon(7,armory_path)!=OK:
		fail("expanded arsenal save and locks")
		return
	var range_scene = load("res://scenes/operation.tscn").instantiate()
	range_scene.profile_path = armory_path
	root.add_child(range_scene)
	range_scene.set_physics_process(false)
	await physics_frame
	if range_scene.player.weapon!=7 or range_scene.player.magazines[6]!=64 or range_scene.player.magazines[7]!=4 or Weapons.preview_texture(6)==Weapons.preview_texture(7):
		fail("new weapon equipment and previews")
		return
	var available_caches := []
	for item in range_scene.level.weapon_caches:
		if int(item["weapon"])>=6:
			available_caches.append(item["weapon"])
			if not range_scene.level.spawn_cell_clear(item["at"]):
				fail("new weapon cache reachable")
				return
	if not available_caches.has(6) or not available_caches.has(7):
		fail("new physical weapon caches")
		return
	range_scene.player.position = Vector2(115,640)
	range_scene.player.facing = Vector2.RIGHT
	var targets: Array = []
	for i in range(4):
		range_scene.spawn_enemy("brute")
		var dummy = range_scene.enemies.back()
		dummy.position = Vector2(225+i*95,640)
		dummy.health = 500.0
		targets.append(dummy)
	await physics_frame
	range_scene.rng.seed = 123
	var pulse_damage: float = range_scene.player.weapon_spec()["damage"]
	if not range_scene.shoot() or range_scene.player.magazines[7]!=3:
		fail("pulse shot consumes exactly one round")
		return
	if not is_equal_approx(targets[0].health,500.0-pulse_damage) or not is_equal_approx(targets[1].health,500.0-pulse_damage*0.7) or not is_equal_approx(targets[2].health,500.0-pulse_damage*0.49) or targets[3].health!=500.0:
		fail("penetration diminishing damage and target cap")
		return
	var chain_spec_0974 := Weapons.effective(13)
	var chain_hits_0974 := {}
	chain_hits_0974[targets[0]] = {"damage":36.0,"force":Vector2.RIGHT,"at":targets[0].position,"direction":Vector2.RIGHT}
	range_scene._extend_electric_hits(chain_hits_0974,chain_spec_0974)
	if chain_hits_0974.size()!=3 or chain_hits_0974.has(targets[3]) or not is_equal_approx(float(chain_hits_0974[targets[1]]["damage"]),36.0*0.58):
		fail("electric chain unique targets, falloff and hop cap")
		return
	range_scene.player.grant_run_weapon(14,1)
	range_scene.player.select_weapon(14)
	range_scene.player.cooldown = 0.0
	var original_health_0974: float = targets[0].health
	if not range_scene.shoot() or range_scene.player_projectiles.size()!=1 or targets[0].health!=original_health_0974:
		fail("impact projectile launches without instantaneous damage")
		return
	range_scene._advance_player_projectiles(0.4)
	if not range_scene.player_projectiles.is_empty() or targets[0].health>=original_health_0974:
		fail("swept projectile resolves collision")
		return
	targets[0].health = original_health_0974
	# Run-only turret purchase and live damage on an unobstructed target.
	range_scene.cash = 200
	var tactical_0977 = range_scene.tactical_gear
	if not range_scene.buy_deploy_turret() or range_scene.cash!=110 or tactical_0977.turrets.size()!=1:
		fail("turret placement and atomic debit")
		return
	var turret_health_before_0977: float = targets[0].health
	var mastery_turret_before_0980: float = float(range_scene.player.mastery_usage.get("turret",0.0))
	tactical_0977.advance(0.05)
	if float(range_scene.player.mastery_usage.get("turret",0.0))<=mastery_turret_before_0980:
		fail("actual turret damage credited to turret mastery")
		return
	if int(tactical_0977.turrets[0]["ammo"])!=35 or targets[0].health>=turret_health_before_0977:
		fail("turret live shot and ammunition debit")
		return
	tactical_0977.advance(24.0)
	if not tactical_0977.turrets.is_empty():
		fail("turret expires")
		return
	# Elemental grenade shares existing charge count, applies live status.
	range_scene.player.grenades = 1
	range_scene.cycle_grenade_type()
	range_scene.cycle_grenade_type()
	if not range_scene.grenade() or range_scene.player.grenades!=0 or targets[0].frost_slow<=0.0 or float(range_scene.player.mastery_usage.get("grenade",0.0))<=0.0:
		fail("cryo grenade charge and exposed enemy slow")
		return
	if range_scene.grenade():
		fail("empty grenade reserve")
		return
	print("PASS 0.97.7 tactical turret, expiry and shared elemental grenade reserve")
	range_scene.player.select_weapon(7)
	range_scene.level._prop(Rect2(270,610,20,60),"barricade")
	await physics_frame
	var shielded_before: float = targets[1].health
	range_scene.player.cooldown = 0.0
	range_scene.shoot()
	if targets[1].health!=shielded_before:
		fail("cover stops piercing shots even when destroyed")
		return
	if Profile.set_secondary_weapon(7,armory_path)==OK or Profile.set_secondary_weapon(15,armory_path)==OK or Profile.set_secondary_weapon(6,armory_path)!=OK:
		fail("secondary weapon locked or duplicate selection")
		return
	var loadout_0974 := Profile.read(armory_path)
	range_scene.player.configure_weaponry(loadout_0974)
	range_scene.player.begin_campaign_run(loadout_0974)
	if range_scene.player.available_weapons.count(true)!=3 or not range_scene.player.available_weapons[6] or not range_scene.player.available_weapons[7] or range_scene.player.weapon!=0:
		fail("campaign pistol plus two persistent selections")
		return
	print("PASS 0.97.4 projectile collision, electric chain and two saved primary slots")
	range_scene.queue_free()
	await process_frame
	DirAccess.remove_absolute(armory_path)
	print("PASS 0.26 expanded weapons, new caches, limited penetration and cover")
	var recovery_path := "user://recovery_027_test.cfg"
	if FileAccess.file_exists(recovery_path):
		DirAccess.remove_absolute(recovery_path)
	var loot_rules = preload("res://systems/loot.gd")
	if Profile.record(false,0,0,recovery_path,[],[],0,0,0,0,-1,0.0,0.0,[0,7])!=OK or loot_rules.count(Profile.read(recovery_path))!=0:
		fail("failed extraction loses boxes")
		return
	if Profile.record(true,0,5000,recovery_path,["gloves","pants"],[{"weapon":0,"tier":4}],0,0,0,0,-1,0.0,100.0,[0,7,-1,99])!=OK:
		fail("recovery bank save")
		return
	var recovery_data := Profile.read(recovery_path)
	if loot_rules.count(recovery_data)!=2 or not recovery_data["owned_gloves"] or not recovery_data["equip_pants"]:
		fail("five armor slots and bounded box grades")
		return
	var reward := Profile.open_box(7,recovery_path)
	if reward.is_empty() or reward["tier"]!=4 or not Profile.open_box(7,recovery_path).is_empty() or loot_rules.count(Profile.read(recovery_path))!=1:
		fail("one-time legendary box opening")
		return
	var mods_path := "user://multislot_027_test.cfg"
	if FileAccess.file_exists(mods_path):
		DirAccess.remove_absolute(mods_path)
	if Profile.record(true,800,5000,mods_path,[],[{"weapon":0,"tier":4}])!=OK:
		fail("multislot fixture")
		return
	for id in ["power","loader","fire","frost"]:
		if Profile.upgrade_mod(0,id,mods_path)!=OK:
			fail("module purchase")
			return
	if Profile.select_mod(0,"power",mods_path)!=OK or Profile.toggle_mod(0,"loader",mods_path)!=OK or Profile.toggle_mod(0,"fire",mods_path)!=OK:
		fail("three simultaneous modules")
		return
	if Profile.toggle_mod(0,"frost",mods_path)==OK or Weapons.mod_selection(Profile.read(mods_path),0).size()!=3:
		fail("slot cap")
		return
	if Profile.toggle_mod(0,"loader",mods_path)!=OK or Profile.toggle_mod(0,"frost",mods_path)==OK:
		fail("mutually exclusive elements")
		return
	var spec_027 := Weapons.effective(0,4,0)
	Weapons.apply_loadout(spec_027,Profile.read(mods_path),0)
	if spec_027.get("element","")!="fire" or not is_equal_approx(float(spec_027["damage"]),26.0*1.36*1.05):
		fail("simultaneous modifiers applied")
		return
	var box_scene = load("res://scenes/recovery.tscn").instantiate()
	box_scene.profile_path = recovery_path
	root.add_child(box_scene)
	await process_frame
	var expected_cards_0982: int = loot_rules.GRADES.size()+loot_rules.SPECIAL_IDS.size()
	if box_scene.grid.get_child_count()!=expected_cards_0982:
		fail("recovery catalog coverage: %d/%d" % [box_scene.grid.get_child_count(),expected_cards_0982])
		return
	for grade_0982 in range(loot_rules.GRADES.size()):
		var grade_card_0982: Node = box_scene.grid.get_node_or_null("Grade_"+str(grade_0982))
		if grade_card_0982==null:
			fail("missing ordinary recovery grade %d" % grade_0982)
			return
		var single_0982: Button = grade_card_0982.find_child("OpenSingle",true,false) as Button
		var batch_button_0982: Button = grade_card_0982.find_child("OpenBatch",true,false) as Button
		if single_0982==null or batch_button_0982==null or single_0982.disabled!=(grade_0982!=0) or not batch_button_0982.disabled:
			fail("ordinary box stock and batch availability %d" % grade_0982)
			return
	for special_id_0982 in loot_rules.SPECIAL_IDS:
		var sealed_card_0982: Node = box_scene.grid.get_node_or_null("Special_"+str(special_id_0982))
		if sealed_card_0982==null:
			fail("missing sealed recovery card "+str(special_id_0982))
			return
		var sealed_button_0982: Button = sealed_card_0982.find_child("OpenSealed",true,false) as Button
		if sealed_button_0982==null or not sealed_button_0982.disabled:
			fail("sealed recovery must require earned keys")
			return
	print("PASS 0.98.2 complete recovery catalog and stock/key button guards")
	box_scene.queue_free()
	await process_frame
	DirAccess.remove_absolute(recovery_path)
	DirAccess.remove_absolute(mods_path)
	print("PASS 0.27 recovery catalog, five armor slots and three simultaneous modules")
	var items_path := "user://collection_028_test.cfg"
	if FileAccess.file_exists(items_path):
		DirAccess.remove_absolute(items_path)
	var item_rules = preload("res://systems/items.gd")
	if Profile.record(true,0,0,items_path,[],[],0,0,0,0,-1,0.0,100.0,[7,7,7])!=OK:
		fail("item fixture")
		return
	var opened_a := Profile.open_box(7,items_path)
	var opened_b := Profile.open_box(7,items_path)
	var item_data := Profile.read(items_path)
	if opened_a.is_empty() or opened_b.is_empty() or item_data["item_inventory"].size()!=2 or opened_a["item"]["id"]==opened_b["item"]["id"]:
		fail("persistent individual rewards")
		return
	var picked: Dictionary = opened_a["item"]
	var item_id := int(picked["id"])
	var item_category: String = item_rules.category(picked)
	if Profile.select_item(item_id,items_path)!=OK or item_rules.selected(Profile.read(items_path),item_category).is_empty() or Profile.salvage_item(item_id,items_path)==OK:
		fail("selected item protection")
		return
	var player_scene = load("res://scenes/mission.tscn").instantiate()
	player_scene.profile_path = items_path
	root.add_child(player_scene)
	player_scene.set_physics_process(false)
	await physics_frame
	if picked["type"]=="weapon":
		var idx := int(picked["index"])
		var expected := Weapons.effective(idx,int(picked["tier"]),0)
		item_rules.apply_weapon(expected,picked)
		var actual: Dictionary = player_scene.player.weapon_spec(idx)
		for stat in ["damage","reload","spread"]:
			if not is_equal_approx(float(expected[stat]),float(actual[stat])):
				fail("selected variant reaches weapon spec")
				return
	else:
		var chosen_slot := str(picked["slot"])
		if player_scene.player.armor_items[chosen_slot]["id"]!=item_id or player_scene.player.armor_tiers[chosen_slot]!=picked["tier"]:
			fail("selected armor reaches gameplay")
			return
	player_scene.queue_free()
	await process_frame
	var before_parts: int = Profile.read(items_path)["parts"]
	if Profile.select_item(item_id,items_path)!=OK or Profile.salvage_item(item_id,items_path)!=OK or Profile.salvage_item(item_id,items_path)==OK:
		fail("single salvage after deselection")
		return
	if Profile.read(items_path)["parts"]!=before_parts+item_rules.salvage_value(picked):
		fail("salvage reward")
		return
	var collection_scene = load("res://scenes/collection.tscn").instantiate()
	collection_scene.profile_path = items_path
	root.add_child(collection_scene)
	await process_frame
	if collection_scene.grid.get_child_count()!=1:
		fail("collection renders individual item")
		return
	collection_scene.queue_free()
	await process_frame
	DirAccess.remove_absolute(items_path)
	print("PASS 0.28 individual item variants, equip, salvage and gameplay effects")
	var sealed_path_0981 := "user://sealed_0981.cfg"
	DirAccess.remove_absolute(sealed_path_0981)
	if not Profile.open_special("elite",sealed_path_0981).is_empty() or Profile.record(true,0,0,sealed_path_0981,[],[],0,10,1,2,-1,0.0,100.0,[7,7,7])!=OK:
		fail("special keys earned only through progression")
		return
	if loot_rules.keys(Profile.read(sealed_path_0981))!=3:
		fail("boss and completed survival key accounting")
		return
	var sealed_view_0982 = load("res://scenes/recovery.tscn").instantiate()
	sealed_view_0982.profile_path = sealed_path_0981
	root.add_child(sealed_view_0982)
	await process_frame
	for id_0982 in loot_rules.SPECIAL_IDS:
		var active_card_0982: Node = sealed_view_0982.grid.get_node_or_null("Special_"+str(id_0982))
		if active_card_0982==null:
			fail("funded sealed card missing")
			return
		var active_button_0982: Button = active_card_0982.find_child("OpenSealed",true,false) as Button
		if active_button_0982==null or active_button_0982.disabled:
			fail("funded sealed box should be available")
			return
	var stock_card_0982: Node = sealed_view_0982.grid.get_node_or_null("Grade_7")
	if stock_card_0982==null:
		fail("stocked recovery card missing")
		return
	var stock_batch_0982: Button = stock_card_0982.find_child("OpenBatch",true,false) as Button
	if stock_batch_0982==null or stock_batch_0982.disabled or stock_batch_0982.text!="ABRIR 3":
		fail("batch opening reflects actual stock")
		return
	sealed_view_0982.queue_free()
	await process_frame
	var forced_rng_0982 := RandomNumberGenerator.new()
	forced_rng_0982.seed = 982
	for trial_0982 in range(32):
		var weapon_reward_0982: Dictionary = loot_rules.roll(5,forced_rng_0982,"weapon")
		var armor_reward_0982: Dictionary = loot_rules.roll(5,forced_rng_0982,"armor")
		if weapon_reward_0982["type"]!="weapon" or armor_reward_0982["type"]!="armor" or int(weapon_reward_0982["tier"])<3 or int(armor_reward_0982["tier"])<3:
			fail("sealed requisition type and minimum tier guarantees")
			return
	var sealed_0981 := Profile.open_special("elite",sealed_path_0981)
	if sealed_0981.is_empty() or sealed_0981["tier"]!=4 or int(sealed_0981["item"]["grade"])<8 or loot_rules.keys(Profile.read(sealed_path_0981))!=0 or not Profile.open_special("elite",sealed_path_0981).is_empty():
		fail("elite box guarantee and single key debit")
		return
	var batch_0981 := Profile.open_boxes(7,5,sealed_path_0981)
	if batch_0981.size()!=3 or loot_rules.count(Profile.read(sealed_path_0981))!=0:
		fail("bounded atomic ordinary batch opening")
		return
	var favorite_id_0981: int = int(sealed_0981["item"]["id"])
	var disposable_id_0981: int = int(batch_0981[0]["item"]["id"])
	var parts_before_0981: int = Profile.read(sealed_path_0981)["parts"]
	if Profile.set_favorite(favorite_id_0981,true,sealed_path_0981)!=OK or Profile.salvage_item(favorite_id_0981,sealed_path_0981)==OK or Profile.salvage_items([favorite_id_0981,disposable_id_0981],sealed_path_0981)==OK:
		fail("favorite protection in individual and bulk salvage")
		return
	var protected_0981 := Profile.read(sealed_path_0981)
	if protected_0981["item_inventory"].size()!=4 or protected_0981["parts"]!=parts_before_0981 or not protected_0981["item_inventory"][0]["favorite"] or protected_0981["item_inventory"][0]["origin"]!="elite":
		fail("favorite persistence, origin and atomic rejection")
		return
	if Profile.salvage_items([disposable_id_0981,disposable_id_0981],sealed_path_0981)==OK or Profile.salvage_items([disposable_id_0981,99999],sealed_path_0981)==OK:
		fail("duplicate or unknown salvage IDs rejected")
		return
	if Profile.salvage_items([disposable_id_0981,int(batch_0981[1]["item"]["id"])],sealed_path_0981)!=OK or Profile.read(sealed_path_0981)["item_inventory"].size()!=2:
		fail("valid bulk salvage")
		return
	DirAccess.remove_absolute(sealed_path_0981)
	print("PASS 0.98.1 earned keys, sealed rewards, batch opening and protected atomic salvage")
	var advanced_path := "user://training_029_test.cfg"
	if FileAccess.file_exists(advanced_path):
		DirAccess.remove_absolute(advanced_path)
	var rules_029 = preload("res://systems/classes.gd")
	if Profile.record(true,600,0,advanced_path)!=OK or Profile.train("heavy","specialist",advanced_path)==OK:
		fail("advanced skill prerequisite")
		return
	for skill_id in ["passive","passive","mastery","mastery","active","active","active","handling","logistics","logistics","resilience","specialist"]:
		if Profile.train("heavy",skill_id,advanced_path)!=OK:
			fail("advanced skill training "+skill_id)
			return
	if Profile.select_class("heavy",advanced_path)!=OK:
		fail("advanced class select")
		return
	var advanced_scene = load("res://scenes/mission.tscn").instantiate()
	advanced_scene.profile_path = advanced_path
	root.add_child(advanced_scene)
	advanced_scene.set_physics_process(false)
	await physics_frame
	var advanced_player = advanced_scene.player
	if advanced_player.grenades!=4 or advanced_player.grenade_capacity()!=4 or not is_equal_approx(float(advanced_player.weapon_spec()["recoil"]),float(Weapons.DATA[0]["recoil"])*0.96):
		fail("heavy skill combat effects")
		return
	var armor_before: float = advanced_player.damage_reduction()
	if not advanced_player.activate_ability() or not is_equal_approx(advanced_player.damage_reduction(),1.0-(1.0-armor_before)*0.53):
		fail("fortress protection")
		return
	advanced_player.configure_class({"class_id":"medic","skill_medic_logistics":5,"skill_medic_handling":5,"skill_medic_specialist":5})
	advanced_player.health = 40.0
	advanced_player.checkpoint_heal(20.0)
	if advanced_player.health!=70.0 or not is_equal_approx(float(advanced_player.weapon_spec()["reload"]),float(Weapons.DATA[0]["reload"])*0.90):
		fail("medic field treatment and handling")
		return
	advanced_player.configure_class({"class_id":"assault","skill_assault_handling":5,"skill_assault_logistics":5,"skill_assault_specialist":5})
	advanced_player.reserves[0] = 0
	advanced_player.resupply(2)
	if advanced_player.reserves[0]!=roundi(float(Weapons.DATA[0]["capacity"])*2.0*1.4) or not is_equal_approx(float(advanced_player.weapon_spec()["spread"]),float(Weapons.DATA[0]["spread"])*0.80):
		fail("assault logistics and accuracy")
		return
	if not advanced_player.activate_ability() or not is_equal_approx(advanced_player.ability_cooldown,26.0*0.85):
		fail("assault specialist cooldown")
		return
	advanced_scene.queue_free()
	await process_frame
	var advanced_data := Profile.read(advanced_path)
	var points_before: int = rules_029.available(advanced_data)
	var spent_before: int = rules_029.spent_in_class(advanced_data,"heavy")
	if Profile.reset_training("heavy",advanced_path)!=OK or rules_029.available(Profile.read(advanced_path))!=points_before+spent_before:
		fail("training reset refunds exactly spent points")
		return
	DirAccess.remove_absolute(advanced_path)
	print("PASS 0.29 nine skills per class, prerequisites, combat effects and point refunds")
	var signatures_030 := {}
	for stage_030 in range(4):
		var chapter_030 = load("res://scenes/campaign_%d.tscn" % (stage_030+1)).instantiate()
		root.add_child(chapter_030)
		chapter_030.set_physics_process(false)
		await physics_frame
		if not chapter_030.level.chapter_layout or chapter_030.level.world_plan.is_empty():
			fail("authored chapter layout")
			return
		var signature_030 := str(chapter_030.level.walls)+str(chapter_030.level.interiors)
		if signatures_030.has(signature_030):
			fail("unique chapter geometry")
			return
		signatures_030[signature_030] = true
		for sector_030 in range(3):
			var start_030: Vector2 = chapter_030.level.world_sites[sector_030]
			var points_030: Array[Vector2] = chapter_030.level.global_spawn_candidates(start_030)
			var reachable_030 := 0
			for point_030 in points_030:
				if chapter_030.level.spawn_cell_clear(point_030) and not chapter_030.level.path_between(point_030,start_030).is_empty():
					reachable_030 += 1
			if reachable_030<8:
				fail("chapter safe spawn routes")
				return
		for body_030 in chapter_030.level.interior_doors.values():
			chapter_030.level.opening_doors[body_030] = 0.0
		chapter_030.level.advance_doors(1.0)
		chapter_030.level.open_door(0)
		chapter_030.level.open_door(1)
		for cache_030 in chapter_030.level.caches+chapter_030.level.weapon_caches:
			if not chapter_030.level.spawn_cell_clear(cache_030["at"]) or chapter_030.level.path_between(chapter_030.level.world_entry,cache_030["at"]).is_empty():
				fail("chapter loot accessibility")
				return
		if chapter_030.level.path_between(chapter_030.level.world_entry,chapter_030.level.world_exit).is_empty():
			fail("chapter extraction route")
			return
		chapter_030.queue_free()
		await process_frame
	print("PASS 0.30 twelve authored sectors, spawn routes, loot and extraction")
	var previous_tints_031: Array[Color] = []
	for stage_031 in range(4):
		var material_scene = load("res://scenes/campaign_%d.tscn" % (stage_031+1)).instantiate()
		root.add_child(material_scene)
		material_scene.set_physics_process(false)
		await physics_frame
		if material_scene.level.raster_material_count!=7 or material_scene.level.ground_decals.size()>36:
			fail("original raster material import and decal budget")
			return
		for id_031 in material_scene.level.environment_materials:
			var material_texture: Texture2D = material_scene.level.environment_materials[id_031]
			if material_texture.get_width()!=(256 if id_031=="oil" else 2048):
				fail("material raster dimensions")
				return
		material_scene.set_environment_period(0)
		material_scene.sector = 1
		material_scene.player.position = Vector2(1800,640)
		var revision_031: int = material_scene.level.nav_revision
		material_scene._update_environment_lighting(1.0,false)
		var exterior_031: Color = material_scene.ambient_light.color
		if exterior_031 in previous_tints_031 or material_scene.scene_lights.size()!=3 or material_scene.scene_lights[0].position.distance_to(material_scene.player.position)>1200.0:
			fail("distinct chapter light profiles and bounded pool")
			return
		previous_tints_031.append(exterior_031)
		material_scene._update_environment_lighting(1.0,true)
		if not material_scene.ambient_light.color.is_equal_approx(exterior_031) or material_scene.level.nav_revision!=revision_031:
			fail("observer changed global ambient or geometry")
			return
		var field_0957 = material_scene.spatial_ambient
		var room_0957: Rect2 = material_scene.level.annex_rooms[0]
		if field_0957.coverage_at(room_0957.get_center())<0.95 or field_0957.gain==Vector3.ONE:
			fail("spatial indoor ambient coverage or gain")
			return
		var exterior_found_0957 := false
		for y_0957 in range(100,material_scene.level.HEIGHT-100,80):
			for x_0957 in range(100,material_scene.level.WIDTH-100,80):
				var sample_0957 := Vector2(x_0957,y_0957)
				if not material_scene.level.is_inside(sample_0957) and field_0957.coverage_at(sample_0957)<0.01:
					exterior_found_0957 = true
					break
			if exterior_found_0957:
				break
		if not exterior_found_0957 or material_scene.level.material!=field_0957.material or material_scene.level.ground_layer.material!=field_0957.material:
			fail("spatial ambient exterior or shader binding")
			return
		material_scene._set_spatial_ambient_reference(true)
		material_scene._update_environment_lighting(1.0,true)
		if material_scene.ambient_light.color.get_luminance()>=exterior_031.get_luminance() or material_scene.level.material!=null:
			fail("spatial ambient A/B reference")
			return
		material_scene._set_spatial_ambient_reference(false)
		if material_scene.campaign_stage==0:
			material_scene._update_environment_lighting(1.0,false)
			if not field_0957.fixed_active or field_0957.fixed_ids.is_empty() or field_0957.fixed_field_image==null:
				fail("commercial map fixed irradiance field")
				return
			if not material_scene.field_objectives.instruction(material_scene.field_objectives.sites[0],0).contains("INTERAJA"):
				fail("commercial objective interaction cue")
				return
			var cached_period_0961: int = field_0957.fixed_period
			var fixed_tex_0961: Texture2D = field_0957.fixed_textures[cached_period_0961]
			material_scene.player.position += Vector2(100,0)
			material_scene._update_environment_lighting(1.0,false)
			if field_0957.fixed_textures[cached_period_0961]!=fixed_tex_0961:
				fail("fixed irradiance changed when observer moved")
				return
		var fixed_env_0958 = material_scene.environment_system
		if fixed_env_0958.room_light_textures.is_empty() or not is_instance_valid(fixed_env_0958.fixture_decoration_layer):
			fail("fixed room light footprints or decoration cache")
			return
		for item_0958 in fixed_env_0958.fixtures:
			var id_0958 = item_0958["id"]
			if not fixed_env_0958.room_light_textures.has(id_0958):
				continue
			var cached_0958: Texture2D = fixed_env_0958.fixture_texture(item_0958,false)
			var original_0958: Texture2D = fixed_env_0958.fixture_texture(item_0958,true)
			if cached_0958==original_0958 or cached_0958.get_size()!=original_0958.get_size():
				fail("fixed room texture resolution or reference")
				return
			var image_0958 := cached_0958.get_image()
			var original_image_0958 := original_0958.get_image()
			if not is_equal_approx(image_0958.get_pixel(128,128).a,original_image_0958.get_pixel(128,128).a):
				fail("fixed room light center intensity")
				return
		fixed_env_0958.set_fixed_decoration_reference(true)
		if fixed_env_0958.fixture_decoration_layer.visible:
			fail("fixed decoration reference toggle")
			return
		fixed_env_0958.set_fixed_decoration_reference(false)
		material_scene.queue_free()
		await process_frame
	print("PASS 0.31 raster materials, bounded decals and chapter lighting")
	var level_script_032 = preload("res://systems/level.gd")
	var layout_signatures_032 := {}
	for seed_032 in [177,251,952]:
		var expanded_level = level_script_032.new()
		expanded_level.layout_seed = seed_032
		root.add_child(expanded_level)
		await physics_frame
		if expanded_level.annex_rooms.size()!=12 or expanded_level.mobile_crates.size()!=6 or expanded_level.nav.region.size.y!=66:
			fail("expanded map size and room count")
			return
		var signature_032 := str(expanded_level.annex_rooms)
		layout_signatures_032[signature_032] = true
		for room_032 in expanded_level.annex_rooms:
			var start_032 := Vector2(floorf(room_032.get_center().x/1200.0)*1200.0+115.0,640)
			if not expanded_level.spawn_cell_clear(room_032.get_center()) or expanded_level.path_between(start_032,room_032.get_center()).is_empty():
				fail("generated room is reachable")
				return
		var crate_032: Object = expanded_level.mobile_crates.keys()[0]
		var original_032: Vector2 = crate_032.position
		var rev_032: int = expanded_level.nav_revision
		for push_032 in range(12):
			if not expanded_level.push_crate(crate_032,Vector2.RIGHT,0.05):
				fail("crate can be pushed")
				return
			await physics_frame
		if crate_032.position.x<=original_032.x+40.0 or expanded_level.nav_revision<=rev_032 or expanded_level.damageables[crate_032]["rect"].get_center()!=crate_032.position:
			fail("crate collision and nav synchronized")
			return
		for push_032 in range(40):
			expanded_level.push_crate(crate_032,Vector2.RIGHT,0.05)
			await physics_frame
		if not expanded_level.mobile_crates[crate_032]["zone"].encloses(expanded_level.damageables[crate_032]["rect"]):
			fail("crate cannot block critical routes")
			return
		expanded_level.damage_prop(crate_032,999.0)
		if expanded_level.mobile_crates.has(crate_032) or expanded_level.damageables.has(crate_032):
			fail("crate destruction cleanup")
			return
		expanded_level.queue_free()
		await process_frame
	print("PASS 0.32 expanded seeded maps, accessible annexes and movable crates")
	var architecture_signatures_033 := {}
	var architecture_script_033 = preload("res://systems/architecture.gd")
	for stage_033 in range(5):
		for mirror_seed_033 in [180,257]:
			var layout_033 = level_script_032.new()
			layout_033.campaign_stage = stage_033
			layout_033.authored_operation = stage_033==4
			layout_033.layout_seed = mirror_seed_033
			root.add_child(layout_033)
			await physics_frame
			if layout_033.architecture_names.size()!=3 or layout_033.room_metadata.size()!=12 or layout_033.annex_light_anchors.size()!=9:
				fail("authored architecture metadata")
				return
			var shape_033 := str(layout_033.architecture_names)
			architecture_signatures_033[shape_033] = true
			var widths_033 := {}
			for rect_033 in layout_033.annex_rooms:
				widths_033[rect_033.size.x] = true
				var start_033 := Vector2(floorf(rect_033.get_center().x/1200.0)*1200.0+115.0,640)
				if not layout_033.spawn_cell_clear(rect_033.get_center()) or layout_033.path_between(start_033,rect_033.get_center()).is_empty():
					fail("authored complex accessibility")
					return
			if widths_033.size()<6 or layout_033.shared_openings.size()<18:
				fail("nonuniform rooms and multiple openings")
				return
			layout_033.queue_free()
			await process_frame
	if architecture_signatures_033.size()!=5 or architecture_script_033.PLANS.size()!=6:
		fail("distinct architecture profiles")
		return
	print("PASS 0.33 six architectural plans, five campaign profiles and connected rooms")
	for stage_034 in range(5):
		var world_034 = level_script_032.new()
		world_034.campaign_stage = stage_034
		world_034.authored_operation = stage_034==4
		world_034.layout_seed = 3347
		root.add_child(world_034)
		await physics_frame
		if world_034.secondary_gates.size()!=2 or world_034.core_facilities.size()!=(6 if stage_034<4 else 0):
			fail("integrated world facilities and secondary gates")
			return
		for point_034 in world_034.core_landmarks:
			var origin_034 := Vector2(floorf(point_034.x/1200.0)*1200.0+115.0,640)
			if not world_034.spawn_cell_clear(point_034) or world_034.path_between(origin_034,point_034).is_empty():
				fail("former solid building is explorable")
				return
		for boundary_034 in range(2):
			var gate_034: Rect2 = world_034.secondary_gate_rects[boundary_034]
			var y_034 := gate_034.get_center().y
			var left_034 := Vector2(gate_034.position.x-85,y_034)
			var right_034 := Vector2(gate_034.end.x+85,y_034)
			if not world_034.path_between(left_034,right_034).is_empty():
				fail("secondary gate cannot bypass progression")
				return
			world_034.open_door(boundary_034)
			if world_034.secondary_gates.has(boundary_034) or world_034.path_between(left_034,right_034).is_empty():
				fail("both routes unlock with objective")
				return
			var next_goal_034: Vector2 = world_034.gate_route(boundary_034,left_034)
			if absf(next_goal_034.y-y_034)>0.1:
				fail("nearest accessible route guidance")
				return
		world_034.queue_free()
		await process_frame
	print("PASS 0.34 concave facilities and objective-gated alternate routes")
	for stage_035 in range(4):
		var world_035 = level_script_032.new()
		world_035.campaign_stage = stage_035
		world_035.layout_seed = 901
		root.add_child(world_035)
		await physics_frame
		if world_035.polygon_facilities.size()!=3 or world_035.angled_walls.size()<18:
			fail("nonorthogonal facilities created")
			return
		for facility_035 in world_035.polygon_facilities:
			var bounds_035: Rect2 = facility_035["bounds"]
			var center_035 := bounds_035.get_center()
			var origin_035 := Vector2(floorf(center_035.x/1200.0)*1200.0+115,640)
			if not world_035.is_inside(center_035) or not world_035.spawn_cell_clear(center_035) or world_035.path_between(origin_035,center_035).is_empty():
				fail("polygon center accessible")
				return
			var polygon_035: PackedVector2Array = facility_035["polygon"]
			var diagonal_035 := false
			for i_035 in range(polygon_035.size()):
				var a_035 := polygon_035[i_035]
				var b_035 := polygon_035[(i_035+1)%polygon_035.size()]
				if absf(a_035.x-b_035.x)>1.0 and absf(a_035.y-b_035.y)>1.0:
					diagonal_035 = true
					var middle_035 := (a_035+b_035)*0.5
					var normal_035 := (b_035-a_035).normalized().orthogonal()
					var hit_035 := world_035.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(middle_035-normal_035*35.0,middle_035+normal_035*35.0,1))
					if hit_035.is_empty() or world_035.spawn_cell_clear(middle_035):
						fail("diagonal wall physics and navigation")
						return
					break
			if not diagonal_035:
				fail("actual diagonal footprint")
				return
		world_035.queue_free()
		await process_frame
	print("PASS 0.35 twelve polygon facilities, diagonal collision and navigation")
	var field_path_036 := "user://field_036_test.cfg"
	if FileAccess.file_exists(field_path_036):
		DirAccess.remove_absolute(field_path_036)
	for stage_036 in range(4):
		var field_scene_036 = load("res://scenes/campaign_%d.tscn" % (stage_036+1)).instantiate()
		field_scene_036.profile_path = field_path_036
		root.add_child(field_scene_036)
		field_scene_036.set_physics_process(false)
		await physics_frame
		var goals_036 = field_scene_036.field_objectives
		field_scene_036.weather.advance(2.0,false)
		if field_scene_036.weather.wind<=0.0:
			fail("wind without rain in campaign")
			return
		field_scene_036.weather.advance(4.0,true)
		if field_scene_036.weather.wind>0.01:
			fail("wind fades indoors")
			return
		if field_scene_036.player.available_weapons.count(true)!=1 or field_scene_036.player.weapon!=0 or field_scene_036.player.reserves[0]!=96:
			fail("campaign starts with pistol and finite ammunition")
			return
		if stage_036==0:
			var cache_047: Dictionary = field_scene_036.level.weapon_caches[0]
			cache_047["permanent"] = false
			cache_047["weapon"] = 1
			cache_047["tier"] = 0
			field_scene_036.player.position = cache_047["at"]
			field_scene_036._collect_weapon_cache()
			if not field_scene_036.player.available_weapons[1] or field_scene_036.player.magazines[1]!=30 or not field_scene_036.recovered_weapons.is_empty():
				fail("temporary crate never banks a weapon")
				return
			var rare_047: Dictionary = field_scene_036.level.weapon_caches[1]
			rare_047["permanent"] = true
			rare_047["weapon"] = 4
			rare_047["tier"] = 2
			field_scene_036.player.position = rare_047["at"]
			field_scene_036._collect_weapon_cache()
			if field_scene_036.recovered_weapons.size()!=1 or not field_scene_036.player.available_weapons[4]:
				fail("rare crate pending extraction")
				return
			var ammo_047: int = field_scene_036.player.magazines[0]
			if not field_scene_036.melee() or field_scene_036.melee() or field_scene_036.player.magazines[0]!=ammo_047:
				fail("unlimited knife independent cooldown and ammunition")
				return
		if not is_instance_valid(goals_036) or not field_scene_036.level.doors.is_empty() or not field_scene_036.level.secondary_gates.is_empty() or field_scene_036.level.world_plan.is_empty():
			fail("open campaign starts with all crossings available")
			return
		for site_036 in goals_036.sites:
			if not field_scene_036.level.spawn_cell_clear(site_036) or field_scene_036.level.path_between(field_scene_036.level.world_entry,site_036).is_empty():
				fail("distributed objective accessible")
				return
		var expansion_0984: Array = field_scene_036.level.exterior_sites
		if expansion_0984.is_empty() or expansion_0984.size()>2:
			fail("bounded exterior installations in open chapter %d; accepted=%d rejected=%s" % [stage_036,expansion_0984.size(),str(field_scene_036.level.exterior_rejections)])
			return
		for site_0984 in expansion_0984:
			var bounds_0984: Rect2 = site_0984["bounds"]
			var access_0984 := bounds_0984.get_center()+Vector2(0,40)
			if not field_scene_036.level.spawn_cell_clear(access_0984) or field_scene_036.level.path_between(field_scene_036.level.world_entry,access_0984).is_empty():
				fail("exterior installation remains accessible")
				return
			if site_0984["bodies"].size()!=2:
				fail("exterior installation physical props")
				return
			for body_0984 in site_0984["bodies"]:
				if not is_instance_valid(body_0984) or body_0984.collision_layer!=1:
					fail("exterior installation real collision")
					return
			if not field_scene_036.level.exploration_zone(access_0984).begins_with("installation:"):
				fail("exterior installation exploration identity")
				return
		for room_0984 in field_scene_036.level.annex_rooms:
			if field_scene_036.level.path_between(field_scene_036.level.world_entry,room_0984.get_center()).is_empty():
				fail("exterior expansion cannot block existing interiors")
				return
		if field_scene_036.level.path_between(field_scene_036.level.world_entry,field_scene_036.level.world_exit).is_empty():
			fail("exterior expansion cannot block extraction")
			return
		var contracts_0983 = field_scene_036.field_contracts
		if not is_instance_valid(contracts_0983) or contracts_0983.entries.size()<1 or contracts_0983.entries.size()>3:
			fail("bounded optional contracts generated")
			return
		for entry_0983 in contracts_0983.entries:
			var point_0983: Vector2 = entry_0983["at"]
			if not field_scene_036.level.spawn_cell_clear(point_0983) or field_scene_036.level.path_between(field_scene_036.level.world_entry,point_0983).is_empty():
				fail("optional contract reachable")
				return
			for main_site_0983 in goals_036.sites:
				if point_0983.distance_to(main_site_0983)<230.0:
					fail("optional contract overlaps primary objective")
					return
		if stage_036==0:
			# Validate reward integration without altering main mission counters.
			var contract_point_0983: Vector2 = contracts_0983.entries[0]["at"]
			field_scene_036.player.position = contract_point_0983
			await physics_frame
			var before_cash_0983: int = field_scene_036.cash
			if not field_scene_036._begin_field_contract() or contracts_0983.active!=0:
				fail("optional contract activation")
				return
			field_scene_036.player.position = contract_point_0983+Vector2(120,0)
			field_scene_036._advance_field_contract(5.0)
			if contracts_0983.active>=0 or field_scene_036.cash!=before_cash_0983:
				fail("leaving contract cancels without reward")
				return
			field_scene_036.player.position = contract_point_0983
			await physics_frame
			if not field_scene_036._begin_field_contract():
				fail("cancelled contract can be retried")
				return
			field_scene_036._advance_field_contract(3.1)
			if contracts_0983.completed_count!=1 or field_scene_036.cash!=before_cash_0983+25 or goals_036.completed()!=0 or field_scene_036.sector_kills!=0 or field_scene_036._begin_field_contract():
				fail("optional contract one-time reward and independent progression")
				return
			print("PASS 0.98.3 reachable optional contracts, cancellation and one-time rewards")
			# Trigger a bounded real exploration pack in a fresh campaign.
			field_scene_036.player.position = goals_036.sites[0]
			await physics_frame
			field_scene_036.camera.force_update_scroll()
			field_scene_036._advance_exploration_ambush(1.0,180.0)
			if field_scene_036.ambient_spawned<1 or field_scene_036.ambient_spawned>3 or field_scene_036.sector_spawned!=0 or field_scene_036.sector_kills!=0 or goals_036.active>=0:
				fail("campaign ambient pack without objective activation")
				return
			var spawned_068: int = field_scene_036.ambient_spawned
			var pack_068: Array = field_scene_036.enemies.duplicate()
			for live_068 in pack_068:
				if not live_068.ambient_encounter or live_068.position.distance_to(field_scene_036.player.position)<240.0 or not field_scene_036.level.spawn_cell_clear(live_068.position):
					fail("ambient encounter entry safety")
					return
			field_scene_036._advance_exploration_ambush(8.0,180.0)
			if field_scene_036.ambient_spawned!=spawned_068:
				fail("same room cannot repeatedly spawn ambushes")
				return
			# Activate a mission with the pack still present. Its deaths
			# must not grant free progress toward the objective.
			if not field_scene_036.interact():
				fail("ambient actors must not block objective activation")
				return
			for live_068 in pack_068:
				field_scene_036._damage(live_068,9999.0)
			if field_scene_036.sector_spawned!=0 or field_scene_036.sector_kills!=0 or field_scene_036.kills!=spawned_068:
				fail("ambient kills isolated from objective")
				return
			goals_036.active = -1
			print("PASS 0.68 real exploration ambush persists into objective and counters remain separate")
		field_scene_036.player.position = goals_036.extraction
		field_scene_036._advance_field_mission(0.0)
		if field_scene_036.state!="active" or goals_036.can_extract():
			fail("cannot extract before objectives")
			return
		if stage_036 in [2,3]:
			field_scene_036.player.position = goals_036.sites[2]
			if field_scene_036.interact() or goals_036.active>=0:
				fail("final research or rescue dependency")
				return
		# Nonlinear order: second task first, then first, then final.
		for objective_036 in [1,0,2]:
			field_scene_036.player.position = goals_036.sites[objective_036]
			if not field_scene_036.interact() or goals_036.active!=objective_036:
				fail("nonlinear task activation")
				return
			field_scene_036._advance_field_mission(0.2)
			if field_scene_036.enemies.is_empty():
				fail("distributed encounter spawns")
				return
			for enemy_036 in field_scene_036.enemies.duplicate():
				field_scene_036._damage(enemy_036,9999.0)
			if goals_036.completed()>0:
				field_scene_036.sector_spawned = goals_036.quota()-1
				field_scene_036.spawn_enemy()
				if not is_instance_valid(field_scene_036.active_boss) or field_scene_036.encounter_boss_role!=("subchief" if goals_036.completed()==1 else "final"):
					fail("subchief and final boss encounter slots")
					return
				field_scene_036._damage(field_scene_036.active_boss,9999.0)
			# Finish remaining quota synthetically to isolate mission state.
			field_scene_036.sector_spawned = goals_036.quota()
			field_scene_036.sector_kills = goals_036.quota()
			field_scene_036._advance_field_mission(0.0)
			if not goals_036.done[objective_036] or goals_036.active>=0:
				fail("distributed objective completion")
				return
		if not goals_036.can_extract():
			fail("all objectives unlock extraction")
			return
		if stage_036==2:
			field_scene_036.player.position = field_scene_036.vip.position
			if not field_scene_036.interact() or not field_scene_036.vip.released:
				fail("release survivor after local encounter")
				return
			field_scene_036.vip.position = goals_036.extraction
		if stage_036==3:
			goals_036.advance(1.0)
			if not is_equal_approx(goals_036.sample_left,179.0):
				fail("sample extraction deadline")
				return
		field_scene_036.player.position = goals_036.extraction
		field_scene_036._advance_field_mission(0.0)
		if field_scene_036.state!="finished":
			fail("distributed campaign successful extraction")
			return
		if stage_036==0:
			var saved_run_047 := Profile.read(field_path_036)
			if int(saved_run_047["weapon_tier_1"])!=0 or int(saved_run_047["weapon_tier_4"])<2:
				fail("temporary weapon discarded and rare weapon banked on victory")
				return
		field_scene_036.queue_free()
		await process_frame
	DirAccess.remove_absolute(field_path_036)
	print("PASS 0.98.4 exterior installation collisions, accessible routes and exploration identity")
	print("PASS 0.36 open campaign network and nonlinear mission objectives")
	var rules_047 = preload("res://systems/run_rules.gd")
	var control_script_047 = preload("res://systems/controls.gd")
	if control_script_047.response(Vector2(0.05,0))!=Vector2.ZERO or control_script_047.response(Vector2.RIGHT)!=Vector2.RIGHT:
		fail("joystick deadzone and maximum response")
		return
	var random_047 := RandomNumberGenerator.new()
	random_047.seed = 4707
	var rare_count_047 := 0
	var distribution_047 := {}
	var eligible_047 := {}
	var total_weight_047 := 0.0
	const SAMPLES_047 := 20000
	if rules_047.WEAPON_WEIGHTS.size()!=Weapons.DATA.size():
		fail("campaign cache weight table must match complete weapon catalog")
		return
	for weapon_047 in range(Weapons.DATA.size()):
		var weight_047: float = float(rules_047.WEAPON_WEIGHTS[weapon_047])
		if weight_047<0.0:
			fail("negative campaign cache weight")
			return
		if weight_047>0.0:
			eligible_047[weapon_047] = weight_047
			total_weight_047 += weight_047
	if eligible_047.is_empty() or eligible_047.has(0):
		fail("campaign cache must exclude initial pistol and include recovered weapons")
		return
	for roll_047 in range(SAMPLES_047):
		var rolled_047: Dictionary = rules_047.roll_cache(random_047)
		var weapon_id_047: int = int(rolled_047["weapon"])
		rare_count_047 += int(rolled_047["permanent"])
		if not eligible_047.has(weapon_id_047):
			fail("cache selected unavailable weapon %d" % weapon_id_047)
			return
		distribution_047[weapon_id_047] = int(distribution_047.get(weapon_id_047,0))+1
		if rolled_047["permanent"] and int(rolled_047["tier"])<1:
			fail("permanent cache quality")
			return
	var expected_rare_047: float = float(SAMPLES_047)*rules_047.PERMANENT_CACHE_CHANCE
	var sigma_rare_047 := sqrt(expected_rare_047*(1.0-rules_047.PERMANENT_CACHE_CHANCE))
	if absf(float(rare_count_047)-expected_rare_047)>5.0*sigma_rare_047 or distribution_047.size()!=eligible_047.size():
		fail("seeded campaign loot distribution: rare %d, distinct %d/%d" % [rare_count_047,distribution_047.size(),eligible_047.size()])
		return
	for weapon_047 in eligible_047:
		var chance_047: float = float(eligible_047[weapon_047])/total_weight_047
		var expected_047 := float(SAMPLES_047)*chance_047
		var sigma_047 := sqrt(expected_047*(1.0-chance_047))
		if absf(float(distribution_047.get(weapon_047,0))-expected_047)>5.0*sigma_047:
			fail("campaign cache weight mismatch for weapon %d: %d vs %.1f" % [weapon_047,distribution_047.get(weapon_047,0),expected_047])
			return
	print("PASS 0.97.6 seeded loot: all %d eligible weapons, rarity and weighted frequencies" % eligible_047.size())
	print("PASS 0.47 campaign knife, temporary weapons, rare extraction and boss progression")
	var hud_scene_048 = load("res://scenes/campaign_1.tscn").instantiate()
	var hud_path_051 := "user://hud_regression_051.cfg"
	DirAccess.remove_absolute(hud_path_051)
	DirAccess.remove_absolute(hud_path_051+".graphics")
	hud_scene_048.profile_path = hud_path_051
	root.add_child(hud_scene_048)
	hud_scene_048.set_physics_process(false)
	await process_frame
	var bounds_048: Rect2 = hud_scene_048.get_viewport().get_visible_rect()
	if hud_scene_048.hud_actions.size()!=16 or hud_scene_048.weapon_panel.get_global_rect().position.y<bounds_048.size.y-120.0 or hud_scene_048.tactical_map.get_global_rect().position.x>30.0:
		fail("reference HUD placement: %d actions / weapon %s / radar %s / viewport %s" % [hud_scene_048.hud_actions.size(),hud_scene_048.weapon_panel.get_global_rect(),hud_scene_048.tactical_map.get_global_rect(),bounds_048])
		return
	for i_051 in range(hud_scene_048.hud_actions.size()):
		var button_048: Button = hud_scene_048.hud_actions[i_051]
		var rect_051 := button_048.get_global_rect()
		if not bounds_048.encloses(rect_051):
			fail("touch button outside viewport")
			return
		for j_051 in range(i_051+1,hud_scene_048.hud_actions.size()):
			var other_051: Button = hud_scene_048.hud_actions[j_051]
			if rect_051.intersects(other_051.get_global_rect()):
				fail("overlapping action buttons "+str(button_048.get("symbol"))+" / "+str(other_051.get("symbol")))
				return
	if not hud_scene_048.previous_weapon_button.disabled or not hud_scene_048.next_weapon_button.disabled:
		fail("single weapon disables both switch buttons")
		return
	var reload_before_051: float = hud_scene_048.player.reload_left
	hud_scene_048._switch()
	hud_scene_048._previous_weapon()
	if hud_scene_048.player.reload_left!=reload_before_051 or hud_scene_048.player.weapon!=0:
		fail("single weapon switch does not interrupt reload")
		return
	if not hud_scene_048.camera.zoom.is_equal_approx(Vector2(0.84,0.84)):
		fail("wider gameplay camera")
		return
	for texture_049 in [hud_scene_048.controls.STICK_SKIN,hud_scene_048.controls.THUMB_SKIN,hud_scene_048.grenade_button.BUTTON_SKIN]:
		var image_049: Image = texture_049.get_image()
		if image_049.is_empty() or image_049.detect_alpha()!=Image.ALPHA_BLEND or image_049.get_pixel(0,0).a>0.05:
			fail("transparent HUD skin")
			return
	var stick_touch_049 := InputEventScreenTouch.new()
	stick_touch_049.index = 4
	stick_touch_049.pressed = true
	stick_touch_049.position = hud_scene_048.controls.stick_center(0)
	hud_scene_048.controls._unhandled_input(stick_touch_049)
	stick_touch_049.index = 5
	stick_touch_049.position = hud_scene_048.controls.stick_center(1)
	hud_scene_048.controls._unhandled_input(stick_touch_049)
	var grenade_048: Button = hud_scene_048.grenade_button
	hud_scene_048.player.grenades = 2
	hud_scene_048._update_hud()
	var press_048 := InputEventScreenTouch.new()
	press_048.index = 8
	press_048.pressed = true
	press_048.position = grenade_048.get_global_rect().get_center()
	grenade_048._input(press_048)
	if hud_scene_048.player.grenades!=1 or grenade_048.get("touch_id")!=8 or hud_scene_048.controls.left_id!=4 or hud_scene_048.controls.right_id!=5:
		fail("direct independent grenade touch")
		return
	press_048.pressed = false
	grenade_048._input(press_048)
	if grenade_048.get("touch_id")!=-1:
		fail("release independent action touch")
		return
	hud_scene_048.toggle_pause()
	if hud_scene_048.controls.left_id!=-1 or hud_scene_048.controls.right_id!=-1 or grenade_048.get("touch_enabled"):
		fail("pause clears independent touch ownership")
		return
	hud_scene_048.toggle_pause()
	if not grenade_048.get("touch_enabled"):
		fail("resume enables HUD touches")
		return
	hud_scene_048.cash = 200
	hud_scene_048.player.reserves[0] = 0
	hud_scene_048.player.grenades = 0
	hud_scene_048.player.health = 37.0
	hud_scene_048.player.set_equipment("vest",true)
	hud_scene_048._update_hud()
	var offer_050: Dictionary = hud_scene_048.ammo_offer()
	if not hud_scene_048.health_label.text.contains("37") or not hud_scene_048.hud_vest.text.begins_with("COLETE") or hud_scene_048.player.slot_protection("vest")<=0.0:
		fail("live health and equipped vest protection")
		return
	if not hud_scene_048.buy_ammo() or hud_scene_048.player.reserves[0]!=int(offer_050["count"]) or hud_scene_048.cash!=200-int(offer_050["price"]):
		fail("ammo purchase exact debit and credit")
		return
	if not hud_scene_048.buy_grenade() or hud_scene_048.player.grenades!=1:
		fail("grenade purchase")
		return
	var charges_0977: int = hud_scene_048.player.grenades
	for expected_0977 in ["fire","cryo","frag"]:
		hud_scene_048.cycle_grenade_type()
		if hud_scene_048.tactical_gear.grenade_id()!=expected_0977 or hud_scene_048.player.grenades!=charges_0977:
			fail("grenade selector changes only type")
			return
	hud_scene_048.cash = 0
	if hud_scene_048.buy_ammo() or hud_scene_048.buy_grenade() or hud_scene_048.buy_deploy_turret():
		fail("cannot purchase with insufficient money")
		return
	hud_scene_048.player.reserves[0] = int(Weapons.DATA[0]["reserve"])*2
	hud_scene_048.cash = 200
	if hud_scene_048.buy_ammo() or hud_scene_048.cash!=200:
		fail("no charge on full ammo")
		return
	var premium_offer_051: Dictionary = hud_scene_048.premium_offer()
	if not hud_scene_048.buy_premium() or hud_scene_048.cash!=200-int(premium_offer_051["price"]):
		fail("premium damage supply purchase")
		return
	var premium_before_051 := int(hud_scene_048.premium_rounds[0])
	hud_scene_048.player.cooldown = 0.0
	hud_scene_048.player.reload_left = 0.0
	hud_scene_048.player.magazines[0] = 2
	if not hud_scene_048.shoot() or int(hud_scene_048.premium_rounds[0])!=premium_before_051-1 or hud_scene_048.player.magazines[0]!=1:
		fail("premium charge consumed exactly once per successful shot")
		return
	if hud_scene_048.shoot() or int(hud_scene_048.premium_rounds[0])!=premium_before_051-1:
		fail("failed shot must not consume premium charge")
		return
	hud_scene_048._update_hud()
	if hud_scene_048.hud_slots.get("current")!=hud_scene_048.player.weapon or hud_scene_048.hud_slots.get("available").size()!=hud_scene_048.player.available_weapons.count(true):
		fail("live weapon slot markers")
		return
	hud_scene_048.show_crate_summary()
	if hud_scene_048.gear_notice_left<=0.0:
		fail("interactive crate summary")
		return
	grenade_048.set("held",true)
	grenade_048.call("_process",0.1)
	if float(grenade_048.get("visual_press"))<=0.0:
		fail("button press animation")
		return
	grenade_048.set("held",false)
	grenade_048.call("_process",0.2)
	if float(grenade_048.get("visual_press"))!=0.0:
		fail("button release animation")
		return
	grenade_048.call("_pulse")
	if float(grenade_048.get("visual_press"))<0.3:
		fail("short tap animation feedback")
		return
	grenade_048.call("reset_touch")
	if float(grenade_048.get("visual_press"))!=0.0:
		fail("touch reset clears animation")
		return
	print("PASS HUD non-overlap, single-weapon guard and short tap feedback")
	hud_scene_048.queue_free()
	await process_frame
	print("PASS 0.51 premium shots crate summary and animated touch feedback")
	print("PASS 0.50 live health vest and consumable purchases")
	print("PASS 0.48 circular reference HUD and independent touch action")
	print("PASS 0.49 generated transparent skins and wider camera")
	var original_052 = art_script.new()
	original_052.kind = "walker"
	root.add_child(original_052)
	if not original_052.uses_civilian_atlas() or original_052.CIVILIAN_ATLAS.get_size()!=Vector2(1536,1024) or original_052.CIVILIAN_CELL!=256:
		fail("civilian atlas missing or invalid size")
		return
	var image_052: Image = original_052.CIVILIAN_ATLAS.get_image()
	if image_052.is_empty() or image_052.get_size()!=Vector2i(1536,1024) or image_052.detect_alpha()!=Image.ALPHA_BLEND or image_052.get_pixel(0,0).a>0.05:
		fail("civilian atlas transparency")
		return
	for frame_052 in range(23):
		var rect_052: Rect2i = Rect2i(original_052.civilian_frame_region(frame_052))
		var cell_image_052: Image = image_052.get_region(rect_052)
		var used_052: Rect2i = cell_image_052.get_used_rect()
		if used_052.size.x<50 or used_052.size.y<50:
			fail("empty civilian animation frame %d" % frame_052)
			return
		for edge_052 in range(256):
			if maxf(maxf(cell_image_052.get_pixel(edge_052,0).a,cell_image_052.get_pixel(edge_052,255).a),maxf(cell_image_052.get_pixel(0,edge_052).a,cell_image_052.get_pixel(255,edge_052).a))>0.125:
				fail("civilian atlas cell clips visible artwork %d" % frame_052)
				return
	original_052.animation_clock = 0.0
	if original_052.civilian_frame()!=0:
		fail("civilian idle state")
		return
	original_052.moving_visual = true
	original_052.move_blend = 1.0
	original_052.stride_phase = 0.6
	if original_052.civilian_frame()!=4:
		fail("civilian walking state")
		return
	original_052.move_blend = 1.2
	if original_052.civilian_frame()!=8:
		fail("civilian fast gait frame")
		return
	original_052.move_blend = 1.0
	original_052.attack = 0.1
	original_052.attack_length = 0.4
	if original_052.civilian_frame() not in [10,11,12]:
		fail("civilian attack state")
		return
	original_052.cancel_attack()
	original_052.hurt = 0.1
	if original_052.civilian_frame()!=13:
		fail("civilian hit reaction")
		return
	original_052.begin_death(Vector2.RIGHT,10.0)
	if original_052.civilian_frame()!=15:
		fail("civilian fall begins")
		return
	original_052.update_art(0.5,Vector2.ZERO,Vector2.ZERO)
	if original_052.civilian_frame()!=18:
		fail("civilian fallen pose")
		return
	for elapsed_052 in [4.0,9.0,15.0,21.0]:
		original_052.corpse_age = elapsed_052
		if original_052.civilian_frame()!=18+[4.0,9.0,15.0,21.0].find(elapsed_052)+1:
			fail("civilian progressive corpse states")
			return
	for heading_052 in [0.0,PI/2.0,PI,PI*1.5]:
		var heading_vector_052 := Vector2.from_angle(float(heading_052))
		if Vector2.DOWN.rotated(original_052.civilian_frame_angle(0,heading_052)).dot(heading_vector_052)<0.99 or Vector2.RIGHT.rotated(original_052.civilian_frame_angle(17,heading_052)).dot(heading_vector_052)<0.99 or Vector2.LEFT.rotated(original_052.civilian_frame_angle(18,heading_052)).dot(heading_vector_052)<0.99:
			fail("native civilian fall and corpse direction alignment")
			return
	# Test every attack phase without relying on a particular physics frame rate.
	var motion_053 = art_script.new()
	motion_053.kind = "walker"
	root.add_child(motion_053)
	if motion_053.civilian_attack_frame(0.34,0.34,0.0,0.12)!=10 or motion_053.civilian_attack_frame(0.04,0.34,0.0,0.12)!=12 or motion_053.civilian_attack_frame(0.0,0.34,0.10,0.12)!=12 or motion_053.civilian_attack_frame(0.0,0.34,0.04,0.12)!=11 or motion_053.civilian_attack_frame(0.0,0.34,0.01,0.12)!=10:
		fail("civilian attack contact and recovery timing")
		return
	if motion_053.civilian_visual_heading(Vector2.DOWN,Vector2.RIGHT)!=Vector2.DOWN:
		fail("civilian path-aligned visual heading")
		return
	motion_053.attack = 0.2
	if motion_053.civilian_visual_heading(Vector2.DOWN,Vector2.RIGHT)!=Vector2.RIGHT:
		fail("civilian attack remains aimed at target")
		return
	motion_053.cancel_attack()
	motion_053.hurt = 0.1
	if motion_053.civilian_visual_heading(Vector2.DOWN,Vector2.RIGHT)!=Vector2.RIGHT:
		fail("civilian hit reaction heading")
		return
	motion_053.kind = "runner"
	motion_053.hurt = 0.0
	if motion_053.civilian_visual_heading(Vector2.DOWN,Vector2.RIGHT)!=Vector2.RIGHT:
		fail("other archetypes preserve original heading")
		return
	motion_053.kind = "walker"
	motion_053.begin_death(Vector2.RIGHT,10.0)
	motion_053.update_art(0.5,Vector2.ZERO,Vector2.ZERO)
	if motion_053.civilian_body_offset().distance_to(Vector2(10,0))>0.01:
		fail("civilian shadow and corpse share the same displacement")
		return
	motion_053.queue_free()
	original_052.queue_free()
	await process_frame
	print("PASS 0.53 civilian path heading attack recovery and corpse anchor")
	print("PASS 0.51 original civilian atlas 23 frames and progressive inactive states")
	print("PASS 0.52 native RGBA civilian atlas and aligned fall orientation")
	# Runner is now a required custom atlas.
	var nurse_054 = art_script.new()
	nurse_054.kind = "runner"
	root.add_child(nurse_054)
	nurse_054.animation_clock = 0.0
	if nurse_054.runner_frame()!=0 or nurse_054.runner_frame_region(22)!=Rect2(1088,816,272,272):
		fail("runner idle or atlas region")
		return
	nurse_054.moving_visual = true
	nurse_054.stride_phase = 0.6
	nurse_054.move_blend = 0.5
	if nurse_054.runner_frame()!=4:
		fail("runner walk")
		return
	nurse_054.move_blend = 1.0
	if nurse_054.runner_frame()!=8:
		fail("runner normal speed selects run")
		return
	nurse_054.attack = 0.02
	nurse_054.attack_length = 0.20
	if nurse_054.runner_frame()!=12:
		fail("runner attack")
		return
	nurse_054.cancel_attack()
	nurse_054.hurt = 0.1
	if nurse_054.runner_frame()!=13:
		fail("runner impact")
		return
	if ResourceLoader.exists(nurse_054.RUNNER_ATLAS_PATH):
		if not nurse_054.uses_runner_atlas() or nurse_054.uses_civilian_atlas():
			fail("runner native texture not active")
			return
		var nurse_image_054: Image = nurse_054.runner_atlas.get_image()
		if nurse_image_054.is_empty() or nurse_image_054.get_size()!=Vector2i(1632,1088) or nurse_image_054.detect_alpha()!=Image.ALPHA_BLEND:
			fail("runner atlas format")
			return
		for frame_054 in range(24):
			var cell_054: Image = nurse_image_054.get_region(Rect2i((frame_054%6)*272,floori(float(frame_054)/6.0)*272,272,272))
			var used_054 := cell_054.get_used_rect()
			if frame_054==23:
				if used_054.has_area():
					fail("runner last cell not blank")
					return
			elif used_054.size.x<50 or used_054.size.y<50 or used_054.position.x<1 or used_054.position.y<1 or used_054.end.x>=272 or used_054.end.y>=272:
				fail("runner empty or unpadded frame %d" % frame_054)
				return
		if absf(nurse_054.runner_frame_angle(11,0.0))>0.001 or absf(nurse_054.runner_frame_angle(4,0.0)+PI/4.0)>0.001 or absf(nurse_054.runner_frame_angle(18,0.0)+PI)>0.001:
			fail("runner authored pose direction")
			return
		print("PASS runner 02 actual native RGBA atlas active")
	else:
		fail("required runner atlas missing")
		return
	nurse_054.begin_death(Vector2.RIGHT,8.0)
	if nurse_054.runner_frame()!=15:
		fail("runner fall starts")
		return
	nurse_054.update_art(0.5,Vector2.ZERO,Vector2.ZERO)
	nurse_054.corpse_age = 21.0
	if nurse_054.runner_frame()!=22:
		fail("runner last inactive state")
		return
	nurse_054.queue_free()
	await process_frame
	print("PASS 0.53.1 runner 02 atlas selector and mandatory texture")
	var primordial_055 = art_script.new()
	primordial_055.kind = "brute"
	root.add_child(primordial_055)
	for row_055 in range(8):
		var angle_055 := float(row_055-2)*PI/4.0
		if primordial_055.primordial_direction(angle_055)!=row_055:
			fail("primordial directional row")
			return
	if primordial_055.primordial_stable_direction(deg_to_rad(24.0),2)!=2 or primordial_055.primordial_stable_direction(deg_to_rad(35.0),2)!=3:
		fail("primordial heading hysteresis")
		return
	if primordial_055.primordial_region(7,21)!=Rect2(2688,896,128,128):
		fail("primordial atlas cell mapping")
		return
	primordial_055.animation_clock = 0.0
	if primordial_055.primordial_frame()!=0:
		fail("primordial idle")
		return
	primordial_055.moving_visual = true
	primordial_055.move_blend = 0.5
	primordial_055.stride_phase = 0.5
	if primordial_055.primordial_frame()!=4:
		fail("primordial walk")
		return
	primordial_055.move_blend = 1.0
	if primordial_055.primordial_frame()!=7:
		fail("primordial run")
		return
	primordial_055.attack = 0.05
	primordial_055.attack_length = 0.4
	primordial_055.primordial_attack_variant = 0
	if primordial_055.primordial_frame()!=11:
		fail("primordial first attack")
		return
	primordial_055.primordial_attack_variant = 1
	if primordial_055.primordial_frame()!=14:
		fail("primordial second attack")
		return
	primordial_055.hurt = 0.1
	if primordial_055.primordial_frame()!=15:
		fail("primordial hit priority")
		return
	primordial_055.hurt = 0.0
	primordial_055.cancel_attack()
	primordial_055.primordial_stagger_length = 0.24
	primordial_055.primordial_stagger_left = 0.20
	if primordial_055.primordial_frame()!=17:
		fail("primordial stagger start")
		return
	primordial_055.primordial_stagger_left = 0.05
	if primordial_055.primordial_frame()!=18:
		fail("primordial stagger recovery")
		return
	primordial_055.begin_death(Vector2.RIGHT,10.0)
	if primordial_055.primordial_frame()!=19:
		fail("primordial death start")
		return
	primordial_055.update_art(0.6,Vector2.ZERO,Vector2.ZERO)
	if primordial_055.primordial_frame()!=21:
		fail("primordial death end")
		return
	if ResourceLoader.exists(primordial_055.PRIMORDIAL_PATH):
		if not primordial_055.uses_primordial_atlas():
			fail("primordial texture not active")
			return
		var prim_image_055: Image = primordial_055.primordial_atlas.get_image()
		if prim_image_055.get_size()!=Vector2i(2816,1024) or prim_image_055.detect_alpha()!=Image.ALPHA_BLEND:
			fail("primordial atlas format")
			return
		for row_055 in range(8):
			for col_055 in range(22):
				var bounds_055 := prim_image_055.get_region(Rect2i(col_055*128,row_055*128,128,128)).get_used_rect()
				if bounds_055.size.x<10 or bounds_055.size.y<10 or bounds_055.position.x<2 or bounds_055.position.y<2 or bounds_055.end.x>126 or bounds_055.end.y>126:
					fail("primordial empty or unpadded cell")
					return
		# Exercise the actual event-based attack path, then cancellation
		# and a fresh attack, rather than setting pose indices by hand.
		var combat_057 = art_script.new()
		combat_057.kind = "brute"
		root.add_child(combat_057)
		var initial_variant_057: int = combat_057.primordial_attack_variant
		combat_057.begin_attack(0.62,Vector2.UP)
		if combat_057.primordial_direction_index!=0 or combat_057.primordial_attack_variant==initial_variant_057:
			fail("primordial committed attack start")
			return
		var variant_057: int = combat_057.primordial_attack_variant
		combat_057.update_art(0.10,Vector2.ZERO,Vector2.LEFT)
		if combat_057.primordial_direction_index!=0 or combat_057.primordial_attack_variant!=variant_057:
			fail("primordial committed attack direction")
			return
		combat_057.cancel_attack()
		combat_057.begin_attack(0.62,Vector2.DOWN)
		if combat_057.primordial_direction_index!=4 or combat_057.primordial_attack_variant==variant_057:
			fail("primordial interrupted attack alternation")
			return
		combat_057.begin_death(Vector2.RIGHT,8.0)
		if combat_057.primordial_death_row!=4 or absf(combat_057.primordial_death_heading-PI/2.0)>0.001:
			fail("primordial death direction locked")
			return
		combat_057.update_art(0.6,Vector2.ZERO,Vector2.LEFT)
		if combat_057.primordial_frame()!=21 or combat_057.primordial_death_row!=4:
			fail("primordial death end direction")
			return
		if not is_equal_approx(combat_057.primordial_corpse_opacity(21.0),1.0) or not is_equal_approx(combat_057.primordial_corpse_opacity(23.0),0.5) or not is_zero_approx(combat_057.primordial_corpse_opacity(25.0)):
			fail("primordial corpse opacity curve")
			return
		combat_057.queue_free()
		print("PASS 0.57 primordial attack commitment cancellation and corpse fade")
		print("PASS primordial 176 extracted poses and texture active")
	else:
		fail("required primordial atlas missing")
		return
	primordial_055.queue_free()
	await process_frame
	var replacement_paths_060 := {"walker":"res://assets/art/infected01/civilian.png","runner":"res://assets/art/infected02/infectada02_runner.png","brute":"res://assets/art/primordial01/primordial.png"}
	for kind_060 in replacement_paths_060:
		var art_060 = art_script.new()
		art_060.kind = kind_060
		root.add_child(art_060)
		var texture_060: Texture2D = art_060.body_texture()
		if not art_060.requires_custom_atlas() or texture_060==null or texture_060.resource_path!=replacement_paths_060[kind_060]:
			fail("replacement texture exclusive: "+kind_060)
			return
		art_060.begin_attack(0.4,Vector2.RIGHT)
		art_060.update_art(0.1,Vector2.ZERO,Vector2.RIGHT)
		if art_060.body_texture()!=texture_060:
			fail("replacement changed during attack")
			return
		art_060.begin_death(Vector2.RIGHT,6.0)
		art_060.update_art(0.6,Vector2.ZERO,Vector2.ZERO)
		if art_060.body_texture()!=texture_060:
			fail("replacement changed during death")
			return
		art_060.queue_free()
	await process_frame
	print("PASS 0.60 exclusive custom monster atlases through attack and death")
	var mission_061 = load("res://scenes/mission.tscn").instantiate()
	mission_061.profile_path = PATH
	root.add_child(mission_061)
	mission_061.set_physics_process(false)
	await physics_frame
	var roles_0970 = preload("res://systems/infected_roles.gd")
	if mission_061.live_monster_kind("walker")!="predator" or mission_061.live_monster_kind("unknown")!="predator":
		fail("retired civilian and unknown kinds retain approved predator")
		return
	for role_0970 in roles_0970.LIVE:
		if mission_061.live_monster_kind(role_0970)!=role_0970:
			fail("live tactical role was collapsed")
			return
		if role_0970 in roles_0970.SPECIALS:
			var variant_0970 = preload("res://systems/enemy.gd").new()
			variant_0970.kind = role_0970
			variant_0970.approved_role_visual = true
			root.add_child(variant_0970)
			if variant_0970.kind!=role_0970 or variant_0970.art.kind!=roles_0970.visual_family(role_0970) or not variant_0970.art.uses_directional_atlas():
				fail("special threat must keep its mechanics and approved native atlas")
				return
			variant_0970.queue_free()
	await process_frame
	print("PASS 0.97.0 nine distinct combat roles with two approved visual families")
	var traits_0971 = preload("res://systems/elite_traits.gd")
	var elite_seen_0971 := {}
	for slot_0971 in range(120):
		var id_0971: String = traits_0971.choose("predator",4,slot_0971,0)
		if not id_0971.is_empty():
			elite_seen_0971[id_0971] = true
		if traits_0971.choose("predator",4,slot_0971,5)!="" or traits_0971.choose("predator",1,slot_0971,0)!="" or traits_0971.choose("bloater",4,slot_0971,0)!="":
			fail("elite cap, progression and explosive exclusion")
			return
	if elite_seen_0971.size()!=5 or not is_equal_approx(traits_0971.direct_damage("armored",100.0,false),75.0) or not is_equal_approx(traits_0971.direct_damage("armored",100.0,true),100.0):
		fail("elite variety and direct damage contract")
		return
	var elite_0971 = preload("res://systems/enemy.gd").new()
	elite_0971.kind = "predator"
	elite_0971.elite_trait = "thermal"
	elite_0971.approved_role_visual = true
	root.add_child(elite_0971)
	elite_0971.apply_element("fire",3)
	if not is_equal_approx(elite_0971.burn_dps,3.6) or elite_0971.art.elite_marker.a<=0.0 or not is_equal_approx(elite_0971.health,54.0*1.15):
		fail("elite thermal status and marker")
		return
	elite_0971.queue_free()
	if horde_script.behavior_role("spitter",0,true)!="ranged" or horde_script.behavior_role("shielded",0,true)!="vanguard" or roles_0970.reinforcement_kind("herald",3,4)!="spitter":
		fail("expanded horde role and boss reinforcement composition")
		return
	print("PASS 0.97.1 elite traits, resistance, cap and mixed horde roles")
	var boss_0972 = preload("res://systems/boss.gd")
	if not boss_0972.cross_contact(Vector2(300,20),Vector2.RIGHT) or boss_0972.cross_contact(Vector2(100,100),Vector2.RIGHT) or boss_0972.cross_contact(Vector2(400,0),Vector2.RIGHT):
		fail("sentinel cross threat matches committed lanes")
		return
	if roles_0970.survival_boss(5)!="herald" or roles_0970.survival_boss(10)!="sentinel" or roles_0970.survival_boss(15)!="warden" or roles_0970.campaign_boss(2,"final")!="sentinel":
		fail("boss family rotation")
		return
	var sentinel_0972 = boss_0972.new()
	sentinel_0972.variant = "sentinel"
	root.add_child(sentinel_0972)
	if sentinel_0972.display_name()!="SENTINELA" or not sentinel_0972.art.uses_primordial_atlas() or not is_equal_approx(sentinel_0972.health,sentinel_0972.health_ceiling):
		fail("sentinel native art and health ceiling")
		return
	sentinel_0972.queue_free()
	print("PASS 0.97.2 third boss family and exact cross attack geometry")
	if preload("res://systems/run_rules.gd").WEAPON_WEIGHTS.size()!=Weapons.DATA.size() or Weapons.DATA.size()!=16:
		fail("expanded arsenal drop table coverage")
		return
	for gun_0973 in range(8,16):
		var spec_0973 := Weapons.effective(gun_0973)
		if Weapons.preview_texture(gun_0973)==null or Weapons.unlocked(gun_0973,{}):
			fail("new gun preview and locked default")
			return
		if float(spec_0973["damage"])<=0.0 or float(spec_0973["range"])<=0.0:
			fail("expanded weapon combat stats")
			return
	var fire_0973 := Weapons.effective(12)
	Weapons.apply_mod(fire_0973,"frost",3)
	if fire_0973["element"]!="fire" or Weapons.mod_compatible(12,"frost"):
		fail("intrinsic element cannot be replaced")
		return
	Weapons.apply_mod(fire_0973,"fire",3)
	if fire_0973["element_rank"]!=3:
		fail("compatible intrinsic element upgrade")
		return
	print("PASS 0.97.3 sixteen weapons and intrinsic element compatibility")
	var mods_0974 := Weapons.effective(3)
	Weapons.apply_mod(mods_0974,"cycling",3)
	Weapons.apply_mod(mods_0974,"reach",3)
	Weapons.apply_mod(mods_0974,"piercing",3)
	if not is_equal_approx(float(mods_0974["interval"]),float(Weapons.DATA[3]["interval"])*0.88) or not is_equal_approx(float(mods_0974["range"]),float(Weapons.DATA[3]["range"])*1.18) or mods_0974["penetration"]!=3 or Weapons.mod_compatible(14,"piercing"):
		fail("extended weapon modifier contracts")
		return
	print("PASS 0.97.4 cycling reach and penetration modules")
	var armor_model_0978 = preload("res://systems/armor_models.gd")
	var armor_items_0978 = preload("res://systems/items.gd")
	var legacy_0978: Array[Dictionary] = armor_items_0978.normalize([{"id":1,"type":"armor","slot":"vest","tier":1,"grade":5,"trait":"protection"}],Weapons.DATA.size())
	if legacy_0978.size()!=1 or legacy_0978[0]["model"]!="standard" or not is_equal_approx(armor_model_0978.resistance(0.2,legacy_0978[0],"physical",0.05),0.21):
		fail("legacy armor model migration preserves protection")
		return
	var sealed_0978 := {"model":"sealed","trait":"chemical_resist","grade":10}
	if armor_model_0978.resistance(0.2,sealed_0978,"chemical",0.1,3)<=armor_model_0978.resistance(0.2,sealed_0978,"physical",0.1) or armor_model_0978.spec({"model":"siege"})["mobility"]>=0.0:
		fail("armor specialized resistance and weight tradeoff")
		return
	var armor_path_0978 := "user://armor_specialization_0978.cfg"
	DirAccess.remove_absolute(armor_path_0978)
	if Profile.calibrate_armor("vest","chemical",armor_path_0978)==OK or Profile.record(true,100,500,armor_path_0978,["vest"])!=OK:
		fail("armor calibration requires owned gear")
		return
	var before_0978 := Profile.read(armor_path_0978)
	if Profile.calibrate_armor("vest","chemical",armor_path_0978)!=OK:
		fail("armor calibration acquisition")
		return
	var after_0978 := Profile.read(armor_path_0978)
	if after_0978["armor_calibration_vest_chemical"]!=1 or after_0978["cash"]!=before_0978["cash"]-100 or after_0978["parts"]!=before_0978["parts"]-4:
		fail("armor calibration persistence and exact cost")
		return
	var armor_player_0978 = preload("res://systems/player.gd").new()
	root.add_child(armor_player_0978)
	armor_player_0978.configure_armor(after_0978)
	armor_player_0978.set_equipment("vest",true)
	var physical_0978: float = armor_player_0978.damage_reduction()
	var chemical_0978: float = armor_player_0978.damage_reduction("chemical")
	armor_player_0978.take_typed_damage(20.0,"chemical")
	if chemical_0978<=physical_0978 or not is_equal_approx(armor_player_0978.health,100.0-20.0*(1.0-chemical_0978)):
		fail("typed chemical damage uses calibrated armor")
		return
	armor_player_0978.set_equipment("vest",false)
	if not is_zero_approx(armor_player_0978.damage_reduction("chemical")):
		fail("unequipped armor loses resistance immediately")
		return
	armor_player_0978.queue_free()
	DirAccess.remove_absolute(armor_path_0978)
	print("PASS 0.97.8 legacy armor migration, specialization debit and typed damage")
	var mastery_0980 = preload("res://systems/masteries.gd")
	for gun_0980 in range(Weapons.DATA.size()):
		if mastery_0980.weapon_track(gun_0980) not in mastery_0980.WEAPON_TRACKS:
			fail("every weapon belongs to a mastery category")
			return
	var mastery_path_0980 := "user://mastery_0980.cfg"
	DirAccess.remove_absolute(mastery_path_0980)
	var usage_0980 := {}
	mastery_0980.credit(usage_0980,"pistol",500.0)
	mastery_0980.credit(usage_0980,"armor",100.0)
	mastery_0980.credit(usage_0980,"pistol",-500.0)
	mastery_0980.credit(usage_0980,"invalid",9999.0)
	if Profile.record(false,0,0,mastery_path_0980,[],[],0,0,0,0,-1,0.0,100.0,[],usage_0980)!=OK:
		fail("mastery bank on finished failed run")
		return
	var data_0980 := Profile.read(mastery_path_0980)
	if mastery_0980.rank(data_0980,"pistol")!=1 or mastery_0980.rank(data_0980,"armor")!=1 or data_0980["parts"]!=4 or data_0980.has("mastery_invalid"):
		fail("mastery persistence and milestone rewards")
		return
	if Profile.record(false,0,0,mastery_path_0980)!=OK or Profile.read(mastery_path_0980)["parts"]!=4:
		fail("no duplicate mastery rewards without new levels")
		return
	var mastered_0980 := Weapons.effective(0)
	mastery_0980.apply_weapon(mastered_0980,data_0980,0)
	if not is_equal_approx(float(mastered_0980["reload"]),float(Weapons.DATA[0]["reload"])*0.98):
		fail("weapon mastery bonus")
		return
	if mastery_0980.career_rank(1)!="Recruta" or mastery_0980.career_rank(100)!="Comandante":
		fail("career rank milestones")
		return
	DirAccess.remove_absolute(mastery_path_0980)
	print("PASS 0.98.0 fourteen mastery tracks, banked progress and one-time rewards")
	mission_061.player.position = Vector2(300,640)
	mission_061.spawn_enemy("walker")
	if mission_061.enemies.size()!=1 or mission_061.enemies[0].kind!="predator" or not mission_061.enemies[0].art.uses_predator_atlas():
		fail("retired walker spawns predator in real mission")
		return
	mission_061.spawn_enemy("brute")
	if mission_061.enemies.size()!=2 or mission_061.enemies[1].kind!="brute" or not mission_061.enemies[1].art.uses_primordial_atlas():
		fail("primordial real mission spawn")
		return
	# Validate scale in actual spawned enemies, not merely an isolated preview.
	for live_062 in mission_061.enemies:
		var expected_062 := 252.0 if live_062.kind=="predator" else 338.4
		var factor_062 := 2.10 if live_062.kind=="predator" else 2.35
		var radius_062 := 15.0 if live_062.kind=="predator" else 19.0
		var rect_062: Rect2 = live_062.art.directional_draw_rect()
		if not is_equal_approx(rect_062.size.x,expected_062) or not is_equal_approx(rect_062.size.y,expected_062) or not rect_062.get_center().is_zero_approx():
			fail("directional visual scale or center")
			return
		if not live_062.art.directional_shadow_scale(Vector2.ONE).is_equal_approx(Vector2.ONE*factor_062) or not live_062.art.scale.is_equal_approx(Vector2.ONE):
			fail("directional shadow scale or unintended node scaling")
			return
		var actual_radius_062 := -1.0
		for child_062 in live_062.get_children():
			if child_062 is CollisionShape2D and child_062.shape is CircleShape2D:
				actual_radius_062 = child_062.shape.radius
		var hit_shape: CollisionShape2D = live_062.bullet_hurtbox.get_child(0)
		if not is_equal_approx(hit_shape.shape.radius,30.0 if live_062.kind=="predator" else 38.0) or live_062.bullet_hurtbox.collision_layer!=16 or live_062.bullet_hurtbox.collision_mask!=0:
			fail("independent enlarged bullet hurtbox")
			return
		if not is_equal_approx(actual_radius_062,radius_062) or not live_062.scale.is_equal_approx(Vector2.ONE):
			fail("physical collision radius changed")
			return
		var profile_062: Dictionary = live_062.directional_attack_profile(0)
		if not is_equal_approx(float(profile_062["range"]),44.0 if live_062.kind=="predator" else 54.0):
			fail("attack range changed with visual size")
			return
	if not mission_061.camera.zoom.is_equal_approx(Vector2.ONE*0.84):
		fail("game camera changed")
		return
	print("PASS 0.62 enlarged monster sprites and shadows without physical scaling")
	var predator_061 = art_script.new()
	predator_061.kind = "predator"
	root.add_child(predator_061)
	if not predator_061.uses_predator_atlas() or predator_061.body_texture().get_size()!=Vector2(2816,1024):
		fail("predator native atlas not active")
		return
	# Verify generated trim metadata against both actual imported atlases.
	# Each original source pixel and destination mapping remains unchanged.
	if FileAccess.file_exists("res://assets/art/directional_bounds.json"):
		if art_script.directional_bounds.size()!=2:
			fail("directional bounds manifest missing families")
			return
		for family_0955 in ["predator","primordial"]:
			var path_0955 := "res://assets/art/predador02/predador.png" if family_0955=="predator" else "res://assets/art/primordial01/primordial.png"
			var tex_0955 := load(path_0955) as Texture2D
			var img_0955 := tex_0955.get_image()
			var area_0955 := 0.0
			for row_0955 in range(8):
				for col_0955 in range(22):
					var cell_0955 := Rect2i(art_script.primordial_region(row_0955,col_0955))
					var alpha_0955 := Rect2(img_0955.get_region(cell_0955).get_used_rect())
					var bounds_0955: Rect2 = art_script.directional_frame_bounds(family_0955,row_0955,col_0955)
					if not bounds_0955.encloses(alpha_0955):
						fail("directional trim excludes visible pixels")
						return
					var full_0955 := Rect2(-90,-90,180,180)
					var dest_0955: Rect2 = art_script.trimmed_destination(full_0955,bounds_0955)
					if not dest_0955.position.is_equal_approx(full_0955.position+bounds_0955.position*(180.0/128.0)) or not dest_0955.size.is_equal_approx(bounds_0955.size*(180.0/128.0)):
						fail("directional trim changes anchor or scale")
						return
					area_0955 += bounds_0955.get_area()
			if area_0955>=176.0*128.0*128.0:
				fail("directional trim has no area savings")
				return
			print("SPRITE_BOUNDS_IMPORTED ",family_0955," ",area_0955)
		print("PASS 0.95.5 imported directional bounds and anchor contracts")
	var pred_image_061: Image = predator_061.body_texture().get_image()
	for row_061 in range(8):
		for col_061 in range(22):
			var bounds_061 := pred_image_061.get_region(Rect2i(predator_061.primordial_region(row_061,col_061))).get_used_rect()
			if bounds_061.size.x<10 or bounds_061.size.y<10 or bounds_061.position.x<2 or bounds_061.position.y<2 or bounds_061.end.x>126 or bounds_061.end.y>126:
				fail("predator invalid cell")
				return
	predator_061.begin_attack(0.24,Vector2.RIGHT,0)
	if predator_061.primordial_frame()!=9 or predator_061.primordial_direction_index!=2:
		fail("predator shared animation selection")
		return
	predator_061.begin_attack(0.42,Vector2.DOWN,1)
	if predator_061.primordial_frame()!=12 or predator_061.primordial_direction_index!=4:
		fail("predator second attack selection")
		return
	predator_061.queue_free()
	mission_061.queue_free()
	await process_frame
	print("PASS 0.61 two-family live roster and predator 176 native atlas cells")
	print("PASS 0.55 primordial eight direction and combat state selection")
	var detail_world_037 = level_script_032.new()
	detail_world_037.campaign_stage = 3
	detail_world_037.layout_seed = 3701
	root.add_child(detail_world_037)
	await physics_frame
	if detail_world_037.detailed_sprite_count!=41 or detail_world_037.prop_textures.size()!=36 or detail_world_037.detail_textures.size()!=4:
		fail("raster prop assets imported")
		return
	var detail_bytes_037 := 0
	for key_037 in detail_world_037.prop_textures:
		var prop_tex_037: Texture2D = detail_world_037.prop_textures[key_037]
		if maxi(prop_tex_037.get_width(),prop_tex_037.get_height()) not in [384,512]:
			fail("raster resolution")
			return
		detail_bytes_037 += prop_tex_037.get_width()*prop_tex_037.get_height()*4
	if detail_bytes_037>28*1024*1024 or detail_world_037.detail_decals.is_empty() or detail_world_037.detail_decals.size()>108:
		fail("visual memory and decal budget")
		return
	for kind_037 in detail_world_037.DETAIL_KINDS:
		if detail_world_037.prop_textures[kind_037+"_0"]==detail_world_037.prop_textures[kind_037+"_1"]:
			fail("distinct prop variation")
			return
	var mobile_body_037 = detail_world_037.mobile_crates.keys()[0]
	var crate_item_037: Dictionary = detail_world_037.damageables[mobile_body_037]
	var crate_art_037: Sprite2D = mobile_body_037.get_child(2)
	if crate_art_037.texture!=detail_world_037.model_textures["push_crate"]:
		fail("movable crate uses raster art")
		return
	var revision_037: int = detail_world_037.nav_revision
	detail_world_037.queue_redraw()
	await process_frame
	if detail_world_037.nav_revision!=revision_037:
		fail("visual detail does not modify navigation")
		return
	detail_world_037.queue_free()
	await process_frame
	print("PASS 0.37 raster prop variants, decal budget and movable crate art")
	var seen_styles_038 := {}
	for chapter_038 in range(5):
		var themed_level_038 = level_script_032.new()
		themed_level_038.campaign_stage = chapter_038
		themed_level_038.authored_operation = chapter_038==4
		themed_level_038.layout_seed = 3801
		root.add_child(themed_level_038)
		await physics_frame
		if themed_level_038.theme_raster_count!=12 or themed_level_038.theme_textures.size()!=12:
			fail("themed props imported")
			return
		for item_038 in themed_level_038.props:
			var style_038 := str(item_038.get("style",""))
			if themed_level_038.theme_textures.has(style_038):
				seen_styles_038[style_038] = true
				var tex_038: Texture2D = themed_level_038.theme_textures[style_038]
				if maxi(tex_038.get_width(),tex_038.get_height())!=512:
					fail("themed sprite resolution")
					return
		for room_038 in themed_level_038.annex_rooms:
			var start_038 := Vector2(floorf(room_038.get_center().x/1200.0)*1200.0+115,640)
			if not themed_level_038.spawn_cell_clear(room_038.get_center()) or themed_level_038.path_between(start_038,room_038.get_center()).is_empty():
				fail("theme preserves circulation")
				return
		themed_level_038.queue_free()
		await process_frame
	if seen_styles_038.size()!=12:
		fail("all specialized assets integrated")
		return
	print("PASS 0.38 twelve specialized props and preserved room routes")
	var shadows_039 = load("res://scenes/campaign_2.tscn").instantiate()
	shadows_039.profile_path = PATH
	root.add_child(shadows_039)
	shadows_039.set_physics_process(false)
	await physics_frame
	var room_039: Rect2 = shadows_039.level.annex_rooms[0]
	shadows_039.player.position = room_039.get_center()
	shadows_039._update_environment_lighting(1.0,true)
	var cast_count_039 := 0
	for light_039 in shadows_039.scene_lights:
		if light_039.shadow_enabled:
			cast_count_039 += 1
	if not shadows_039.lamp.shadow_enabled or cast_count_039!=1 or shadows_039.level.active_occluders<=0 or shadows_039.level.active_occluders>96:
		fail("bounded dynamic shadows")
		return
	if not room_039.has_point(shadows_039.scene_lights[0].position):
		fail("interior fixture placement")
		return
	var crate_039 = shadows_039.level.mobile_crates.keys()[0]
	var occluder_039: LightOccluder2D = crate_039.get_node_or_null("WorldShadow")
	if not is_instance_valid(occluder_039) or occluder_039.occluder.polygon.size()!=4:
		fail("movable cover casts real shadow")
		return
	shadows_039.level.refresh_shadow_occluders(crate_039.position,true)
	if not occluder_039.visible:
		fail("nearby cover shadow enabled")
		return
	var before_039 := occluder_039.global_position
	if not shadows_039.level.push_crate(crate_039,Vector2.RIGHT,0.05):
		fail("shadow crate motion")
		return
	if occluder_039.global_position==before_039:
		fail("shadow follows moving collider")
		return
	shadows_039.level.damage_prop(crate_039,999.0)
	if occluder_039.visible or shadows_039.level.shadow_occluders.has(occluder_039):
		fail("destroyed cover no longer casts shadows")
		return
	shadows_039.set_dynamic_shadows(false)
	shadows_039._update_environment_lighting(1.0,true)
	if shadows_039.lamp.shadow_enabled or shadows_039.local_shadow_index!=-1:
		fail("shadow fallback")
		return
	shadows_039.queue_free()
	await process_frame
	print("PASS 0.39 bounded dynamic shadows, moving occluders and fallback")
	var environment_075 = preload("res://systems/environment.gd")
	if environment_075.period_for_roll(0.1)!=0 or environment_075.period_for_roll(0.5)!=1 or environment_075.period_for_roll(0.9)!=2:
		fail("random period mapping")
		return
	var env_scene_075 = load("res://scenes/campaign_2.tscn").instantiate()
	env_scene_075.profile_path = PATH
	env_scene_075.environment_seed_override = 24075
	env_scene_075.environment_period_override = 0
	root.add_child(env_scene_075)
	env_scene_075.set_physics_process(false)
	await physics_frame
	env_scene_075.player.position = env_scene_075.level.world_entry
	env_scene_075.set_environment_period(0)
	env_scene_075._update_environment_lighting(1.0,false)
	var day_075: float = env_scene_075.ambient_light.color.get_luminance()
	var fixed_075: Array = env_scene_075.environment_system.fixtures.duplicate(true)
	env_scene_075.set_environment_period(2)
	env_scene_075._update_environment_lighting(1.0,false)
	if env_scene_075.ambient_light.color.get_luminance()>=day_075*0.65 or env_scene_075.lamp.energy<0.9 or fixed_075.size()<8:
		fail("night contrast, lamp and fixed source coverage")
		return
	var visible_075 := 0
	for light_075 in env_scene_075.scene_lights+env_scene_075.extra_scene_lights:
		if light_075.visible:
			visible_075 += 1
			var anchored_075 := false
			for item_075 in fixed_075:
				if light_075.position==item_075["at"]:
					anchored_075 = true
			if not anchored_075:
				fail("light must be anchored to map")
				return
	if visible_075<1 or visible_075>8:
		fail("bounded visible night fixtures")
		return
	env_scene_075.player.position = env_scene_075.level.annex_rooms[0].get_center()
	env_scene_075._update_environment_lighting(1.0,true)
	if env_scene_075.environment_system.fixtures!=fixed_075:
		fail("fixtures cannot move with camera")
		return
	env_scene_075.fx.blast(env_scene_075.player.position)
	env_scene_075._update_blast_lighting()
	if not env_scene_075.blast_lights[0].visible or env_scene_075.blast_lights[0].energy<=0.0:
		fail("explosion emits local light")
		return
	env_scene_075.fx.advance(1.0)
	env_scene_075._update_blast_lighting()
	if env_scene_075.blast_lights[0].visible:
		fail("temporary explosion light released")
		return
	var fx_075 = preload("res://systems/fx.gd")
	if not is_zero_approx(fx_075.fragment_height(0.0,10.0,0.3)) or not is_equal_approx(fx_075.fragment_height(0.35,10.0,0.3),10.0) or not is_equal_approx(fx_075.fragment_height(0.85,10.0,0.3),3.0) or not is_zero_approx(fx_075.fragment_height(1.0,10.0,0.3)):
		fail("ballistic fragment and rebound")
		return
	for sample_075 in range(101):
		var height_075: float = fx_075.fragment_height(float(sample_075)/100.0,10.0,0.3)
		if not is_finite(height_075) or height_075<0.0 or height_075>10.001:
			fail("fragment height remains above ground and bounded")
			return
	var crate_075 = env_scene_075.level.mobile_crates.keys()[0]
	env_scene_075.level.add_crate_impulse(crate_075,Vector2.RIGHT*80.0)
	if not env_scene_075.level.crate_impulses.has(crate_075):
		fail("crate impulse registration")
		return
	env_scene_075.level.damage_prop(crate_075,999.0)
	if env_scene_075.level.crate_impulses.has(crate_075):
		fail("crate impulse cleanup")
		return
	env_scene_075.queue_free()
	await process_frame
	print("PASS 0.75 randomized environment, anchored lighting, blast lights and physical debris")
	var environment_080 = preload("res://systems/environment.gd")
	var atmosphere_080 = preload("res://systems/atmosphere.gd")
	var enemy_080 = preload("res://systems/enemy.gd")
	var level_080 = preload("res://systems/level.gd")
	if atmosphere_080.update_wetness(0.1,0.9,1.0)<=0.1 or atmosphere_080.update_wetness(0.8,0.0,1.0)>=0.8 or atmosphere_080.update_wetness(0.0,1.0,1000.0)>1.0:
		fail("wetness accumulation and drying")
		return
	if enemy_080.body_mass("brute")<=enemy_080.body_mass("predator") or enemy_080.corpse_impulse("brute",Vector2.RIGHT*200).length()>=enemy_080.corpse_impulse("predator",Vector2.RIGHT*200).length():
		fail("monster mass and corpse impulse")
		return
	if level_080.crate_mass(Vector2(120,74))>=level_080.crate_mass(Vector2(200,150)) or level_080.surface_drag("wood",true)>=level_080.surface_drag("wood",false):
		fail("crate mass and material friction")
		return
	var storm_080 = environment_080.new()
	storm_080.configure(8000,0.9)
	storm_080.lightning_left = 0.0
	storm_080.advance_weather(0.1,false)
	if storm_080.lightning<=0.0 or storm_080.thunder_delay<=0.0 or storm_080.consume_thunder():
		fail("thunder must follow lightning after delay")
		return
	storm_080.advance_weather(4.0,false)
	if not storm_080.consume_thunder() or storm_080.consume_thunder():
		fail("one delayed thunder per lightning")
		return
	storm_080.free()
	var view_080 = load("res://scenes/campaign_2.tscn").instantiate()
	view_080.profile_path = PATH
	view_080.environment_seed_override = 8000
	view_080.environment_period_override = 2
	root.add_child(view_080)
	view_080.set_physics_process(false)
	await physics_frame
	view_080.player.position = view_080.level.world_entry
	view_080.player.facing = Vector2.UP
	view_080._update_environment_lighting(1.0,false)
	if absf(angle_difference(view_080.lamp.rotation,Vector2.UP.angle()))>0.01 or view_080.lamp.texture.resource_path!="res://assets/art/environment_beam.svg":
		fail("directional lamp follows actual aim")
		return
	var atmosphere_live_080 = view_080.atmosphere_layer
	atmosphere_live_080.advance(1.0,view_080.player.position,false,0.9,Vector2.RIGHT,2,3,view_080.selected_fixtures)
	if atmosphere_live_080.puddles.is_empty() or atmosphere_live_080.puddles.size()>96 or atmosphere_live_080.nearby_puddles.size()>36 or atmosphere_live_080.nearby_banks.size()>9:
		fail("bounded world atmosphere")
		return
	for pool_080 in atmosphere_live_080.puddles:
		if view_080.level.is_inside(pool_080["at"]):
			fail("puddle inside roofed room")
			return
	if not view_080.sound.streams.has("thunder") or not view_080.sound.streams.has("wet_step"):
		fail("weather Foley available offline")
		return
	view_080.fx.blast(view_080.player.position)
	if view_080.fx.smoke_clouds.is_empty():
		fail("blast smoke")
		return
	view_080.fx.advance(3.0)
	if not view_080.fx.smoke_clouds.is_empty():
		fail("smoke cleanup")
		return
	view_080.queue_free()
	await process_frame
	print("PASS 0.80 directional light, wet surfaces, fog, mass, thunder and bounded effects")
	var atmosphere_081 = preload("res://systems/atmosphere.gd")
	var environment_081 = preload("res://systems/environment.gd")
	if not is_equal_approx(atmosphere_081.update_wetness(0.5,0.4,1.0),0.555):
		fail("wetness follows saturation target, not raw rain")
		return
	var rank_081: Array[Dictionary] = [{"id":1},{"id":3},{"id":2}]
	var previous_081: Array[Dictionary] = [{"id":1},{"id":2},{"id":3}]
	var stable_081: Array[Dictionary] = environment_081.stable_slots(rank_081,previous_081)
	if stable_081!=previous_081:
		fail("stable light slots prevent unnecessary resets")
		return
	var scene_081 = load("res://scenes/campaign_2.tscn").instantiate()
	scene_081.profile_path = PATH
	scene_081.environment_seed_override = 8000
	root.add_child(scene_081)
	scene_081.set_physics_process(false)
	await physics_frame
	var room_081: Rect2 = scene_081.level.annex_rooms[0]
	if not scene_081.weather.covered(room_081.get_center()):
		fail("rain roof spatial index")
		return
	if scene_081.atmosphere_layer.wet_material.normal_texture==null or scene_081.atmosphere_layer.wet_material.specular_texture==null:
		fail("wet surface material maps")
		return
	for bank_081 in scene_081.atmosphere_layer.banks:
		var dims_081: Vector2 = bank_081["dims"]
		if not scene_081.atmosphere_layer._outdoor_patch(scene_081.level,bank_081["at"],dims_081+Vector2(48,32)):
			fail("fog footprint must clear roof and obstacles")
			return
	for i_081 in range(60):
		scene_081.fx.casing(scene_081.level.world_entry,Vector2.RIGHT)
	if scene_081.fx.casings.size()!=48:
		fail("casing budget")
		return
	scene_081.fx.advance(13.0)
	if not scene_081.fx.casings.is_empty():
		fail("casing cleanup")
		return
	scene_081.queue_free()
	await process_frame
	print("PASS 0.81 roof masking, stable lighting, surface materials and casing lifecycle")
	var scene_082 = load("res://scenes/campaign_2.tscn").instantiate()
	scene_082.profile_path = PATH
	scene_082.environment_seed_override = 8200
	root.add_child(scene_082)
	scene_082.set_physics_process(false)
	await physics_frame
	var pane_082: Object = null
	for item_082 in scene_082.level.props:
		if item_082["kind"]=="glass":
			pane_082 = item_082["body"]
			break
	if not is_instance_valid(pane_082) or scene_082.level.glass_panel_count>14:
		fail("authored exterior glass coverage")
		return
	var pane_rect_082: Rect2 = scene_082.level.damageables[pane_082]["rect"]
	var revision_082: int = scene_082.level.nav_revision
	if not scene_082.level.can_enemy_breach(pane_082) or scene_082.level.material_of(pane_082)!="glass":
		fail("glass material and breach rules")
		return
	scene_082._hit_prop(pane_082,100.0,Vector2.RIGHT*50.0)
	if scene_082.level.damageables.has(pane_082) or pane_082.collision_layer!=0 or scene_082.level.nav_revision<=revision_082 or scene_082.level.rubble_materials.back()!="glass":
		fail("glass destruction collision and nav")
		return
	if scene_082.fx.fragments.is_empty() or scene_082.fx.fragments.back()["material"]!="glass":
		fail("glass shard material")
		return
	var spot_082: Vector2 = scene_082.level.world_entry
	scene_082.player.position = spot_082
	scene_082.fx.ignite(spot_082,false)
	scene_082._update_blast_lighting()
	if not scene_082.blast_lights[0].visible or scene_082.blast_lights[0].energy<=0.0:
		fail("fire uses bounded transient light")
		return
	scene_082.fx.outdoor_rain = 1.0
	scene_082.fx.advance(4.0)
	scene_082._update_blast_lighting()
	if not scene_082.fx.fires.is_empty() or scene_082.blast_lights[0].visible:
		fail("rain extinguishes temporary fire and releases light")
		return
	scene_082.set_environment_period(0)
	var day_offset_082: Vector2 = scene_082.level.ambient_shadow_offset
	scene_082.set_environment_period(1)
	if scene_082.level.ambient_shadow_offset.length()<=day_offset_082.length():
		fail("dusk has longer projected shadows")
		return
	scene_082.queue_free()
	await process_frame
	print("PASS 0.82 glass destruction, temporary fire, rain extinction and directional shadows")
	var enemy_083 = preload("res://systems/enemy.gd")
	var contact_083: Vector2 = enemy_083.corpse_contact_response(Vector2(80,40),Vector2.LEFT)
	if contact_083.x>=0.0 or contact_083.y<=0.0 or contact_083.length()>=Vector2(80,40).length():
		fail("corpse dissipative contact response")
		return
	if enemy_083.corpse_contact_response(Vector2.RIGHT*80,Vector2.ZERO)!=Vector2.ZERO:
		fail("corpse unknown contact safely stops")
		return
	var scene_083 = load("res://scenes/campaign_2.tscn").instantiate()
	scene_083.profile_path = PATH
	root.add_child(scene_083)
	scene_083.set_physics_process(false)
	await physics_frame
	if scene_083.level.lit_surfaces.size()!=4:
		fail("lit material coverage")
		return
	for diffuse_083 in scene_083.level.lit_surfaces:
		var material_083: CanvasTexture = scene_083.level.lit_surfaces[diffuse_083]
		if material_083.diffuse_texture!=diffuse_083 or material_083.normal_texture==null or material_083.specular_texture==null:
			fail("surface preserves raster with normal and specular maps")
			return
	var body_083 = enemy_083.new()
	body_083.kind = "predator"
	body_083.level = scene_083.level
	body_083.target = scene_083.player
	body_083.position = scene_083.level.world_entry
	scene_083.add_child(body_083)
	body_083.hit(9999.0,Vector2.RIGHT*140.0)
	if not body_083.dead or body_083.corpse_velocity.length()<=0.0:
		fail("physical corpse initial impulse")
		return
	body_083.art.fall = 1.0
	body_083.corpse_velocity = Vector2.ZERO
	body_083.apply_corpse_impulse(Vector2.DOWN*150.0)
	if body_083.corpse_velocity.length()>90.001 or body_083.corpse_velocity.length()<1.0:
		fail("repeat corpse impulse bounded")
		return
	for tick_083 in range(60):
		body_083.advance_corpse(1.0/60.0)
	if body_083.corpse_velocity.length()>2.0 or absf(body_083.art.corpse_turn)>0.401:
		fail("corpse settles with bounded rotation")
		return
	scene_083.queue_free()
	await process_frame
	print("PASS 0.83 lit surfaces, dissipative corpse contact and repeated impulse")
	var scene_084 = load("res://scenes/campaign_2.tscn").instantiate()
	scene_084.profile_path = PATH
	root.add_child(scene_084)
	scene_084.set_physics_process(false)
	await physics_frame
	var grid_084 = scene_084.environment_system
	if grid_084.electrical_units.is_empty() or grid_084.electrical_units.size()>18:
		fail("electrical unit budget and authored anchors")
		return
	var unit_084: Dictionary = grid_084.electrical_units[0]
	if not grid_084.damage_electrical(unit_084["body"],100.0) or float(unit_084["fault"])!=1.0:
		fail("electrical impact fault")
		return
	if grid_084.drain_electrical_events().size()!=1 or not grid_084.drain_electrical_events().is_empty():
		fail("electrical event drain")
		return
	grid_084.advance_electrical(30.0,unit_084["at"])
	if float(unit_084["fault"])!=0.0:
		fail("temporary electrical fault recovery")
		return
	for key_084 in ["metal_impact","wood_impact","glass_impact","glass_break","electrical"]:
		if not scene_084.sound.streams.has(key_084) or scene_084.sound.streams[key_084].get_length()<=0.0:
			fail("offline material Foley")
			return
	scene_084.fx.cover = scene_084.weather
	scene_084.fx.airflow = Vector2.RIGHT*25.0
	var room_084: Rect2 = scene_084.level.annex_rooms[0]
	if scene_084.fx.air_at(room_084.get_center())!=Vector2.ZERO:
		fail("smoke uses its own roof coverage")
		return
	for j_084 in range(120):
		scene_084.fx.material_impact(scene_084.level.world_entry,Vector2.RIGHT,"metal")
		scene_084.fx.electrical_arc(scene_084.level.world_entry)
	if scene_084.fx.impact_marks.size()!=96 or scene_084.fx.arcs.size()!=12:
		fail("impact and arc budgets")
		return
	scene_084.fx.advance(0.3)
	if not scene_084.fx.arcs.is_empty():
		fail("electrical arc lifetime")
		return
	scene_084.queue_free()
	await process_frame
	print("PASS 0.84 electrical faults, material audio, roof-aware smoke and bounded impacts")
	var audit_085 = load("res://scenes/campaign_2.tscn").instantiate()
	audit_085.profile_path = PATH
	audit_085.environment_seed_override = 8500
	root.add_child(audit_085)
	audit_085.set_physics_process(false)
	await physics_frame
	audit_085.weather.target_intensity = 0.9
	audit_085.weather.advance(1.0,false)
	audit_085.weather.advance(1.0,true)
	if audit_085.weather.intensity>0.01 or audit_085.weather.world_intensity<0.89 or audit_085.weather.world_wind<=0.0:
		fail("roof attenuates listener but preserves world climate")
		return
	var atmos_085 = audit_085.atmosphere_layer
	atmos_085.advance(4.0,audit_085.player.position,false,1.0,Vector2.RIGHT,2,3,audit_085.selected_fixtures)
	var fog_085: float = atmos_085.fog
	atmos_085.advance(1.0,audit_085.player.position,true,1.0,Vector2.RIGHT,2,3,audit_085.selected_fixtures)
	if atmos_085.fog<fog_085-0.001:
		fail("outdoor fog independent of roof over listener")
		return
	atmos_085.advance(0.001,audit_085.player.position,true,1.0,Vector2.RIGHT,2,0,audit_085.selected_fixtures)
	if atmos_085.nearby_puddles.size()>10 or atmos_085.nearby_banks.size()>2:
		fail("immediate adaptive atmospheric budget")
		return
	audit_085.level.set_runtime_materials(false)
	if audit_085.level.runtime_materials_enabled:
		fail("runtime material fallback")
		return
	audit_085.level.set_runtime_materials(true)
	var spot_085: Vector2 = audit_085.player.position
	audit_085.fx.ignite(spot_085+Vector2(1200,0),false)
	audit_085.fx.ignite(spot_085+Vector2(50,0),false)
	audit_085.fx.blast(spot_085+Vector2(1400,0))
	audit_085._update_blast_lighting()
	if not audit_085.blast_lights[0].visible or audit_085.blast_lights[0].position.distance_to(spot_085)>60.0:
		fail("nearby fire light not starved by distant effects")
		return
	var crate_085 = audit_085.level.mobile_crates.keys()[0]
	audit_085.level.add_crate_impulse(crate_085,Vector2.RIGHT*90)
	var impulse_085: Vector2 = audit_085.level.crate_impulses[crate_085]
	audit_085.level.advance_crate_impulses(0.0)
	if audit_085.level.crate_impulses.get(crate_085,Vector2.ZERO)!=impulse_085:
		fail("zero delta preserves crate impulse")
		return
	audit_085.fx.material_impact(spot_085,Vector2.RIGHT,"wood")
	audit_085.fx.advance(25.0)
	if not audit_085.fx.impact_marks.is_empty():
		fail("impact marks expire")
		return
	audit_085.queue_free()
	await process_frame
	print("PASS 0.85 environmental integration audit and adaptive budgets")
	var audit_086 = load("res://scenes/campaign_2.tscn").instantiate()
	audit_086.profile_path = PATH
	audit_086.environment_seed_override = 8600
	root.add_child(audit_086)
	audit_086.set_physics_process(false)
	await physics_frame
	var pos_086: Vector2 = audit_086.level.annex_rooms[0].get_center()
	audit_086.level.refresh_shadow_occluders(pos_086,true,3)
	if audit_086.level.active_occluders<=0 or audit_086.level.active_occluders>96:
		fail("ultra shadow budget")
		return
	audit_086.level.refresh_shadow_occluders(pos_086,false,2)
	if audit_086.level.active_occluders>48:
		fail("adaptive shadow budget invalidates stationary cache")
		return
	audit_086.level.refresh_shadow_occluders(pos_086,false,0)
	if audit_086.level.active_occluders!=0:
		fail("disabled shadows release all active occluders")
		return
	for occ_086 in audit_086.level.shadow_occluders:
		if is_instance_valid(occ_086) and occ_086.visible:
			fail("inactive occluder visible")
			return
	audit_086.level.refresh_shadow_occluders(pos_086,false,3)
	if audit_086.level.active_occluders<=0:
		fail("shadow budget restores at stationary position")
		return
	var wind_086 = audit_086.weather
	wind_086.set_wind_seed(12345)
	wind_086.advance(1.0,false)
	var heading_086: Vector2 = wind_086.wind_direction
	var speed_086: float = wind_086.world_wind
	wind_086.set_wind_seed(12345)
	wind_086.advance(1.0,false)
	if not wind_086.wind_direction.is_equal_approx(heading_086) or not is_equal_approx(wind_086.world_wind,speed_086):
		fail("reproducible wind seed")
		return
	var ray_from_086 := Vector2(70,70)
	var ray_to_086 := Vector2(10,70)
	var clipped_086: Vector2 = audit_086.fx.clipped_endpoint(ray_from_086,ray_to_086)
	if clipped_086.x<39.0 or clipped_086.x>70.0:
		fail("visual effect ray respects boundary wall")
		return
	var inside_wall_086 := Vector2(20,70)
	if audit_086.fx.clipped_endpoint(inside_wall_086,Vector2(90,70))!=inside_wall_086:
		fail("effect ray starting inside collider remains at origin")
		return
	audit_086.fx.shatter(Vector2(65,70),"glass",Vector2(20,20))
	for fragment_086 in audit_086.fx.fragments:
		if fragment_086["start"].x<39.0 or fragment_086["end"].x<39.0:
			fail("fragment cannot cross boundary on creation")
			return
	audit_086.queue_free()
	await process_frame
	print("PASS 0.86 adaptive occluders, deterministic wind and safe effect rays")
	var perf_088 = load("res://scenes/campaign_2.tscn").instantiate()
	perf_088.profile_path = PATH
	root.add_child(perf_088)
	perf_088.set_physics_process(false)
	await physics_frame
	var view_088 := Rect2(80,80,720,420)
	if not perf_088.level.set_render_window(view_088) or perf_088.level.set_render_window(Rect2(100,100,720,420)):
		fail("map render cache hysteresis")
		return
	if not perf_088.level.render_contains(Rect2(100,100,50,50)) or perf_088.level.render_contains(Rect2(3000,2000,50,50)):
		fail("map viewport visibility")
		return
	# Ground culling uses padded bounds, including line width and crossing
	# segments whose two endpoints may both lie outside the viewport.
	var cross_0966: Rect2 = perf_088.level.ground_segment_bounds(Vector2(-500,200),Vector2(3000,200),76.0)
	var far_0966: Rect2 = perf_088.level.ground_segment_bounds(Vector2(3000,2000),Vector2(3300,2100),76.0)
	if not perf_088.level._ground_command_visible(cross_0966) or perf_088.level._ground_command_visible(far_0966):
		fail("ground culling preserves crossing segments and skips distant geometry")
		return
	perf_088.level.set_ground_culling_reference(true)
	if not perf_088.level._ground_command_visible(far_0966):
		fail("ground culling reference restores commands")
		return
	perf_088.level.set_ground_culling_reference(false)
	print("PASS 0.96.6 conservative ground command bounds and reference switch")
	var footprint_0967 = preload("res://systems/light_footprint_lab.gd")
	var light_image_0967 := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	light_image_0967.fill(Color(0,0,0,0))
	light_image_0967.fill_rect(Rect2i(8,10,16,12),Color.WHITE)
	var compact_0967: Rect2i = footprint_0967.symmetric_crop_rect(light_image_0967)
	if compact_0967!=Rect2i(6,8,20,16) or compact_0967.get_center()!=Vector2i(16,16):
		fail("symmetric light crop preserves center and filtering margin")
		return
	light_image_0967.set_pixel(0,16,Color.WHITE)
	var asym_0967: Rect2i = footprint_0967.symmetric_crop_rect(light_image_0967)
	if asym_0967.position.x!=0 or asym_0967.size.x!=32:
		fail("light crop never discards off-center luminous texels")
		return
	var env_0967 = perf_088.environment_system
	if env_0967.room_light_unique_textures+env_0967.room_light_shared_hits!=env_0967.room_light_textures.size():
		fail("room light deduplication accounting")
		return
	print("PASS 0.96.7 exact room light cache and conservative footprint bounds")
	var road_0968 := PackedVector2Array([Vector2(-500,200),Vector2(2000,200),Vector2(2000,800)])
	var road_bounds_0968: Rect2 = perf_088.level.ground_polyline_bounds(road_0968,256.0)
	if not road_bounds_0968.encloses(Rect2(-500,200,2500,600)):
		fail("road culling retains full polyline and joins")
		return
	var uv_0968: Vector2 = perf_088.level.ground_tile_uv(Vector2(384,512),Vector2(40,40),Vector2(2048,2048))
	if not uv_0968.is_equal_approx(Vector2(344,472)/2048.0):
		fail("ground partition keeps original UV phase")
		return
	if perf_088.level.ground_partition_lab:
		fail("experimental ground partition must be disabled in production")
		return
	perf_088.level.set_ground_partition_lab(true)
	if not is_instance_valid(perf_088.level.ground_partition_layer) or perf_088.level.ground_partition_tiles.is_empty():
		fail("ground partition lab creates independent canvas tiles")
		return
	perf_088.level.set_ground_partition_lab(false)
	if perf_088.level.ground_partition_lab or perf_088.level.ground_partition_layer.visible:
		fail("ground partition lab restores reference")
		return
	print("PASS 0.96.8 ground partition UV, conservative bounds and fallback")
	var source_0969 := Rect2(0,0,3600,2640)
	var cover_0969 := Rect2(42,42,3516,2556)
	var strips_0969: Array[Rect2] = perf_088.level.ground_uncovered_rects(source_0969,cover_0969)
	var area_0969 := 0.0
	for i in range(strips_0969.size()):
		var strip_0969 := strips_0969[i]
		if not source_0969.encloses(strip_0969) or strip_0969.intersects(cover_0969):
			fail("opaque ground subtraction bounds")
			return
		for j in range(i):
			if strip_0969.intersects(strips_0969[j]):
				fail("opaque ground subtraction overlap")
				return
		area_0969 += strip_0969.get_area()
	if strips_0969.size()!=4 or not is_equal_approx(area_0969+cover_0969.get_area(),source_0969.get_area()):
		fail("opaque ground subtraction preserves coverage")
		return
	if perf_088.level.ground_overdraw_lab:
		fail("ground overdraw experiment must be disabled in production")
		return
	perf_088.level.set_ground_overdraw_lab(true)
	perf_088.level.set_ground_overdraw_lab(false)
	print("PASS 0.96.9 opaque ground subtraction and default safety")
	var nav_088: int = perf_088.level.nav_revision
	var prop_count_088: int = perf_088.level.props.size()
	var wall_count_088: int = perf_088.level.walls.size()
	if not perf_088.level.set_render_window(Rect2(2500,1500,720,420)) or not perf_088.level.render_contains(Rect2(3000,1600,50,50)):
		fail("map restores distant geometry on camera movement")
		return
	if perf_088.level.nav_revision!=nav_088 or perf_088.level.props.size()!=prop_count_088 or perf_088.level.walls.size()!=wall_count_088:
		fail("render culling never mutates world or navigation")
		return
	perf_088.fx.set_render_window(view_088)
	if perf_088.fx.effect_visible(Vector2(3000,2000),100.0) or not perf_088.fx.trace_visible(Vector2(-500,200),Vector2(3000,200)):
		fail("effect visibility includes crossing traces")
		return
	perf_088.fx.ignite(Vector2(3000,2000),false)
	perf_088.fx.advance(0.5)
	if perf_088.fx.fires.is_empty() or float(perf_088.fx.fires[0]["time"])>=8.0:
		fail("offscreen effects still simulate")
		return
	var art_088 = perf_088.player.art
	art_088.set_render_culled(true)
	var phase_088: float = art_088.stride_phase
	art_088.update_art(0.2,Vector2.RIGHT,Vector2.RIGHT)
	if art_088.visible or art_088.stride_phase==phase_088:
		fail("culled actor still advances animation phase")
		return
	art_088.set_render_culled(false)
	if not art_088.visible:
		fail("actor art restored")
		return
	if not perf_088.should_use_mobile_viewport(Vector2i(2400,1080),Vector2i(1280,720)) or perf_088.should_use_mobile_viewport(Vector2i(1280,720),Vector2i(1280,720)):
		fail("mobile viewport cap only for high pixel count")
		return
	perf_088.queue_free()
	await process_frame
	print("PASS 0.88 render-only culling, cached map window and mobile pixel budget")
	var Branding_089 = preload("res://systems/branding.gd")
	var loader_089 = preload("res://systems/scene_loader.gd").new()
	root.add_child(loader_089)
	await process_frame
	await process_frame
	if not is_instance_valid(loader_089.progress) or loader_089.progress.value!=0.0 or loader_089.progress.max_value!=100.0 or loader_089.background.texture==null:
		fail("loading screen with real progress control and fallback")
		return
	loader_089._fail()
	if not loader_089.retry_button.visible or loader_089.progress.visible:
		fail("loading error recovery")
		return
	loader_089.queue_free()
	await process_frame
	for path_089 in [Branding_089.WALLPAPER,Branding_089.LOADING,Branding_089.LOGO,Branding_089.ICON]:
		if Branding_089.texture(path_089)==null:
			fail("complete brand texture set")
			return
	print("PASS 0.89 original branding runtime textures")
	print("PASS 0.89 loading progress UI and fallback")
	var art_090 = preload("res://systems/actor_art.gd")
	var player_090 = preload("res://systems/player.gd")
	if not is_equal_approx(player_090.BASE_MOVE_SPEED,200.0):
		fail("new standard operator speed")
		return
	if not is_zero_approx(art_090.knife_sweep(0.0)) or not is_zero_approx(art_090.knife_sweep(1.0)) or art_090.knife_sweep(0.20)>-0.9 or art_090.knife_sweep(0.64)<0.9:
		fail("knife windup strike recovery curve")
		return
	var knife_actor_090 = art_090.new()
	root.add_child(knife_actor_090)
	knife_actor_090.begin_knife(PI*0.5)
	if not knife_actor_090.knife_pose_active() or not is_equal_approx(knife_actor_090.knife_heading,PI*0.5):
		fail("knife visual trigger")
		return
	knife_actor_090.update_art(0.12,Vector2.RIGHT,Vector2.UP)
	if not knife_actor_090.knife_pose_active():
		fail("knife remains active while moving")
		return
	knife_actor_090.update_art(0.25,Vector2.ZERO,Vector2.RIGHT)
	if knife_actor_090.knife_pose_active():
		fail("knife visual recovers")
		return
	knife_actor_090.begin_knife(0.0)
	knife_actor_090.clear_weapon_animation()
	if knife_actor_090.knife_pose_active():
		fail("knife reset on weapon transition")
		return
	knife_actor_090.queue_free()
	await process_frame
	print("PASS 0.90 knife animation lifecycle, movement speed and enlarged monsters")
	var audit_091 = load("res://scenes/campaign_2.tscn").instantiate()
	audit_091.profile_path = PATH
	root.add_child(audit_091)
	audit_091.set_physics_process(false)
	await physics_frame
	var operator_091 = audit_091.player
	operator_091.cooldown = 0.0
	var ammo_091: int = operator_091.magazines[operator_091.weapon]
	if not audit_091.melee() or not operator_091.art.knife_pose_active():
		fail("actual mission knife triggers visual")
		return
	if audit_091.shoot() or operator_091.magazines[operator_091.weapon]!=ammo_091 or not operator_091.art.knife_pose_active():
		fail("held fire cannot cancel knife or consume ammo")
		return
	operator_091.art.update_art(0.33,Vector2.ZERO,Vector2.RIGHT)
	if operator_091.art.knife_pose_active() or not audit_091.shoot():
		fail("fire resumes after knife recovery")
		return
	operator_091.health = 0.0
	audit_091.knife_left = 0.0
	if audit_091.melee():
		fail("downed operator cannot attack with knife")
		return
	operator_091.health = 100.0
	audit_091._update_environment_lighting(1.0,false)
	var fixture_091: PointLight2D = audit_091.scene_lights[0]
	var old_anchor_091 := Vector2(500,500)
	fixture_091.position = old_anchor_091
	fixture_091.energy = 0.9
	fixture_091.visible = true
	var next_091: Dictionary = audit_091.selected_fixtures[0].duplicate()
	next_091["at"] = Vector2(3300,2200)
	audit_091.selected_fixtures[0] = next_091
	audit_091.render_bounds_enabled = true
	audit_091.render_view = Rect2(350,350,300,300)
	audit_091.lighting_refresh_left = 10.0
	audit_091._update_environment_lighting(0.016,false)
	if not fixture_091.visible or fixture_091.position!=old_anchor_091 or fixture_091.energy>=0.9 or fixture_091.energy<=0.0:
		fail("light fades at actual anchor instead of target visibility")
		return
	for tick_091 in range(20):
		audit_091._update_environment_lighting(0.016,false)
	if fixture_091.visible or fixture_091.position!=next_091["at"]:
		fail("pooled light relocates only after fade")
		return
	audit_091.render_view = Rect2(3150,2050,300,300)
	audit_091._update_environment_lighting(0.016,false)
	if not fixture_091.visible or fixture_091.energy<=0.0:
		fail("pooled source restored when camera returns")
		return
	audit_091.queue_free()
	await process_frame
	print("PASS 0.90.1 real knife input arbitration and anchored light fade")
	var rules_092 = preload("res://systems/run_rules.gd")
	var art_092 = preload("res://systems/actor_art.gd")
	var enemy_092 = preload("res://systems/enemy.gd")
	var random_092 := RandomNumberGenerator.new()
	random_092.seed = 9200
	var cash_count_092 := 0
	for sample_092 in range(10000):
		if rules_092.cash_drop_amount("predator",random_092.randf())>0:
			cash_count_092 += 1
	if cash_count_092<2000 or cash_count_092>2400 or rules_092.cash_drop_amount("crate",0.16)!=0 or rules_092.cash_drop_amount("boss",1.0)!=24:
		fail("rarer independent cash drop distribution")
		return
	if not art_092.gait_is_running(0.99,false) or not art_092.gait_is_running(0.88,true) or art_092.gait_is_running(0.80,true) or art_092.gait_is_running(0.88,false):
		fail("zombie gait hysteresis")
		return
	if enemy_092.corpse_drag("predator",true)>=enemy_092.corpse_drag("predator",false) or enemy_092.corpse_drag("brute",false)<=enemy_092.corpse_drag("predator",false):
		fail("mass and wet surface friction")
		return
	var street_092 = load("res://scenes/campaign_2.tscn").instantiate()
	street_092.profile_path = PATH
	root.add_child(street_092)
	street_092.set_physics_process(false)
	await physics_frame
	var env_092 = street_092.environment_system
	var found_092 := false
	for item_092 in env_092.fixtures:
		if str(item_092["kind"])!="room":
			street_092.player.position = item_092["at"]
			found_092 = true
			break
	if not found_092 or not is_instance_valid(env_092.street_glow):
		fail("street fixtures with static glow")
		return
	# 0.95.2: the cached ground is a separate behind-parent canvas;
	# a geometry redraw must not invalidate its command list.
	if not is_instance_valid(street_092.level.ground_layer) or not street_092.level.ground_layer.show_behind_parent:
		fail("static ground cache missing")
		return
	var test_view_0952 := Rect2(Vector2(100,100),Vector2(640,360))
	if not env_092.set_render_window(test_view_0952) or env_092.set_render_window(test_view_0952):
		fail("decoration view cache stability")
		return
	if not env_092.decoration_visible(Vector2(100,100),env_092.decoration_view,true) or env_092.decoration_visible(Vector2(100000,100000),env_092.decoration_view,true):
		fail("decoration broad phase")
		return
	street_092.set_environment_period(2)
	street_092._update_environment_lighting(1.0,false)
	if street_092.selected_fixtures.is_empty() or str(street_092.selected_fixtures[0]["kind"])=="room" or street_092.scene_lights[0].energy<0.8:
		fail("night street lamp priority and energy")
		return
	# Validate the cap with guaranteed boss drops without any random outcome.
	street_092.drops.clear()
	for drop_092 in range(rules_092.CASH_MAX_GROUND+3):
		street_092._roll_cash_drop(Vector2(500+drop_092*50,500),"boss")
	var total_092 := 0
	for bundle_092 in street_092.drops:
		total_092 += int(bundle_092["amount"])
	if street_092.drops.size()!=rules_092.CASH_MAX_GROUND or total_092!=(rules_092.CASH_MAX_GROUND+3)*24:
		fail("boss cash never lost at ground cap")
		return
	street_092.drops.clear()
	if not street_092.sound.streams.has("cash_pickup") or street_092.sound.streams["cash_pickup"].get_length()<0.3:
		fail("dedicated money pickup sound")
		return
	street_092.queue_free()
	await process_frame
	print("PASS 0.92 street lighting, rare cash, gait stability and wet corpse friction")
	var global_signatures_040 := {}
	var entries_040 := {}
	for stage_040 in range(4):
		var world_040 = level_script_032.new()
		world_040.campaign_stage = stage_040
		world_040.open_campaign = true
		world_040.layout_seed = 401
		root.add_child(world_040)
		await physics_frame
		if world_040.world_plan.is_empty() or world_040.annex_rooms.size()<12 or world_040.polygon_facilities.size()!=3 or world_040.mobile_crates.size()!=6 or not world_040.doors.is_empty() or not world_040.secondary_gate_rects.is_empty():
			fail("independent global geometry")
			return
		# 0.43: authored physical furniture, not just decorative decals.
		var authored_props_043 := 0
		for room_spec_043 in world_040.world_plan["rooms"]:
			for entry_043 in room_spec_043["props"]:
				authored_props_043 += 1
				var matching_043 := false
				for placed_043 in world_040.props:
					if placed_043["rect"]==entry_043[0] and placed_043["kind"]==entry_043[1]:
						matching_043 = is_instance_valid(placed_043["body"])
						break
				if not matching_043:
					fail("authored furniture missing collider")
					return
		if authored_props_043 != world_040.annex_rooms.size()*2+[17,27,31,34][stage_040]:
			fail("authored furniture count")
			return
		if not is_instance_valid(world_040.room_art_atlas) or world_040.room_art_atlas.get_size()!=Vector2(3600,2640):
			fail("baked campaign room art")
			return
		# Native atlas coverage must include every authored room + filter
		# guard without any overlapping draw regions or UV rescaling.
		var atlas_area_0954 := 0.0
		var atlas_regions_0954: Array[Rect2] = world_040.room_art_regions
		for i_0954 in range(atlas_regions_0954.size()):
			var region_0954: Rect2 = atlas_regions_0954[i_0954]
			atlas_area_0954 += region_0954.get_area()
			if not Rect2(0,0,3600,2640).encloses(region_0954):
				fail("room atlas region outside world")
				return
			for j_0954 in range(i_0954):
				if region_0954.intersects(atlas_regions_0954[j_0954]):
					fail("room atlas region overlap")
					return
		if atlas_area_0954<=0.0 or atlas_area_0954>=3600.0*2640.0*0.65:
			fail("room atlas transparent coverage budget")
			return
		for room_0954 in world_040.world_plan["rooms"]:
			var padded_0954: Rect2 = room_0954["rect"].grow(4.0)
			var coverage_0954 := 0.0
			for region_0954 in atlas_regions_0954:
				coverage_0954 += region_0954.intersection(padded_0954).get_area()
			if not is_equal_approx(coverage_0954,padded_0954.get_area()):
				fail("room atlas lost authored pixels or filter guard")
				return
		print("ROOM_ATLAS_COVERAGE ",stage_040," ",atlas_area_0954," / 9504000")
		var landscape_043: Array = load("res://systems/world_plans.gd").landscape(stage_040)
		if landscape_043.size()!=[12,12,11,12][stage_040]:
			fail("exterior surface composition")
			return
		for patch_043 in landscape_043:
			var bounds_043: Rect2 = patch_043[0]
			if not world_040.spawn_cell_clear(bounds_043.get_center()) or world_040.is_inside(bounds_043.get_center()):
				fail("exterior surface obstructed")
				return
		global_signatures_040[str(world_040.walls)] = true
		entries_040[world_040.world_entry] = true
		if not world_040.spawn_cell_clear(world_040.world_entry) or not world_040.spawn_cell_clear(world_040.world_exit):
			fail("global entry and exit free")
			return
		for room_040 in world_040.annex_rooms:
			if not world_040.spawn_cell_clear(room_040.get_center()) or world_040.path_between(world_040.world_entry,room_040.get_center()).is_empty():
				fail("all world rooms accessible")
				return
		for point_040 in world_040.core_landmarks:
			if not world_040.spawn_cell_clear(point_040) or world_040.path_between(world_040.world_entry,point_040).is_empty():
				fail("global irregular facilities accessible")
				return
		for site_040 in world_040.world_sites:
			var candidates_040: Array[Vector2] = world_040.global_spawn_candidates(site_040)
			var reachable_040 := 0
			for candidate_040 in candidates_040:
				if not world_040.path_between(candidate_040,site_040).is_empty():
					reachable_040 += 1
			if reachable_040<8 or candidates_040.size()>48:
				fail("global encounter paths")
				return
		world_040.queue_free()
		await process_frame
	if global_signatures_040.size()!=4 or entries_040.size()!=4:
		fail("four independent campaign layouts and starts")
		return
	print("PASS 0.40 independent campaign world plans and global encounters")
	print("PASS 0.43 109 additional authored furniture placements with physical bodies and room routes")
	var hd_scene_041 = load("res://scenes/campaign_2.tscn").instantiate()
	root.add_child(hd_scene_041)
	hd_scene_041.set_physics_process(false)
	await physics_frame
	if hd_scene_041.level.photo_material_count!=7 or hd_scene_041.level.model_textures.size()!=19:
		fail("photographic art and rendered meshes loaded")
		return
	for key_041 in hd_scene_041.level.model_textures:
		var tex_041: Texture2D = hd_scene_041.level.model_textures[key_041]
		if maxi(tex_041.get_width(),tex_041.get_height())<512:
			fail("3D prop render resolution")
			return
	var crate_041 = hd_scene_041.level.mobile_crates.keys()[0]
	var sprite_041: Sprite2D = crate_041.get_child(2)
	if sprite_041.texture!=hd_scene_041.level.model_textures["push_crate"]:
		fail("3D rendered crate integrated")
		return
	for key_041 in ["theme_industry","theme_hospital","theme_lab","metalstep_0","metalstep_1","metalstep_2","metalstep_3"]:
		if not hd_scene_041.sound.streams.has(key_041):
			fail("new sound imported "+key_041)
			return
	if hd_scene_041.sound.chapter_ambience.stream==null:
		fail("thematic ambient layer active")
		return
	if hd_scene_041.sound.chapter_ambience.volume_db<-35.0:
		fail("ambient layer audible")
		return
	hd_scene_041.queue_free()
	await process_frame
	print("PASS 0.41 photographic materials, rendered props and layered ambience")
	var rendered_042 := {}
	for stage_042 in range(4):
		var world_042 = level_script_032.new()
		world_042.campaign_stage = stage_042
		world_042.open_campaign = true
		root.add_child(world_042)
		await physics_frame
		if world_042.model_textures.size()!=19:
			fail("complete model library")
			return
		for item_042 in world_042.props:
			var kind_042 := str(item_042["kind"])
			var style_042 := str(item_042.get("style",""))
			if world_042.model_textures.has(style_042):
				rendered_042[style_042] = true
			elif world_042.model_textures.has(kind_042) and not world_042.theme_textures.has(style_042):
				rendered_042[kind_042] = true
		world_042.queue_free()
		await process_frame
	# Three new models also serve legacy maps (loose crates, transformer, sofas).
	if not rendered_042.has("push_crate") or not rendered_042.has("tool_cabinet"):
		fail("model library integrated in actual campaign")
		return
	print("PASS 0.42 nine licensed props and themed render selection")
	for key_045 in ["retail_shelf","turbine","relay_panel","maintenance_cart"]:
		if not rendered_042.has(key_045):
			fail("new themed model not used "+key_045)
			return
	var layout_045: Dictionary = level_script_032.model_sprite_layout(Vector2(512,1024),Vector2(100,50))
	if layout_045["size"]!=Vector2(50,100) or not is_equal_approx(float(layout_045["angle"]),PI/2.0):
		fail("rendered prop orientation and proportions")
		return
	var layout_flat_045: Dictionary = level_script_032.model_sprite_layout(Vector2(1024,512),Vector2(120,90))
	if layout_flat_045["size"]!=Vector2(120,60):
		fail("rendered prop aspect ratio")
		return
	print("PASS 0.45 fifteen models, thematic placement and aspect preservation")
	for key_046 in ["surgical_table","med_cart","lab_station","containment_pod"]:
		if not rendered_042.has(key_046):
			fail("original medical prop not integrated "+key_046)
			return
	print("PASS 0.46 nineteen rendered props including four medical themes")
	var graphics_047 = load("res://systems/graphics.gd")
	var temp_047 := "user://colapso_graphics_test.cfg"
	DirAccess.remove_absolute(temp_047+".graphics")
	if graphics_047.read(temp_047)!=3 or graphics_047.save(temp_047,1)!=OK or graphics_047.read(temp_047)!=1:
		fail("graphics setting persistence")
		return
	DirAccess.remove_absolute(temp_047+".graphics")
	for tier_047 in range(4):
		var quality_world_047 = level_script_032.new()
		quality_world_047.graphics_tier = tier_047
		quality_world_047.campaign_stage = 1
		quality_world_047.open_campaign = true
		root.add_child(quality_world_047)
		await physics_frame
		var limit_047: int = [512,1024,2048,2048][tier_047]
		var atlas_047: int = [900,1800,3600,3600][tier_047]
		var model_047: int = [384,512,1024,1024][tier_047]
		if quality_world_047.environment_materials["industrial"].get_width()!=limit_047 or quality_world_047.room_art_atlas.get_width()!=atlas_047:
			fail("graphics tier physical texture resolution")
			return
		for tex_047 in quality_world_047.model_textures.values():
			if maxi(tex_047.get_width(),tex_047.get_height())>model_047:
				fail("graphics tier model texture budget")
				return
		quality_world_047.refresh_shadow_occluders(quality_world_047.world_entry,true)
		if quality_world_047.active_occluders>graphics_047.SHADOW_BUDGET[tier_047]:
			fail("graphics tier shadow budget")
			return
		quality_world_047.queue_free()
		await process_frame
	print("PASS 0.47 persisted graphics quality and real texture and shadow budgets")







	await process_frame
	await create_timer(0.15).timeout
	quit(0)
