extends Node3D

const Generator = preload("res://systems/gates/gate_generator.gd")
const Visual = preload("res://systems/runner/actor_visual.gd")
const Suburb = preload("res://systems/environment/suburb.gd")
const CombatFX = preload("res://systems/runner/combat_fx.gd")
const Weapons = preload("res://systems/runner/weapon_profiles.gd")
const CombatHUD = preload("res://systems/runner/combat_hud.gd")
const CombatAudio = preload("res://systems/runner/combat_audio.gd")
const Preferences = preload("res://systems/preferences.gd")
const Career = preload("res://systems/career.gd")
const RunOverlay = preload("res://systems/runner/run_overlay.gd")
const ROAD_WIDTH := 9.0
const DURATION := 75.0
const SPEED := 5.6
const FIRST_GATE_TIME := 4.5
const GATE_INTERVAL := 11.0
const GATE_LOOKAHEAD := 60.0
const OBSTACLE_DELAY := 4.5
const CAMERA_HEIGHT := 16.5
const CAMERA_BACK := 6.0
const CAMERA_LOOKAHEAD := 5.6
const COLORS = [Color(0.18,0.56,0.32), Color(0.18,0.4,0.72), Color(0.72,0.45,0.15), Color(0.66,0.18,0.18)]
var generator = Generator.new()
var rng := RandomNumberGenerator.new()
var player: Node3D
var camera: Camera3D
var hud: CombatHUD
var notice: Label
var dash_button: Button
var groups: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var materials: Dictionary = {}
var elapsed := 0.0
var next_gate := FIRST_GATE_TIME * SPEED
var next_enemy := 1.5
var shot_timer := 0.0
var cooldown := 0.0
var dash_time := 0.0
var move_dir := 1.0
var target_x := 0.0
var touch_id := -1
var mouse_drag := false
var hp := 100.0
var damage := 20.0
var rate := 3.0
var reload_factor := 1.0
var damage_multiplier := 1.0
var rate_multiplier := 1.0
var reload_duration := 1.4
var weapon_range := 18.0
var weapon_lateral := 2.5
var muzzle_offset := -0.245
var dual_side := 1
var ammo := 12
var capacity := 12
var reload_left := 0.0
var weapon := "PISTOLA"
var kills := 0
var collected := 0
var finished := false
var flash_left := 0.0
var player_rig: Dictionary = {}
var obstacles: Array[Dictionary] = []
var hit_flash := 0.0
var combat_fx: CombatFX
var combat_audio: CombatAudio
var overlay: RunOverlay
var paused_run := false
var career_path := Career.FILE
var stage := 1
var run_duration := DURATION
var armor_factor := 1.0
var difficulty_profile: Dictionary = {}

func _ready() -> void:
	var career := Career.read(career_path)
	stage = clampi(int(get_tree().get_meta("colapso_stage",1)),1,int(career["unlocked_stage"]))
	difficulty_profile = Career.stage_profile(stage)
	run_duration = float(difficulty_profile["duration"])
	damage_multiplier = 1.0+0.05*int(career["upgrade_damage"])
	rate_multiplier = 1.0+0.04*int(career["upgrade_rate"])
	reload_factor = 1.0+0.06*int(career["upgrade_reload"])
	armor_factor = 1.0-0.04*int(career["upgrade_armor"])
	_refresh_weapon_stats()
	rng.randomize()
	generator.rng.seed = rng.randi()
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.56,0.60,0.60)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75,0.78,0.78)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.53,0.57,0.55)
	env.fog_density = 0.009
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-30,0)
	sun.light_energy = 1.15
	var preferences := Preferences.read()
	Preferences.apply_audio(float(preferences["volume"]))
	sun.shadow_enabled = bool(preferences["shadows"])
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	_build_track()
	combat_fx = CombatFX.new()
	combat_fx.name = "CombatFX"
	add_child(combat_fx)
	combat_audio = CombatAudio.new()
	add_child(combat_audio)
	player = Node3D.new()
	add_child(player)
	player_rig = Visual.build(player,false)
	camera = Camera3D.new()
	camera.fov = 64
	add_child(camera)
	camera.make_current()
	_build_hud()
	_build_obstacles()
	_camera_follow()
	_spawn_gate(next_gate)
	next_gate += GATE_INTERVAL * SPEED

func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.92
		materials[color] = material
	instance.material_override = materials[color]
	parent.add_child(instance)
	instance.position = at
	return instance

func _build_track() -> void:
	var suburb = Suburb.new()
	suburb.build(self,run_duration*SPEED+80.0,20261206+stage-1)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = CombatHUD.new()
	hud.stage = stage
	canvas.add_child(hud)
	notice = hud.notice
	dash_button = hud.dodge
	hud.dodge_requested.connect(_dash)
	hud.pause_requested.connect(_pause_run)
	overlay = RunOverlay.new()
	canvas.add_child(overlay)
	overlay.resume_requested.connect(_resume_run)
	overlay.retry_requested.connect(_retry_run)
	overlay.menu_requested.connect(_return_menu)
	_update_hud()

func _dash() -> void:
	if cooldown <= 0.0 and not finished and not paused_run:
		dash_time = 0.28
		cooldown = 2.6
		target_x = clampf(player.position.x + move_dir*2.0,-4.0,4.0)

func _pause_run() -> void:
	if finished or paused_run:
		return
	paused_run = true
	touch_id = -1
	mouse_drag = false
	target_x = player.position.x
	overlay.show_pause()
	get_tree().paused = true

func _resume_run() -> void:
	if not paused_run:
		return
	paused_run = false
	overlay.hide()
	get_tree().paused = false

func _retry_run() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _return_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _finish_run() -> void:
	if finished:
		return
	finished = true
	combat_audio.stop_run()
	notice.text = ""
	var won: bool = hp > 0.0 and elapsed >= run_duration
	var result: Dictionary = Career.record(won,kills,collected,minf(elapsed,run_duration),career_path,stage)
	overlay.show_results(won,kills,collected,minf(elapsed,run_duration),hp,result)

func _unhandled_input(event: InputEvent) -> void:
	if finished or paused_run:
		return
	if event.is_action_pressed("ui_cancel"):
		_pause_run()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			touch_id = event.index
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
	elif event is InputEventScreenDrag and event.index == touch_id:
		_move_target(event.relative.x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_drag = event.pressed
	elif event is InputEventMouseMotion and mouse_drag and touch_id == -1:
		_move_target(event.relative.x)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_dash()

func _move_target(dx: float) -> void:
	if absf(dx) > 0.01:
		move_dir = signf(dx)
	target_x = clampf(target_x + dx / maxf(get_viewport().get_visible_rect().size.x,1.0)*10.5,-4.0,4.0)

func _camera_follow() -> void:
	var center := Vector3(player.position.x * 0.10,0,player.position.z)
	camera.position = center + Vector3(0,CAMERA_HEIGHT,CAMERA_BACK)
	camera.look_at(center + Vector3(0,0,-CAMERA_LOOKAHEAD))

func _spawn_gate(distance: float) -> void:
	var gates: Array[Dictionary] = generator.generate(1,stage,elapsed/run_duration,ROAD_WIDTH,0.65)
	if gates.size() != 3:
		return
	var group := Node3D.new()
	add_child(group)
	group.position.z = -distance
	for gate in gates:
		var width: float = float(gate["width"])
		var x: float = float(gate["x"])
		var category: int = int(gate["category"])
		var color: Color = COLORS[category]
		_box(group,Vector3(x,0.035,0),Vector3(width,0.07,1.7),color.darkened(0.35))
		_box(group,Vector3(x,0.078,0.76),Vector3(width,0.025,0.10),color.lightened(0.35))
		for side in [-1,1]:
			_box(group,Vector3(x+float(side)*(width/2-0.055),1.15,0),Vector3(0.11,2.3,0.16),color)
		_box(group,Vector3(x,2.18,0),Vector3(width,0.85,0.18),color.darkened(0.25))
		_box(group,Vector3(x,2.62,0),Vector3(width,0.08,0.19),color.lightened(0.25))
		var label := Label3D.new()
		label.text = _gate_text(gate)
		label.font_size = 64
		var longest: float = 1.0
		for line in label.text.split("\n"):
			longest = maxf(longest,ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
		label.pixel_size = minf(0.016,(width-0.14)/longest)
		label.outline_size = 6
		label.no_depth_test = false
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		group.add_child(label)
		label.position = Vector3(x,2.35,0.43)
	groups.append({"node":group,"gates":gates,"distance":distance})

func _gate_text(gate: Dictionary) -> String:
	var category: int = int(gate["category"])
	var amount: int = int(gate["amount"])
	if category == 1:
		return str(gate["label"]).replace("SUBMETRALHADORA","SMG").replace("PISTOLA DUPLA","PISTOLA\nDUPLA")
	if category == 2:
		return "+%d%% %s\n-%d%% VIDA" % [amount, str(gate["label"]).split(" /")[0], int(gate["cost"])]
	return "%+d%%\n%s" % [amount,gate["label"]]

func _apply_gate(gate: Dictionary) -> void:
	var factor: float = 1.0 + float(gate["amount"])/100.0
	match str(gate["stat"]):
		"damage": damage_multiplier = clampf(damage_multiplier*factor,0.25,4.5)
		"rate": rate_multiplier = clampf(rate_multiplier*factor,0.35,3.0)
		"reload": reload_factor = clampf(reload_factor*factor,0.5,2.5)
		"heal": hp = minf(100,hp+float(gate["amount"]))
		"health": hp = maxf(0,hp*factor)
		"shotgun": _equip_weapon("ESCOPETA")
		"smg": _equip_weapon("SMG")
		"dual": _equip_weapon("PISTOLA DUPLA")
	_refresh_weapon_stats()
	if int(gate["cost"]) > 0:
		hp *= 1.0 - float(gate["cost"])/100.0
	collected += 1
	notice.text = _gate_text(gate)
	flash_left = 2.0

func _refresh_weapon_stats() -> void:
	var profile: Dictionary = Weapons.stats(weapon,damage_multiplier,rate_multiplier)
	damage = float(profile["damage"])
	rate = float(profile["rate"])

func _equip_weapon(kind: String) -> void:
	weapon = kind
	var profile: Dictionary = Weapons.get_profile(kind)
	capacity = int(profile["capacity"])
	ammo = capacity
	reload_left = 0.0
	reload_duration = float(profile["reload"])
	weapon_range = float(profile["range"])
	weapon_lateral = float(profile["lateral"])
	muzzle_offset = float(profile["muzzle"])
	_refresh_weapon_stats()
	Visual.weapon(player_rig["gun"],weapon)

func _spawn_enemy() -> void:
	var zombie := Node3D.new()
	add_child(zombie)
	zombie.position = Vector3(rng.randf_range(-3.8,3.8),0,player.position.z-36)
	var fast: bool = rng.randf() < float(difficulty_profile["fast_chance"])
	var rig: Dictionary = Visual.build(zombie,true,rng.randi_range(0,2))
	enemies.append({"node":zombie,"rig":rig,"phase":rng.randf_range(0,4),"hp":(32.0 if fast else 45.0)*float(difficulty_profile["enemy_health"]),"speed":2.5 if fast else 1.15})

func _build_obstacles() -> void:
	# One modest obstruction per interval, deliberately outside gate approach zones.
	var time: float = FIRST_GATE_TIME + OBSTACLE_DELAY
	while time < run_duration-4.0:
		var distance: float = time * SPEED
		time += GATE_INTERVAL
		var x: float = rng.randf_range(-2.8,2.8)
		var wreck := Node3D.new()
		add_child(wreck)
		wreck.position = Vector3(x,0,-distance)
		_box(wreck,Vector3(0,0.45,0),Vector3(1.7,0.9,0.75),Color(0.39,0.30,0.19))
		_box(wreck,Vector3(0,0.52,0.39),Vector3(1.72,0.13,0.04),Color(0.72,0.57,0.25))
		for side in [-1,1]:
			_box(wreck,Vector3(float(side)*0.68,0.08,0),Vector3(0.12,0.16,1.15),Color(0.20,0.21,0.18))
		obstacles.append({"node":wreck,"distance":distance,"x":x})


func _shoot() -> void:
	if ammo <= 0 or reload_left > 0:
		return
	var best := -1
	var best_distance: float = weapon_range
	for i in range(enemies.size()):
		var node: Node3D = enemies[i]["node"]
		var distance: float = player.position.distance_to(node.position)
		if node.position.z < player.position.z and absf(node.position.x-player.position.x) < weapon_lateral and distance < best_distance:
			best_distance = distance
			best = i
	if best < 0:
		return
	ammo -= 1
	hit_flash = 0.08
	var target: Node3D = enemies[best]["node"]
	var gun: Node3D = player_rig["gun"]
	var x_offset: float = -0.56 if weapon == "PISTOLA DUPLA" and dual_side < 0 else 0.0
	dual_side *= -1
	var origin: Vector3 = gun.to_global(Vector3(x_offset,0,muzzle_offset))
	var end: Vector3 = target.position + Vector3(0,1.1,0)
	combat_fx.shot(origin,end)
	combat_audio.shot(weapon)
	var tracer := _box(self,(origin+end)/2,Vector3(0.032,0.032,origin.distance_to(end)),Color(1,0.78,0.27))
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.look_at(end)
	get_tree().create_timer(0.06,false).timeout.connect(tracer.queue_free)
	enemies[best]["hp"] = float(enemies[best]["hp"])-damage
	var lethal: bool = float(enemies[best]["hp"]) <= 0
	var direction: Vector3 = (end-origin).normalized()
	combat_fx.impact(end,direction,lethal)
	if lethal:
		combat_fx.fall(target,direction)
		enemies.remove_at(best)
		kills += 1
	if ammo == 0:
		reload_left = reload_duration/reload_factor
		combat_audio.reload_weapon()

func _physics_process(delta: float) -> void:
	if paused_run:
		return
	if finished:
		combat_fx.advance(delta,player.position.z)
		return
	elapsed += delta
	cooldown = maxf(0,cooldown-delta)
	dash_time = maxf(0,dash_time-delta)
	var key_move: float = Input.get_axis("ui_left","ui_right")
	if key_move != 0.0:
		move_dir = signf(key_move)
		target_x = clampf(target_x+key_move*6.0*delta,-4.0,4.0)
	player.position.x = move_toward(player.position.x,target_x,(16.0 if dash_time>0 else 9.0)*delta)
	player.position.z -= SPEED*delta
	combat_fx.advance(delta,player.position.z)
	Visual.animate(player_rig,elapsed,false,SPEED,(target_x-player.position.x))
	hit_flash = maxf(0.0,hit_flash-delta)
	var gun: Node3D = player_rig["gun"]
	gun.position.z = -0.32 + (0.08 if hit_flash > 0.0 else 0.0)
	gun.rotation.x = -0.45 if reload_left > 0 else 0.0
	_camera_follow()
	for i in range(obstacles.size()-1,-1,-1):
		var obstacle: Dictionary = obstacles[i]
		if -player.position.z >= float(obstacle["distance"])-0.65:
			if absf(player.position.x-float(obstacle["x"])) < 1.18 and dash_time <= 0:
				hp = maxf(0,hp-14.0*armor_factor)
				notice.text = "COLISÃO −%d VIDA" % ceili(14.0*armor_factor)
				flash_left = 1.5
			obstacles.remove_at(i)
	if -player.position.z+GATE_LOOKAHEAD >= next_gate and next_gate < run_duration*SPEED-10:
		_spawn_gate(next_gate)
		next_gate += GATE_INTERVAL * SPEED
	for i in range(groups.size()-1,-1,-1):
		var group: Dictionary = groups[i]
		if -player.position.z >= float(group["distance"]):
			var gates: Array[Dictionary] = group["gates"]
			var selected: int = Generator.select(gates,player.position.x)
			if selected >= 0:
				_apply_gate(gates[selected])
			else:
				notice.text = "PLACA NÃO SELECIONADA"
				flash_left = 2.0
			group["node"].queue_free()
			groups.remove_at(i)
	if elapsed >= next_enemy and elapsed < run_duration-4 and enemies.size()<20:
		_spawn_enemy()
		next_enemy = elapsed + maxf(0.65,maxf(0.85,1.4-elapsed/135.0)*float(difficulty_profile["spawn_scale"]))
	for i in range(enemies.size()-1,-1,-1):
		var enemy: Node3D = enemies[i]["node"]
		enemy.position.z += float(enemies[i]["speed"])*delta
		enemy.position.x = move_toward(enemy.position.x,player.position.x,0.48*delta)
		Visual.animate(enemies[i]["rig"],elapsed+float(enemies[i]["phase"]),true,float(enemies[i]["speed"]))
		if enemy.position.distance_to(player.position)<0.8:
			if dash_time <= 0:
				hp = maxf(0,hp-12.0*armor_factor)
			enemy.queue_free()
			enemies.remove_at(i)
		elif enemy.position.z > player.position.z+8:
			enemy.queue_free()
			enemies.remove_at(i)
	var closest_enemy: float = INF
	for entry in enemies:
		var target: Node3D = entry["node"]
		closest_enemy = minf(closest_enemy,player.position.distance_to(target.position))
	combat_audio.advance(delta,SPEED,closest_enemy)
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0:
			ammo = capacity
	shot_timer -= delta
	if shot_timer <= 0:
		_shoot()
		shot_timer = 1.0/rate
	flash_left -= delta
	if flash_left <= 0:
		notice.text = ""
	if elapsed >= run_duration or hp <= 0:
		_finish_run()
	_update_hud()

func _update_hud() -> void:
	hud.update_state(hp,elapsed,run_duration,weapon,ammo,capacity,reload_left,reload_duration/reload_factor,kills,collected,cooldown,finished)
