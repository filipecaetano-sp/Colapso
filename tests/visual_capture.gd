extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	root.size = Vector2i(1280,720)
	var scene = load("res://scenes/operation.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.player.position = Vector2(650,650)
	for slot in ["helmet","vest","boots"]:
		scene.player.set_equipment(slot,true)
	scene.camera.reset_smoothing()
	scene.weather.advance(1.0,false)
	scene._update_environment_lighting(1.0,false)
	print("Raster road active: ",scene.level.road_texture.resource_path)
	print("Live monsters: Primordial and Predator")
	print("Raster survivor sequences: ",scene.player.art.survivor_frames.size())
	print("Pavement texture: ",scene.level.pavement_texture.resource_path)
	print("Interior texture: ",scene.level.interior_texture.resource_path)
	for i in range(6):
		scene.spawn_enemy(["walker","runner","brute","spitter","charger","walker"][i])
		var enemy = scene.enemies.back()
		enemy.position = Vector2(860+90*(i%3),550+100*(i/3))
		enemy.art.update_art(0.1,Vector2.LEFT,Vector2.LEFT)
		if enemy.kind in ["spitter","charger"]:
			enemy.art.attack = 0.35
			enemy.art.attack_length = 0.7
	scene.player.art.update_art(0.15,Vector2.DOWN,Vector2.RIGHT)
	scene.player.art.flash = 0.06
	scene.glow.energy = 0.8
	scene.projectiles.launch(Vector2(910,640),Vector2.LEFT,11.0)
	scene.projectiles.advance(0.12,scene.player)
	scene.fx.trace(Vector2(675,650),Vector2(880,650))
	scene.fx.blast(Vector2(745,540))
	scene.fx.blood(Vector2(880,650),true)
	scene.feedback_layer.notify_hit(true)
	scene.feedback_layer.advance(0.0,true,scene._feedback_goal())
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var out := OS.get_environment("COLAPSO_CAPTURE_DIR")
	if out.is_empty():
		out = "user://"
	if image.is_empty() or image.save_png(out.path_join("gameplay.png"))!=OK:
		push_error("CAPTURE FAILED")
		quit(1)
		return
	print("PASS real 2D render ",image.get_size())
	# Freeze identical effect data and compare original command list with
	# cached decals in a real isolated viewport, including overlapping alpha.
	var fx_view_0956 := SubViewport.new()
	fx_view_0956.size = Vector2i(320,240)
	fx_view_0956.transparent_bg = true
	fx_view_0956.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(fx_view_0956)
	var fx_0956 = preload("res://systems/fx.gd").new()
	fx_view_0956.add_child(fx_0956)
	fx_0956.blast(Vector2(140,120))
	fx_0956.blood(Vector2(145,125),true)
	fx_0956.trace(Vector2(80,120),Vector2(240,125))
	fx_0956.set_decal_reference(true)
	await process_frame
	await RenderingServer.frame_post_draw
	var fx_reference_0956 := fx_view_0956.get_texture().get_image()
	fx_0956.set_decal_reference(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var fx_cached_0956 := fx_view_0956.get_texture().get_image()
	if fx_reference_0956.is_empty() or fx_cached_0956.is_empty() or fx_reference_0956.get_data()!=fx_cached_0956.get_data():
		push_error("CAPTURE FAILED persistent decal draw parity")
		quit(1)
		return
	var rebuilds_0956: int = fx_0956.decal_draw_rebuilds
	for tick_0956 in range(3):
		fx_0956.advance(0.016)
		await process_frame
		await RenderingServer.frame_post_draw
	if fx_0956.decal_draw_rebuilds!=rebuilds_0956:
		push_error("CAPTURE FAILED persistent decal cache invalidated by dynamic FX")
		quit(1)
		return
	fx_view_0956.queue_free()
	print("PASS 0.95.6 pixel-identical persistent decal cache and redraw isolation")
	var ambient_view_0957 := SubViewport.new()
	ambient_view_0957.size = Vector2i(256,128)
	ambient_view_0957.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ambient_view_0957)
	var ambient_rect_0957 := ColorRect.new()
	ambient_rect_0957.size = Vector2(256,128)
	ambient_rect_0957.color = Color(0.8,0.8,0.8,1)
	var ambient_mask_0957 := Image.create_empty(16,8,false,Image.FORMAT_R8)
	ambient_mask_0957.fill(Color.BLACK)
	ambient_mask_0957.fill_rect(Rect2i(8,0,8,8),Color.WHITE)
	var ambient_material_0957 := ShaderMaterial.new()
	ambient_material_0957.shader = preload("res://shaders/spatial_ambient.gdshader")
	ambient_material_0957.set_shader_parameter("indoor_mask",ImageTexture.create_from_image(ambient_mask_0957))
	ambient_material_0957.set_shader_parameter("world_extent",Vector2(256,128))
	ambient_material_0957.set_shader_parameter("indoor_gain",Vector3(0.7,0.7,0.7))
	ambient_rect_0957.material = ambient_material_0957
	ambient_view_0957.add_child(ambient_rect_0957)
	await process_frame
	await RenderingServer.frame_post_draw
	var ambient_image_0957 := ambient_view_0957.get_texture().get_image()
	if ambient_image_0957.is_empty() or ambient_image_0957.get_pixel(32,64).r-ambient_image_0957.get_pixel(224,64).r<0.12:
		push_error("CAPTURE FAILED spatial ambient shader coverage")
		quit(1)
		return
	var midpoint_0957 := ambient_image_0957.get_pixel(127,64).r
	if midpoint_0957>=ambient_image_0957.get_pixel(32,64).r or midpoint_0957<=ambient_image_0957.get_pixel(224,64).r:
		push_error("CAPTURE FAILED spatial ambient transition")
		quit(1)
		return
	# Compare the reference fragment normalization against vertex
	# normalization, including coordinates outside the world, fractional
	# translation, rotation and linear filtering at indoor boundaries.
	ambient_rect_0957.position = Vector2(-13.25,-4.5)
	ambient_rect_0957.rotation = 0.035
	ambient_rect_0957.size = Vector2(285,145)
	await process_frame
	await RenderingServer.frame_post_draw
	var optimized_0960 := ambient_view_0957.get_texture().get_image()
	ambient_material_0957.shader = preload("res://tests/spatial_ambient_reference.gdshader")
	ambient_material_0957.set_shader_parameter("indoor_mask",ImageTexture.create_from_image(ambient_mask_0957))
	ambient_material_0957.set_shader_parameter("world_extent",Vector2(256,128))
	ambient_material_0957.set_shader_parameter("indoor_gain",Vector3(0.7,0.7,0.7))
	await process_frame
	await RenderingServer.frame_post_draw
	var original_0960 := ambient_view_0957.get_texture().get_image()
	if original_0960.is_empty() or optimized_0960.is_empty():
		push_error("CAPTURE FAILED ambient shader comparison")
		quit(1)
		return
	var max_error_0960 := 0.0
	for y_0960 in range(128):
		for x_0960 in range(256):
			var old_0960 := original_0960.get_pixel(x_0960,y_0960)
			var new_0960 := optimized_0960.get_pixel(x_0960,y_0960)
			max_error_0960 = maxf(max_error_0960,maxf(absf(old_0960.r-new_0960.r),maxf(absf(old_0960.g-new_0960.g),maxf(absf(old_0960.b-new_0960.b),absf(old_0960.a-new_0960.a)))))
	if max_error_0960>2.0/255.0:
		push_error("CAPTURE FAILED ambient shader parity: "+str(max_error_0960))
		quit(1)
		return
	print("PASS 0.96.0 ambient shader parity max error ",max_error_0960)
	ambient_view_0957.queue_free()
	print("PASS 0.95.7 rendered spatial ambient mask and smooth transition")
	var fixture_view_0958 := SubViewport.new()
	fixture_view_0958.size = Vector2i(320,240)
	fixture_view_0958.transparent_bg = true
	fixture_view_0958.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(fixture_view_0958)
	var env_0958 = preload("res://systems/environment.gd").new()
	env_0958.fixtures.append({"at":Vector2(120,120),"kind":"street","room":Rect2(),"id":0})
	env_0958.fixtures.append({"at":Vector2(180,120),"kind":"room","room":Rect2(140,80,80,80),"id":1})
	env_0958.sync_street_glow()
	fixture_view_0958.add_child(env_0958)
	env_0958.set_period(2)
	env_0958.set_fixed_decoration_reference(true)
	await process_frame
	await RenderingServer.frame_post_draw
	var fixture_reference_0958 := fixture_view_0958.get_texture().get_image()
	env_0958.set_fixed_decoration_reference(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var fixture_cached_0958 := fixture_view_0958.get_texture().get_image()
	if fixture_reference_0958.is_empty() or fixture_cached_0958.is_empty() or fixture_reference_0958.get_data()!=fixture_cached_0958.get_data():
		push_error("CAPTURE FAILED fixed fixture command parity")
		quit(1)
		return
	fixture_view_0958.queue_free()
	print("PASS 0.95.8 fixed fixture command pixel parity")
	if scene.tactical_map.get_global_rect().position.x>30.0 or scene.weapon_panel.get_global_rect().position.y<550.0 or scene.action_bar.get_global_rect().end.x>1080.0 or scene.action_bar.get_global_rect().position.x<200.0:
		push_error("CAPTURE FAILED gameplay HUD bounds")
		quit(1)
		return
	print("PASS 0.21 gameplay HUD bounds")
	image = null
	# Inspect the actual player-to-monster proportions with the existing
	# gameplay camera and HUD, not a magnified sprite contact sheet.
	var saved_positions_062: Array[Vector2] = []
	for live_062 in scene.enemies:
		saved_positions_062.append(live_062.position)
	var scale_offsets_062 := [Vector2(-95,-35),Vector2(100,65),Vector2(100,-45),Vector2(-155,110),Vector2(175,100),Vector2(0,-125)]
	for i_062 in range(scene.enemies.size()):
		var live_062 = scene.enemies[i_062]
		live_062.position = scene.player.position+scale_offsets_062[i_062%scale_offsets_062.size()]
		live_062.art.cancel_attack()
		live_062.art.update_art(0.25,Vector2.ZERO,live_062.position.direction_to(scene.player.position))
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var scale_capture_062 := root.get_texture().get_image()
	if scale_capture_062.is_empty() or scale_capture_062.save_png(out.path_join("monster_scale_gameplay.png"))!=OK:
		push_error("CAPTURE FAILED monster scale gameplay")
		quit(1)
		return
	for i_062 in range(scene.enemies.size()):
		scene.enemies[i_062].position = saved_positions_062[i_062]
	print("PASS 0.62 monster scale gameplay capture")
	var previous_weapon_064: int = scene.player.weapon
	scene.player.grant_run_weapon(3,1)
	if not scene.player.select_weapon(3) or not scene.player.art.uses_operator_atlas():
		push_error("CAPTURE FAILED operator carbine asset")
		quit(1)
		return
	for i_064 in range(scene.enemies.size()):
		scene.enemies[i_064].position = scene.player.position+scale_offsets_062[i_064%scale_offsets_062.size()]
	scene.player.art.update_art(0.25,Vector2.RIGHT,Vector2.RIGHT)
	scene._update_hud()
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var operator_capture_064 := root.get_texture().get_image()
	if operator_capture_064.is_empty() or operator_capture_064.save_png(out.path_join("operator_carbine_gameplay.png"))!=OK:
		push_error("CAPTURE FAILED operator carbine gameplay")
		quit(1)
		return
	scene.player.art.update_art(0.25,Vector2.DOWN,Vector2.RIGHT)
	scene.player.art.begin_reload()
	scene.player.art.reload_pose = 0.5
	if not scene.player.art.operator_draws_full_body(true):
		push_error("CAPTURE FAILED operator identity during strafe reload")
		quit(1)
		return
	await create_timer(0.20).timeout
	await RenderingServer.frame_post_draw
	var strafe_frame_087 := root.get_texture().get_image()
	if strafe_frame_087.is_empty() or strafe_frame_087.save_png(out.path_join("operator_strafe_reload.png"))!=OK:
		push_error("CAPTURE FAILED operator strafe reload")
		quit(1)
		return
	scene.player.art.clear_weapon_animation()
	scene.player.select_weapon(0)
	scene.player.art.begin_operator_knockdown()
	scene.player.art.update_art(0.65,Vector2.ZERO,Vector2.ZERO)
	await create_timer(0.20).timeout
	await RenderingServer.frame_post_draw
	var downed_capture_065 := root.get_texture().get_image()
	if downed_capture_065.is_empty() or downed_capture_065.save_png(out.path_join("operator_downed.png"))!=OK:
		push_error("CAPTURE FAILED operator downed")
		quit(1)
		return
	scene.player.art.reset_operator_knockdown()
	for slot_091 in ["helmet","vest","boots"]:
		scene.player.set_equipment(slot_091,false)
	scene.player.art.update_art(0.25,Vector2.DOWN,Vector2.RIGHT)
	scene.player.art.begin_knife(0.0)
	var previous_phase_091 := 0.0
	for phase_091 in [0.20,0.44,0.70]:
		scene.player.art.update_art((phase_091-previous_phase_091)*scene.player.art.KNIFE_POSE_DURATION,Vector2.DOWN,Vector2.RIGHT)
		previous_phase_091 = phase_091
		await process_frame
		await RenderingServer.frame_post_draw
		var knife_frame_091 := root.get_texture().get_image()
		if knife_frame_091.is_empty() or knife_frame_091.save_png(out.path_join("operator_knife_%d.png" % int(round(phase_091*100.0))))!=OK:
			push_error("CAPTURE FAILED knife animation phase")
			quit(1)
			return
	scene.player.art.clear_weapon_animation()
	for slot_091 in ["helmet","vest","boots"]:
		scene.player.set_equipment(slot_091,true)
	print("PASS 0.90.1 three knife animation captures without armor")
	print("PASS 0.65 operator downed gameplay capture")
	print("PASS 0.87 operator independent strafe and pistol downed capture")
	scene.player.select_weapon(previous_weapon_064)
	for i_064 in range(scene.enemies.size()):
		scene.enemies[i_064].position = saved_positions_062[i_064]
	print("PASS 0.64 operator carbine gameplay capture")
	for sector in [1,2]:
		scene.player.position = Vector2(1660,800) if sector==1 else Vector2(2910,640)
		scene.sector = sector
		scene._update_environment_lighting(1.0,false)
		scene.camera.reset_smoothing()
		scene._update_hud()
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame.is_empty() or frame.save_png(out.path_join("operation_sector_%d.png" % (sector+1)))!=OK:
			push_error("CAPTURE FAILED sector "+str(sector+1))
			quit(1)
			return
	print("PASS 0.10 capture three operation environments")
	scene.sector_spawned = 0
	scene.spawn_enemy("warden")
	if not is_instance_valid(scene.active_boss):
		push_error("CAPTURE FAILED boss spawn")
		quit(1)
		return
	scene.active_boss.position = Vector2(3120,640)
	scene.active_boss.begin_special("fan")
	scene.active_boss.art.update_art(0.1,Vector2.ZERO,Vector2.LEFT)
	scene._update_hud()
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var boss_image := root.get_texture().get_image()
	if boss_image.is_empty() or boss_image.save_png(out.path_join("boss_encounter.png"))!=OK:
		push_error("CAPTURE FAILED boss")
		quit(1)
		return
	print("PASS 0.16 boss encounter render")
	scene.enemies.erase(scene.active_boss)
	scene.tactical_map.boss = null
	scene.active_boss.queue_free()
	scene.active_boss = null
	await process_frame
	scene.sector_spawned = 0
	scene.spawn_enemy("herald")
	if not is_instance_valid(scene.active_boss) or not scene.active_boss.art.herald_skin:
		push_error("CAPTURE FAILED herald spawn")
		quit(1)
		return
	scene.active_boss.position = Vector2(3120,640)
	scene.active_boss.begin_special("nova")
	scene.active_boss.art.update_art(0.1,Vector2.ZERO,Vector2.LEFT)
	scene._update_hud()
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var herald_image := root.get_texture().get_image()
	if herald_image.is_empty() or herald_image.save_png(out.path_join("herald_encounter.png"))!=OK:
		push_error("CAPTURE FAILED herald")
		quit(1)
		return
	print("PASS 0.22 distinct herald render")
	scene.level._prop(Rect2(2830,570,112,24),"barricade")
	scene.level._prop(Rect2(3040,740,105,30),"barrier")
	var wood: Object = null
	var concrete: Object = null
	for body in scene.level.damageables:
		if body.position.is_equal_approx(Vector2(2886,582)):
			wood = body
		if body.position.is_equal_approx(Vector2(3092.5,755)):
			concrete = body
	await physics_frame
	scene._hit_prop(wood,120.0,Vector2.RIGHT*180.0)
	scene._hit_prop(concrete,100.0)
	scene.fx.advance(0.15)
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	var debris_image := root.get_texture().get_image()
	if debris_image.is_empty() or debris_image.save_png(out.path_join("environment_destruction.png"))!=OK:
		push_error("CAPTURE FAILED destruction")
		quit(1)
		return
	print("PASS 0.24 environment damage render")
	scene.sound.stop_all()
	scene.queue_free()
	await process_frame
	for screen_name in ["menu","campaign","inventory","training","workshop","recovery","collection","dossier"]:
		var screen = load("res://scenes/"+screen_name+".tscn").instantiate()
		root.add_child(screen)
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		if screenshot.is_empty() or screenshot.save_png(out.path_join("ui_"+screen_name+".png"))!=OK:
			push_error("CAPTURE FAILED UI "+screen_name)
			quit(1)
			return
		if screen_name=="menu":
			if screen.dashboard.get_global_rect().end.y>720.0 or screen.footer.get_global_rect().end.y>720.0 or screen.dashboard.get_global_rect().end.x>1280.0:
				push_error("CAPTURE FAILED dashboard overflow: dashboard=%s footer=%s header=%s" % [screen.dashboard.get_global_rect(),screen.footer.get_global_rect(),screen.header.get_global_rect()])
				quit(1)
				return
		screen.queue_free()
		await process_frame
	print("PASS 0.20 five interface captures and dashboard bounds")
	root.size = Vector2i(1600,720)
	var wide_menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(wide_menu)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var wide_view: Rect2 = wide_menu.get_viewport_rect()
	var wide_image := root.get_texture().get_image()
	if wide_view.size.x<1500.0 or wide_menu.dashboard.get_global_rect().end.x>wide_view.size.x+1.0 or wide_menu.footer.get_global_rect().end.y>wide_view.size.y+1.0 or wide_image.is_empty() or wide_image.save_png(out.path_join("ui_menu_wide.png"))!=OK:
		push_error("CAPTURE FAILED 0.94 ultrawide menu")
		quit(1)
		return
	wide_menu.queue_free()
	await process_frame
	root.size = Vector2i(1280,720)
	await process_frame
	print("PASS 0.94 ultrawide menu layout")
	var showcase := Node2D.new()
	root.add_child(showcase)
	var background := ColorRect.new()
	background.color = Color("#172126")
	background.size = Vector2(1280,720)
	showcase.add_child(background)
	var actor_script = preload("res://systems/actor_art.gd")
	for i in range(3):
		var actor = actor_script.new()
		actor.configure_identity(["assault","medic","heavy"][i],{"helmet":3,"vest":5,"boots":2})
		actor.equipment = {"helmet":true,"vest":true,"boots":true}
		actor.weapon = i
		actor.position = Vector2(260+i*380,180)
		actor.scale = Vector2.ONE*3.0
		showcase.add_child(actor)
		actor.update_art(0.12,Vector2.RIGHT,Vector2.RIGHT)
	for i in range(2):
		var actor = actor_script.new()
		actor.kind = ["brute","predator"][i]
		actor.position = Vector2(360+i*560,490)
		actor.scale = Vector2.ONE*2.25
		showcase.add_child(actor)
		actor.update_art(0.12,Vector2.RIGHT,Vector2.RIGHT)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var lineup := root.get_texture().get_image()
	if lineup.is_empty() or lineup.save_png(out.path_join("character_lineup.png"))!=OK:
		push_error("CAPTURE FAILED character lineup")
		quit(1)
		return
	showcase.queue_free()
	print("PASS 0.23 character lineup render")
	await process_frame
	var infected_showcase := Node2D.new()
	root.add_child(infected_showcase)
	var infected_background := ColorRect.new()
	infected_background.color = Color("#172126")
	infected_background.size = Vector2(1280,720)
	infected_showcase.add_child(infected_background)
	for i_044 in range(8):
		var actor_044 = actor_script.new()
		actor_044.kind = "brute" if i_044<4 else "predator"
		actor_044.position = Vector2(170.0+float(i_044%4)*310.0,190.0+floorf(float(i_044)/4.0)*335.0)
		actor_044.scale = Vector2.ONE*1.8
		infected_showcase.add_child(actor_044)
		var heading_044 := float(i_044%4)*PI/2.0
		actor_044.update_art(0.20,Vector2.from_angle(heading_044),Vector2.from_angle(heading_044))
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var infected_frame_044 := root.get_texture().get_image()
	if infected_frame_044.is_empty() or infected_frame_044.save_png(out.path_join("infected_motion.png"))!=OK:
		push_error("CAPTURE FAILED infected motion")
		quit(1)
		return
	infected_showcase.queue_free()
	await process_frame
	print("PASS 0.61 two monster families motion showcase capture")
	# Dedicated runtime render: all eight authored directions plus
	# distinct animation states at a useful inspection scale.
	var monster_board_057 := Node2D.new()
	root.add_child(monster_board_057)
	var monster_bg_057 := ColorRect.new()
	monster_bg_057.color = Color("#233033")
	monster_bg_057.size = Vector2(1280,720)
	monster_board_057.add_child(monster_bg_057)
	for pose_057 in range(16):
		var monster_057 = actor_script.new()
		monster_057.kind = "brute"
		monster_057.position = Vector2(85.0+float(pose_057%8)*158.0,190.0+floorf(float(pose_057)/8.0)*320.0)
		monster_057.scale = Vector2.ONE
		monster_board_057.add_child(monster_057)
		if not monster_057.uses_primordial_atlas():
			push_error("CAPTURE FAILED primordial texture inactive")
			quit(1)
			return
		var row_057 := pose_057%8
		var heading_057 := float(row_057-2)*PI/4.0
		monster_057.facing = heading_057
		monster_057.primordial_direction_index = row_057
		monster_057.animation_clock = 0.0
		monster_057.stride_phase = 0.5
		if pose_057>=8:
			match row_057:
				0:
					monster_057.moving_visual = true
					monster_057.move_blend = 0.5
				1:
					monster_057.moving_visual = true
					monster_057.move_blend = 1.0
				2,3:
					monster_057.begin_attack(0.62,Vector2.from_angle(heading_057))
					monster_057.primordial_attack_variant = row_057-2
					monster_057.attack = 0.09
				4:
					monster_057.hurt = 0.09
				5:
					monster_057.begin_primordial_stagger(0.24)
				6,7:
					monster_057.begin_death(Vector2.from_angle(heading_057),0.0)
					monster_057.fall = 0.50 if row_057==6 else 1.0
		monster_057.queue_redraw()
		var label_057 := Label.new()
		label_057.text = ["N","NE","E","SE","S","SW","W","NW"][row_057] if pose_057<8 else ["Walk","Run","Attack A","Attack B","Hit","Stagger","Fall","Dead"][row_057]
		label_057.position = monster_057.position+Vector2(-52.0,117.0)
		label_057.size = Vector2(104.0,24.0)
		label_057.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		monster_board_057.add_child(label_057)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var monster_capture_057 := root.get_texture().get_image()
	if monster_capture_057.is_empty() or monster_capture_057.save_png(out.path_join("primordial_actions.png"))!=OK:
		push_error("CAPTURE FAILED primordial actions")
		quit(1)
		return
	monster_board_057.queue_free()
	await process_frame
	print("PASS 0.57 primordial eight directions and action render")
	var monster_board_061 := Node2D.new()
	root.add_child(monster_board_061)
	var monster_bg_061 := ColorRect.new()
	monster_bg_061.color = Color("#233033")
	monster_bg_061.size = Vector2(1280,720)
	monster_board_061.add_child(monster_bg_061)
	for pose_061 in range(16):
		var monster_061 = actor_script.new()
		monster_061.kind = "predator"
		monster_061.position = Vector2(85.0+float(pose_061%8)*158.0,190.0+floorf(float(pose_061)/8.0)*320.0)
		monster_061.scale = Vector2.ONE
		monster_board_061.add_child(monster_061)
		if not monster_061.uses_predator_atlas():
			push_error("CAPTURE FAILED predator texture inactive")
			quit(1)
			return
		var row_061 := pose_061%8
		var heading_061 := float(row_061-2)*PI/4.0
		monster_061.facing = heading_061
		monster_061.primordial_direction_index = row_061
		monster_061.animation_clock = 0.0
		monster_061.stride_phase = 0.5
		if pose_061>=8:
			match row_061:
				0:
					monster_061.moving_visual = true
					monster_061.move_blend = 0.5
				1:
					monster_061.moving_visual = true
					monster_061.move_blend = 1.0
				2,3:
					monster_061.begin_attack(0.62,Vector2.from_angle(heading_061))
					monster_061.primordial_attack_variant = row_061-2
					monster_061.attack = 0.09
				4:
					monster_061.hurt = 0.09
				5:
					monster_061.begin_primordial_stagger(0.24)
				6,7:
					monster_061.begin_death(Vector2.from_angle(heading_061),0.0)
					monster_061.fall = 0.50 if row_061==6 else 1.0
		monster_061.queue_redraw()
		var label_061 := Label.new()
		label_061.text = ["N","NE","E","SE","S","SW","W","NW"][row_061] if pose_061<8 else ["Walk","Run","Attack A","Attack B","Hit","Stagger","Fall","Dead"][row_061]
		label_061.position = monster_061.position+Vector2(-52.0,117.0)
		label_061.size = Vector2(104.0,24.0)
		label_061.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		monster_board_061.add_child(label_061)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var monster_capture_061 := root.get_texture().get_image()
	if monster_capture_061.is_empty() or monster_capture_061.save_png(out.path_join("predador_actions.png"))!=OK:
		push_error("CAPTURE FAILED predator actions")
		quit(1)
		return
	monster_board_061.queue_free()
	await process_frame
	print("PASS 0.61 predator eight directions and action render")
	# Real draw path, opposite target bearing, each locomotion direction.
	var board_066 := Node2D.new()
	root.add_child(board_066)
	var bg_066 := ColorRect.new()
	bg_066.color = Color("#233033")
	bg_066.size = Vector2(1280,720)
	board_066.add_child(bg_066)
	for family_066 in range(2):
		for gait_066 in range(2):
			for row_066 in range(8):
				var actor_066 = actor_script.new()
				actor_066.kind = "brute" if family_066==0 else "predator"
				actor_066.position = Vector2(85+row_066*158,95+(family_066*2+gait_066)*175)
				actor_066.scale = Vector2.ONE*0.82
				board_066.add_child(actor_066)
				var heading_066 := Vector2.from_angle(float(row_066-2)*PI/4.0)
				actor_066.update_art(0.25,heading_066*(0.5 if gait_066==0 else 1.0),-heading_066)
				if actor_066.primordial_direction_index!=row_066:
					push_error("CAPTURE FAILED travel direction")
					quit(1)
					return
				var arrow_066 := Line2D.new()
				arrow_066.width = 2.0
				arrow_066.default_color = Color("#e6bf79")
				var start_066: Vector2 = actor_066.position+Vector2(0,62)
				var end_066 := start_066+heading_066*20.0
				arrow_066.points = PackedVector2Array([start_066,end_066,end_066-heading_066.rotated(0.55)*7.0,end_066,end_066-heading_066.rotated(-0.55)*7.0])
				board_066.add_child(arrow_066)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var capture_066 := root.get_texture().get_image()
	if capture_066.is_empty() or capture_066.save_png(out.path_join("monster_travel_directions.png"))!=OK:
		push_error("CAPTURE FAILED monster travel directions")
		quit(1)
		return
	board_066.queue_free()
	await process_frame
	print("PASS 0.66 walk and run all eight directions capture")
	for stage_030 in range(4):
		var chapter_view = load("res://scenes/campaign_%d.tscn" % (stage_030+1)).instantiate()
		root.add_child(chapter_view)
		chapter_view.set_physics_process(false)
		chapter_view.player.position = Vector2(1800,640)
		chapter_view.sector = 1
		chapter_view.camera.reset_smoothing()
		chapter_view._update_hud()
		chapter_view.weather.advance(0.4,false)
		chapter_view._update_environment_lighting(1.0,false)
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var chapter_frame := root.get_texture().get_image()
		if chapter_frame.is_empty() or chapter_frame.save_png(out.path_join("chapter_%d.png" % (stage_030+1)))!=OK:
			push_error("CAPTURE FAILED authored chapter "+str(stage_030+1))
			quit(1)
			return
		var room_031: Rect2 = chapter_view.level.interiors[2]
		chapter_view.player.position = room_031.get_center()
		chapter_view.camera.reset_smoothing()
		chapter_view._update_environment_lighting(1.0,true)
		chapter_view.weather.advance(1.0,true)
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var indoor_frame_031 := root.get_texture().get_image()
		if indoor_frame_031.is_empty() or indoor_frame_031.save_png(out.path_join("chapter_%d_interior.png" % (stage_030+1)))!=OK:
			push_error("CAPTURE FAILED chapter interior")
			quit(1)
			return
		chapter_view.sound.stop_all()
		chapter_view.queue_free()
		await process_frame
	print("PASS 0.30 four authored chapter captures")
	print("PASS 0.31 four interior material and lighting captures")
	var annex_view = load("res://scenes/campaign_4.tscn").instantiate()
	root.add_child(annex_view)
	annex_view.set_physics_process(false)
	annex_view.sector = 1
	annex_view.player.position = Vector2(1800,1990)
	annex_view.camera.reset_smoothing()
	annex_view._update_environment_lighting(1.0,false)
	annex_view._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var annex_image := root.get_texture().get_image()
	if annex_image.is_empty() or annex_image.save_png(out.path_join("expanded_court.png"))!=OK:
		push_error("CAPTURE FAILED expanded court")
		quit(1)
		return
	var annex_room: Rect2 = annex_view.level.annex_rooms[5]
	annex_view.player.position = annex_room.get_center()
	annex_view.camera.reset_smoothing()
	annex_view._update_environment_lighting(1.0,true)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var furnished_image := root.get_texture().get_image()
	if furnished_image.is_empty() or furnished_image.save_png(out.path_join("expanded_room.png"))!=OK:
		push_error("CAPTURE FAILED furnished room")
		quit(1)
		return
	annex_view.sound.stop_all()
	annex_view.queue_free()
	print("PASS 0.32 expanded court and furnished room captures")
	await process_frame
	for stage_033 in range(5):
		var architecture_view = load("res://scenes/campaign_%d.tscn" % (stage_033+1)).instantiate()
		root.add_child(architecture_view)
		architecture_view.set_physics_process(false)
		architecture_view.sector = 1
		architecture_view.player.position = architecture_view.level.annex_rooms[4].get_center()
		architecture_view.camera.reset_smoothing()
		architecture_view._update_environment_lighting(1.0,true)
		architecture_view._update_hud()
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		var architecture_image := root.get_texture().get_image()
		if architecture_image.is_empty() or architecture_image.save_png(out.path_join("architecture_%d.png" % (stage_033+1)))!=OK:
			push_error("CAPTURE FAILED architecture")
			quit(1)
			return
		architecture_view.sound.stop_all()
		architecture_view.queue_free()
		await process_frame
	print("PASS 0.33 five architectural environment captures")
	var route_view = load("res://scenes/campaign_2.tscn").instantiate()
	root.add_child(route_view)
	route_view.set_physics_process(false)
	route_view.level.open_door(0)
	route_view.sector_clear = true
	route_view.player.position = route_view.level.world_entry+Vector2(-100,120)
	route_view.camera.reset_smoothing()
	route_view._update_environment_lighting(1.0,false)
	route_view._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var route_image := root.get_texture().get_image()
	if route_image.is_empty() or route_image.save_png(out.path_join("alternate_route.png"))!=OK:
		push_error("CAPTURE FAILED alternate route")
		quit(1)
		return
	route_view.player.position = route_view.level.core_landmarks[0]
	route_view.camera.reset_smoothing()
	route_view._update_environment_lighting(1.0,true)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var core_image := root.get_texture().get_image()
	if core_image.is_empty() or core_image.save_png(out.path_join("integrated_facility.png"))!=OK:
		push_error("CAPTURE FAILED integrated facility")
		quit(1)
		return
	route_view.sound.stop_all()
	route_view.queue_free()
	print("PASS 0.34 alternate route and integrated facility captures")
	await process_frame
	var radial_view = load("res://scenes/campaign_4.tscn").instantiate()
	root.add_child(radial_view)
	radial_view.set_physics_process(false)
	var radial_bounds: Rect2 = radial_view.level.polygon_facilities[1]["bounds"]
	radial_view.player.position = radial_bounds.get_center()
	radial_view.sector = 1
	radial_view.camera.reset_smoothing()
	radial_view._update_environment_lighting(1.0,true)
	radial_view._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var radial_image := root.get_texture().get_image()
	if radial_image.is_empty() or radial_image.save_png(out.path_join("radial_facility.png"))!=OK:
		push_error("CAPTURE FAILED radial facility")
		quit(1)
		return
	radial_view.sound.stop_all()
	radial_view.queue_free()
	print("PASS 0.35 radial facility render")
	await process_frame
	var field_view_036 = load("res://scenes/campaign_3.tscn").instantiate()
	root.add_child(field_view_036)
	field_view_036.set_physics_process(false)
	field_view_036.player.position = field_view_036.field_objectives.sites[1]
	field_view_036.interact()
	field_view_036._advance_field_mission(0.2)
	field_view_036.camera.reset_smoothing()
	field_view_036._update_environment_lighting(1.0,true)
	field_view_036.tactical_map.queue_redraw()
	field_view_036._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var field_frame_036 := root.get_texture().get_image()
	if field_frame_036.is_empty() or field_frame_036.save_png(out.path_join("field_objectives.png"))!=OK:
		push_error("CAPTURE FAILED field objectives")
		quit(1)
		return
	field_view_036.sound.stop_all()
	field_view_036.queue_free()
	print("PASS 0.36 nonlinear mission render")
	await process_frame
	var details_view_037 = load("res://scenes/campaign_4.tscn").instantiate()
	root.add_child(details_view_037)
	details_view_037.set_physics_process(false)
	details_view_037.player.position = details_view_037.level.annex_rooms[5].get_center()
	details_view_037.sector = 1
	details_view_037.camera.reset_smoothing()
	details_view_037._update_environment_lighting(1.0,true)
	details_view_037._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var details_image_037 := root.get_texture().get_image()
	if details_image_037.is_empty() or details_image_037.save_png(out.path_join("raster_interior.png"))!=OK:
		push_error("CAPTURE FAILED raster interior")
		quit(1)
		return
	# Isolate the atlas itself in a real rendered SubViewport. Compare
	# full-quad sampling against the production region geometry at native
	# fractional zoom. Save both images for seam review; no GPU FPS claim.
	var atlas_view_0954 := SubViewport.new()
	atlas_view_0954.size = Vector2i(960,540)
	atlas_view_0954.transparent_bg = true
	atlas_view_0954.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(atlas_view_0954)
	var atlas_node_0954 := Node2D.new()
	atlas_node_0954.position = Vector2(-110.25,-72.5)
	atlas_node_0954.scale = Vector2.ONE*0.77
	atlas_view_0954.add_child(atlas_node_0954)
	var atlas_texture_0954: Texture2D = details_view_037.level.room_art_atlas
	var regions_0954: Array[Rect2] = details_view_037.level.room_art_regions
	var reference_0954 := [true]
	atlas_node_0954.draw.connect(func():
		if reference_0954[0]:
			atlas_node_0954.draw_texture_rect(atlas_texture_0954,Rect2(0,0,3600,2640),false)
		else:
			for region_0954 in regions_0954:
				atlas_node_0954.draw_texture_rect_region(atlas_texture_0954,region_0954,region_0954,Color.WHITE,false,false))
	atlas_node_0954.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var full_0954 := atlas_view_0954.get_texture().get_image()
	reference_0954[0] = false
	atlas_node_0954.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var cropped_0954 := atlas_view_0954.get_texture().get_image()
	if full_0954.is_empty() or cropped_0954.is_empty() or full_0954.save_png(out.path_join("room_atlas_reference.png"))!=OK or cropped_0954.save_png(out.path_join("room_atlas_regions.png"))!=OK:
		push_error("CAPTURE FAILED room atlas comparison")
		quit(1)
		return
	# Allow a small rasterization rounding tolerance, but detect visible
	# changes across the whole sampled area.
	var error_sum_0954 := 0.0
	var large_errors_0954 := 0
	for y_0954 in range(full_0954.get_height()):
		for x_0954 in range(full_0954.get_width()):
			var a_0954 := full_0954.get_pixel(x_0954,y_0954)
			var b_0954 := cropped_0954.get_pixel(x_0954,y_0954)
			var error_0954 := maxf(maxf(absf(a_0954.r-b_0954.r),absf(a_0954.g-b_0954.g)),maxf(absf(a_0954.b-b_0954.b),absf(a_0954.a-b_0954.a)))
			error_sum_0954 += error_0954
			if error_0954>3.0/255.0:
				large_errors_0954 += 1
	var pixels_0954 := full_0954.get_width()*full_0954.get_height()
	print("ROOM_ATLAS_RENDER_DIFF mean=",error_sum_0954/float(pixels_0954)," pixels_over_3=",large_errors_0954)
	if large_errors_0954>pixels_0954*0.002 or error_sum_0954/float(pixels_0954)>0.001:
		push_error("CAPTURE FAILED room atlas visual parity")
		quit(1)
		return
	atlas_view_0954.queue_free()
	details_view_037.sound.stop_all()
	details_view_037.queue_free()
	print("PASS 0.37 raster interior render")
	await process_frame
	var theme_view_038 = load("res://scenes/campaign_4.tscn").instantiate()
	root.add_child(theme_view_038)
	theme_view_038.set_physics_process(false)
	for room_038 in theme_view_038.level.room_metadata:
		if str(theme_view_038.level.room_metadata[room_038]["name"])=="Pesquisa biológica":
			theme_view_038.player.position = room_038.get_center()
			break
	theme_view_038.sector = clampi(floori(theme_view_038.player.position.x/1200.0),0,2)
	theme_view_038.camera.reset_smoothing()
	theme_view_038._update_environment_lighting(1.0,true)
	theme_view_038._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var theme_frame_038 := root.get_texture().get_image()
	if theme_frame_038.is_empty() or theme_frame_038.save_png(out.path_join("themed_lab.png"))!=OK:
		push_error("CAPTURE FAILED themed lab")
		quit(1)
		return
	theme_view_038.sound.stop_all()
	theme_view_038.queue_free()
	print("PASS 0.38 themed laboratory render")
	await process_frame
	var shadow_view_039 = load("res://scenes/campaign_2.tscn").instantiate()
	root.add_child(shadow_view_039)
	shadow_view_039.set_physics_process(false)
	var room_shadow_039: Rect2 = shadow_view_039.level.annex_rooms[0]
	shadow_view_039.player.position = room_shadow_039.get_center()
	shadow_view_039.camera.reset_smoothing()
	shadow_view_039._update_environment_lighting(1.0,true)
	shadow_view_039._update_hud()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var shadow_frame_039 := root.get_texture().get_image()
	if shadow_frame_039.is_empty() or shadow_frame_039.save_png(out.path_join("dynamic_shadows.png"))!=OK:
		push_error("CAPTURE FAILED dynamic shadows")
		quit(1)
		return
	shadow_view_039.set_dynamic_shadows(false)
	shadow_view_039._update_environment_lighting(1.0,true)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var no_shadow_frame_039 := root.get_texture().get_image()
	if no_shadow_frame_039.is_empty() or no_shadow_frame_039.save_png(out.path_join("shadow_fallback.png"))!=OK:
		push_error("CAPTURE FAILED shadow fallback")
		quit(1)
		return
	shadow_view_039.sound.stop_all()
	shadow_view_039.queue_free()
	print("PASS 0.39 dynamic shadow and fallback captures")
	await process_frame
	for stage_040 in range(4):
		var map_view_040 = load("res://scenes/campaign_%d.tscn" % (stage_040+1)).instantiate()
		root.add_child(map_view_040)
		map_view_040.set_physics_process(false)
		map_view_040.player.position = map_view_040.level.world_sites[1]
		map_view_040.camera.reset_smoothing()
		map_view_040._update_environment_lighting(1.0,true)
		map_view_040._update_hud()
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var frame_040 := root.get_texture().get_image()
		if frame_040.is_empty() or frame_040.save_png(out.path_join("world_%d.png" % (stage_040+1)))!=OK:
			push_error("CAPTURE FAILED independent world")
			quit(1)
			return
		map_view_040.sound.stop_all()
		map_view_040.queue_free()
		await process_frame
	print("PASS 0.40 four independent world captures")
	await process_frame
	var hd_view_041 = load("res://scenes/campaign_2.tscn").instantiate()
	root.add_child(hd_view_041)
	hd_view_041.set_physics_process(false)
	var crate_body_041 = hd_view_041.level.mobile_crates.keys()[0]
	hd_view_041.player.position = crate_body_041.position+Vector2(0,130)
	hd_view_041.camera.reset_smoothing()
	hd_view_041._update_environment_lighting(1.0,false)
	hd_view_041._update_hud()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var hd_frame_041 := root.get_texture().get_image()
	if hd_frame_041.is_empty() or hd_frame_041.save_png(out.path_join("photoreal_environment.png"))!=OK:
		push_error("CAPTURE FAILED photographic environment")
		quit(1)
		return
	hd_view_041.sound.stop_all()
	hd_view_041.queue_free()
	print("PASS 0.41 photographic environment capture")
	await process_frame
	var prop_view_042 = load("res://scenes/campaign_1.tscn").instantiate()
	root.add_child(prop_view_042)
	prop_view_042.set_physics_process(false)
	for item_042 in prop_view_042.level.props:
		if str(item_042.get("style",""))=="tool_cabinet":
			var box_042: Rect2 = item_042["rect"]
			prop_view_042.player.position = box_042.get_center()+Vector2(0,105)
			break
	prop_view_042.camera.reset_smoothing()
	prop_view_042._update_environment_lighting(1.0,true)
	prop_view_042._update_hud()
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var frame_042 := root.get_texture().get_image()
	if frame_042.is_empty() or frame_042.save_png(out.path_join("rendered_workshop.png"))!=OK:
		push_error("CAPTURE FAILED rendered workshop")
		quit(1)
		return
	prop_view_042.sound.stop_all()
	prop_view_042.queue_free()
	print("PASS 0.42 rendered workshop capture")
	await process_frame
	for stage_043 in range(4):
		var view_043 = load("res://scenes/campaign_%d.tscn" % (stage_043+1)).instantiate()
		root.add_child(view_043)
		view_043.set_physics_process(false)
		var best_room_043: Rect2 = view_043.level.annex_rooms[0]
		var best_count_043 := 0
		for room_043 in view_043.level.world_plan["rooms"]:
			if room_043["props"].size()>best_count_043:
				best_count_043 = room_043["props"].size()
				best_room_043 = room_043["rect"]
		view_043.player.position = best_room_043.get_center()
		view_043.camera.reset_smoothing()
		view_043._update_environment_lighting(1.0,true)
		view_043._update_hud()
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var frame_043 := root.get_texture().get_image()
		if frame_043.is_empty() or frame_043.save_png(out.path_join("furnished_%d.png" % (stage_043+1)))!=OK:
			push_error("CAPTURE FAILED furnished world")
			quit(1)
			return
		view_043.sound.stop_all()
		view_043.queue_free()
		await process_frame
	print("PASS 0.43 four furnished world captures")
	var graphics_046 = load("res://systems/graphics.gd")
	var profile_046 := "user://visual_quality_046.cfg"
	for tier_046 in [0,3]:
		if graphics_046.save(profile_046,tier_046)!=OK:
			push_error("CAPTURE FAILED quality persistence")
			quit(1)
			return
		var hospital_046 = load("res://scenes/campaign_3.tscn").instantiate()
		hospital_046.profile_path = profile_046
		root.add_child(hospital_046)
		hospital_046.set_physics_process(false)
		for item_046 in hospital_046.level.props:
			if str(item_046.get("style",""))=="surgical_table":
				var bed_046: Rect2 = item_046["rect"]
				hospital_046.player.position = bed_046.get_center()+Vector2(0,100)
				break
		for slot_046 in ["helmet","vest","boots"]:
			hospital_046.player.set_equipment(slot_046,true)
		hospital_046.camera.reset_smoothing()
		hospital_046._update_environment_lighting(1.0,true)
		hospital_046._update_hud()
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		var shot_046 := root.get_texture().get_image()
		if shot_046.is_empty() or shot_046.save_png(out.path_join("hospital_quality_%d.png" % tier_046))!=OK:
			push_error("CAPTURE FAILED quality comparison")
			quit(1)
			return
		hospital_046.sound.stop_all()
		hospital_046.queue_free()
		await process_frame
	DirAccess.remove_absolute(profile_046+".graphics")
	print("PASS 0.46 hospital and tactical equipment captures low and ultra")
	var environment_view_075 = load("res://scenes/campaign_2.tscn").instantiate()
	environment_view_075.environment_seed_override = 24075
	environment_view_075.environment_period_override = 0
	root.add_child(environment_view_075)
	environment_view_075.set_physics_process(false)
	environment_view_075.player.position = environment_view_075.level.world_entry
	environment_view_075.camera.reset_smoothing()
	for period_075 in [0,1,2]:
		environment_view_075.weather.target_intensity = 0.85 if period_075==2 else 0.0
		environment_view_075.weather.advance(1.0,false)
		environment_view_075.set_environment_period(period_075)
		environment_view_075._update_environment_lighting(1.0,false)
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var frame_075 := root.get_texture().get_image()
		if frame_075.is_empty() or frame_075.save_png(out.path_join("environment_period_%d.png" % period_075))!=OK:
			push_error("CAPTURE FAILED environment period")
			quit(1)
			return
	environment_view_075.sound.stop_all()
	environment_view_075.queue_free()
	await process_frame
	print("PASS 0.75 daytime, dusk and rainy night captures")
	var advanced_view_080 = load("res://scenes/campaign_2.tscn").instantiate()
	advanced_view_080.environment_seed_override = 8000
	advanced_view_080.environment_period_override = 2
	root.add_child(advanced_view_080)
	advanced_view_080.set_physics_process(false)
	advanced_view_080.player.position = advanced_view_080.level.world_entry
	advanced_view_080.player.facing = Vector2.RIGHT
	advanced_view_080.camera.reset_smoothing()
	advanced_view_080.weather.target_intensity = 0.95
	advanced_view_080.weather.advance(1.0,false)
	advanced_view_080._update_environment_lighting(1.0,false)
	advanced_view_080.atmosphere_layer.wetness = 0.90
	advanced_view_080.atmosphere_layer.advance(3.0,advanced_view_080.player.position,false,0.95,Vector2.RIGHT,2,3,advanced_view_080.selected_fixtures)
	advanced_view_080.fx.smoke(advanced_view_080.player.position+Vector2(80,10),Vector2.RIGHT,2.0,70.0)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var advanced_frame_080 := root.get_texture().get_image()
	if advanced_frame_080.is_empty() or advanced_frame_080.save_png(out.path_join("advanced_environment_night.png"))!=OK:
		push_error("CAPTURE FAILED advanced environment")
		quit(1)
		return
	advanced_view_080.sound.stop_all()
	advanced_view_080.queue_free()
	await process_frame
	print("PASS 0.80 advanced rainy night environment capture")
	var polished_081 = load("res://scenes/campaign_2.tscn").instantiate()
	polished_081.environment_seed_override = 8000
	polished_081.environment_period_override = 2
	root.add_child(polished_081)
	polished_081.set_physics_process(false)
	var patches_081: Array = polished_081.atmosphere_layer.puddles
	if not patches_081.is_empty():
		polished_081.player.position = patches_081[0]["at"]
	polished_081.player.facing = Vector2.RIGHT
	polished_081.camera.reset_smoothing()
	polished_081.weather.target_intensity = 0.92
	polished_081.weather.advance(1.0,false)
	polished_081._update_environment_lighting(1.0,false)
	polished_081.atmosphere_layer.wetness = 1.0
	polished_081.atmosphere_layer.advance(2.0,polished_081.player.position,false,0.92,Vector2.RIGHT,2,3,polished_081.selected_fixtures)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var wet_frame_081 := root.get_texture().get_image()
	if wet_frame_081.is_empty() or wet_frame_081.save_png(out.path_join("environment_wet_materials.png"))!=OK:
		push_error("CAPTURE FAILED wet materials")
		quit(1)
		return
	polished_081.sound.stop_all()
	polished_081.queue_free()
	await process_frame
	print("PASS 0.81 wet surface lighting capture")
	var fire_view_082 = load("res://scenes/campaign_2.tscn").instantiate()
	fire_view_082.environment_seed_override = 8200
	fire_view_082.environment_period_override = 2
	root.add_child(fire_view_082)
	fire_view_082.set_physics_process(false)
	fire_view_082.player.position = fire_view_082.level.world_entry
	fire_view_082.camera.reset_smoothing()
	fire_view_082.fx.ignite(fire_view_082.player.position+Vector2(100,35),false)
	fire_view_082.fx.advance(0.25)
	fire_view_082._update_environment_lighting(1.0,false)
	fire_view_082._update_blast_lighting()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var frame_082 := root.get_texture().get_image()
	if frame_082.is_empty() or frame_082.save_png(out.path_join("environment_fire.png"))!=OK:
		push_error("CAPTURE FAILED fire lighting")
		quit(1)
		return
	fire_view_082.sound.stop_all()
	fire_view_082.queue_free()
	await process_frame
	print("PASS 0.82 fire environment capture")
	var loading_089 = preload("res://systems/scene_loader.gd").new()
	root.add_child(loading_089)
	loading_089.progress.value = 43.0
	loading_089.status.text = "CARREGANDO... 43%"
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var loading_frame_089 := root.get_texture().get_image()
	if loading_frame_089.is_empty() or loading_frame_089.save_png(out.path_join("branding_loading.png"))!=OK:
		push_error("CAPTURE FAILED loading interface")
		quit(1)
		return
	loading_089.queue_free()
	await process_frame
	print("PASS 0.89 loading interface capture")
	preload("res://systems/sound.gd").release_shared_clips()
	await create_timer(0.15).timeout
	quit(0)
