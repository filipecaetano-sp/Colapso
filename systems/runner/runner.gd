extends Node3D

const Generator = preload("res://systems/gates/gate_generator.gd")
const Visual = preload("res://systems/runner/actor_visual.gd")
const Suburb = preload("res://systems/environment/suburb.gd")
const CombatFX = preload("res://systems/runner/combat_fx.gd")
const Weather = preload("res://systems/environment/weather.gd")
const Weapons = preload("res://systems/runner/weapon_profiles.gd")
const CombatHUD = preload("res://systems/runner/combat_hud.gd")
const CombatAudio = preload("res://systems/runner/combat_audio.gd")
const Preferences = preload("res://systems/preferences.gd")
const Career = preload("res://systems/career.gd")
const Campaign = preload("res://systems/campaign.gd")
const Arsenal = preload("res://systems/arsenal_catalog.gd")
const Mastery = preload("res://systems/mastery.gd")
const RunOverlay = preload("res://systems/runner/run_overlay.gd")
const EnemyProfiles = preload("res://systems/runner/enemy_profiles.gd")
const CashPickups = preload("res://systems/runner/cash_pickups.gd")
const LootPickups = preload("res://systems/runner/loot_pickups.gd")
const LootCatalog = preload("res://systems/loot_catalog.gd")
const ROAD_WIDTH := 9.0
const DURATION := 75.0
const SPEED := 5.6
const FOCUS_DURATION := 4.0
const FOCUS_COOLDOWN := 14.0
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
var weather: Weather
var combat_audio: CombatAudio
var overlay: RunOverlay
var paused_run := false
var career_path := Career.FILE
var stage := 1
var run_duration := DURATION
var armor_factor := 1.0
var difficulty_profile: Dictionary = {}
var horde_active := false
var boss_spawned := false
var boss_defeated := false
var boss_hp := 0.0
var boss_attack_timer := 3.0
var boss_attack_x := 0.0
var boss_warning := false
var boss_marker: MeshInstance3D
var focus_left := 0.0
var focus_cooldown := 0.0
var cash: CashPickups
var loot: LootPickups
var mastery_snapshot: Dictionary = {}
var mastery_earned: Dictionary = {}
var mastery_bonus: Dictionary = Mastery.bonuses(0)

func _ready() -> void:
	var career := Career.read(career_path)
	for kind in Arsenal.RECIPES:
		if Arsenal.owned(career,kind):
			mastery_snapshot[kind] = int(career[Mastery.key(kind)])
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
	env.background_color = Color(0.46,0.50,0.50)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.73,0.77,0.82)
	env.ambient_light_energy = 0.60
	env.fog_enabled = true
	env.fog_light_color = Color(0.48,0.52,0.51)
	env.fog_density = 0.012
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40,-35,0)
	sun.light_color = Color(1.0,0.94,0.83)
	sun.light_energy = 1.15
	var preferences := Preferences.read()
	Preferences.apply_audio(float(preferences["volume"]))
	sun.shadow_enabled = bool(preferences["shadows"])
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	weather = Weather.new()
	add_child(weather)
	weather.setup(env,sun,rng.randi())
	_build_track()
	combat_fx = CombatFX.new()
	combat_fx.name = "CombatFX"
	add_child(combat_fx)
	combat_audio = CombatAudio.new()
	add_child(combat_audio)
	player = Node3D.new()
	add_child(player)
	player_rig = Visual.build(player,false)
	_equip_weapon(Arsenal.selected(career))
	camera = Camera3D.new()
	camera.fov = 64
	add_child(camera)
	camera.make_current()
	_build_hud()
	_build_obstacles()
	cash = CashPickups.new()
	add_child(cash)
	cash.build(run_duration,SPEED,rng.randi())
	loot = LootPickups.new()
	add_child(loot)
	_update_hud()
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
	var spec: Dictionary = Campaign.map_spec(stage)
	suburb.build(self,run_duration*SPEED+80.0,int(spec["seed"])+Campaign.phase(stage)-1,str(spec["theme"]))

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
	hud.focus_requested.connect(_activate_focus)
	hud.reload_requested.connect(_start_reload)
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

func _activate_focus() -> void:
	if finished or paused_run or focus_cooldown > 0.0:
		return
	focus_left = FOCUS_DURATION
	focus_cooldown = FOCUS_COOLDOWN
	shot_timer = 0.0
	notice.text = "FOCO ATIVADO"
	flash_left = 1.5
	_update_hud()

func _start_reload() -> void:
	if finished or paused_run or reload_left > 0.0 or ammo >= capacity:
		return
	reload_left = reload_duration/(reload_factor*float(mastery_bonus["reload"]))
	combat_audio.reload_weapon()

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
	_clear_boss_warning()
	notice.text = ""
	var won: bool = hp > 0.0 and elapsed >= run_duration and (not Campaign.boss_stage(stage) or boss_defeated)
	var result: Dictionary = Career.record(won,kills,collected,minf(elapsed,run_duration),career_path,stage,cash.collected,loot.bag,mastery_earned)
	overlay.show_results(won,kills,collected,minf(elapsed,run_duration),hp,result)
	if hp > 0.0 and Campaign.boss_stage(stage) and not boss_defeated:
		overlay.heading.text = "EXTRAÇÃO BLOQUEADA"
		overlay.detail.text += "\nDerrote o Colosso antes do fim."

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
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: _dash()
			KEY_F: _activate_focus()
			KEY_R: _start_reload()

func _move_target(dx: float) -> void:
	if absf(dx) > 0.01:
		move_dir = signf(dx)
	target_x = clampf(target_x + dx / maxf(get_viewport().get_visible_rect().size.x,1.0)*10.5,-4.0,4.0)

func _camera_follow() -> void:
	var center := Vector3(player.position.x * 0.10,0,player.position.z)
	camera.position = center + Vector3(0,CAMERA_HEIGHT,CAMERA_BACK)
	camera.look_at(center + Vector3(0,0,-CAMERA_LOOKAHEAD))

func _spawn_gate(distance: float) -> void:
	var gates: Array[Dictionary] = generator.generate(Campaign.map_index(stage),Campaign.phase(stage),elapsed/run_duration,ROAD_WIDTH,0.65)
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
		return str(gate["label"]).replace("SUBMETRALHADORA","SMG").replace("PISTOLA DUPLA","PISTOLA\nDUPLA").replace("RIFLE DE PRECISÃO","RIFLE\nPRECISÃO")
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
		"rifle": _equip_weapon("FUZIL")
		"precision": _equip_weapon("RIFLE DE PRECISÃO")
	_refresh_weapon_stats()
	if int(gate["cost"]) > 0:
		hp *= 1.0 - float(gate["cost"])/100.0
	collected += 1
	notice.text = _gate_text(gate)
	flash_left = 2.0

func _refresh_weapon_stats() -> void:
	var profile: Dictionary = Weapons.stats(weapon,damage_multiplier*float(mastery_bonus["damage"]),rate_multiplier*float(mastery_bonus["rate"]))
	damage = float(profile["damage"])
	rate = float(profile["rate"])

func _equip_weapon(kind: String) -> void:
	weapon = kind
	mastery_bonus = Mastery.bonuses(int(mastery_snapshot.get(kind,0)))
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

func _spawn_enemy(kind: String = "") -> void:
	if enemies.size() >= EnemyProfiles.MAX_ENEMIES:
		return
	if kind.is_empty():
		kind = EnemyProfiles.choose(rng,stage,float(difficulty_profile["fast_chance"]))
	var profile: Dictionary = EnemyProfiles.profile(kind,float(difficulty_profile["enemy_health"]))
	var zombie := Node3D.new()
	add_child(zombie)
	zombie.position = Vector3(0.0 if kind == "boss" else rng.randf_range(-3.8,3.8),0,player.position.z-(16.0 if kind == "boss" else 36.0))
	zombie.scale = profile["size"]
	var rig: Dictionary = Visual.build_crawler(zombie) if kind == "crawler" else Visual.build(zombie,true,int(profile["variant"]))
	if kind in ["brute","boss","armored"]:
		var torso: Node3D = rig["torso"]
		Visual.part(torso,Vector3(0,0.29,0.22),Vector3(0.47,0.36,0.12),Color(0.19,0.21,0.19))
		if kind == "armored":
			Visual.part(torso,Vector3(0,0.28,-0.22),Vector3(0.48,0.35,0.12),Color(0.26,0.29,0.23))
		if kind == "boss" or kind == "armored":
			for side in [-1,1]:
				Visual.part(torso,Vector3(float(side)*0.30,0.39,0.01),Vector3(0.28,0.26,0.32),Color(0.32,0.25,0.18),true)
	var entry: Dictionary = profile.duplicate()
	entry.merge({"node":zombie,"rig":rig,"phase":rng.randf_range(0,4),"kind":kind})
	enemies.append(entry)
	if kind == "boss":
		boss_spawned = true
		boss_hp = float(entry["hp"])
		boss_attack_timer = 3.0
		notice.text = "COLOSSO — DERROTE PARA EXTRAIR"
		flash_left = 3.0

func _advance_boss(entry: Dictionary, delta: float) -> void:
	var node: Node3D = entry["node"]
	node.position.z = move_toward(node.position.z,player.position.z-8.0,(SPEED+3.0)*delta)
	node.position.x = move_toward(node.position.x,player.position.x,float(entry["lateral"])*delta)
	boss_attack_timer -= delta
	if not boss_warning and boss_attack_timer <= 1.2:
		boss_warning = true
		boss_attack_x = player.position.x
		boss_marker = _box(self,Vector3(boss_attack_x,0.05,player.position.z-2.0),Vector3(2.5,0.035,7.0),Color(0.65,0.13,0.09))
		boss_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		notice.text = "ATAQUE — DESVIE!"
		flash_left = 1.2
	if is_instance_valid(boss_marker):
		boss_marker.position.z = player.position.z-2.0
	if boss_attack_timer <= 0.0:
		if absf(player.position.x-boss_attack_x) < 1.25 and dash_time <= 0.0:
			hp = maxf(0,hp-float(entry["damage"])*armor_factor)
			combat_audio.collision()
		_clear_boss_warning()
		boss_attack_timer = 4.0

func _clear_boss_warning() -> void:
	boss_warning = false
	if is_instance_valid(boss_marker):
		boss_marker.queue_free()
	boss_marker = null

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
		if Campaign.map_index(stage) == 5:
			_box(wreck,Vector3(0,0.26,0),Vector3(1.72,0.52,0.90),Color(0.22,0.23,0.22))
			for side in [-1,1]:
				_box(wreck,Vector3(float(side)*0.55,0.62,0),Vector3(0.48,0.32,0.68),Color(0.37,0.34,0.28))
		elif Campaign.map_index(stage) == 4:
			_box(wreck,Vector3(0,0.35,0),Vector3(1.72,0.70,0.64),Color(0.46,0.45,0.41))
			for side in [-1,1]:
				_box(wreck,Vector3(float(side)*0.57,0.87,0),Vector3(0.09,0.36,0.10),Color(0.28,0.29,0.25))
			_box(wreck,Vector3(0,1.00,0),Vector3(1.64,0.12,0.13),Color(0.61,0.44,0.22))
		elif Campaign.map_index(stage) == 3:
			# Low overturned cargo stack, same collision envelope as other obstacles.
			_box(wreck,Vector3(0,0.16,0),Vector3(1.72,0.32,0.78),Color(0.30,0.26,0.20))
			for side in [-1,1]:
				_box(wreck,Vector3(float(side)*0.43,0.50,0),Vector3(0.78,0.36,0.72),Color(0.50,0.40,0.26))
			_box(wreck,Vector3(-0.35,0.80,0.04),Vector3(0.68,0.24,0.62),Color(0.39,0.30,0.20))
		elif Campaign.map_index(stage) == 2:
			_box(wreck,Vector3(0,0.35,0),Vector3(1.7,0.7,0.75),Color(0.48,0.47,0.42))
			_box(wreck,Vector3(0,0.78,0),Vector3(1.55,0.20,0.22),Color(0.35,0.26,0.19))
		else:
			_box(wreck,Vector3(0,0.45,0),Vector3(1.7,0.9,0.75),Color(0.39,0.30,0.19))
		_box(wreck,Vector3(0,0.52,0.39),Vector3(1.72,0.13,0.04),Color(0.72,0.57,0.25))
		for side in [-1,1]:
			_box(wreck,Vector3(float(side)*0.68,0.08,0),Vector3(0.12,0.16,1.15),Color(0.20,0.21,0.18))
		obstacles.append({"node":wreck,"distance":distance,"x":x})


func _shoot() -> void:
	if ammo <= 0 or reload_left > 0 or finished or paused_run:
		return
	var best := -1
	var best_distance: float = weapon_range
	var lateral_limit: float = weapon_lateral+(1.4 if focus_left > 0 else 0.0)
	for i in range(enemies.size()):
		var node: Node3D = enemies[i]["node"]
		var distance: float = player.position.distance_to(node.position)
		if node.position.z < player.position.z and absf(node.position.x-player.position.x) < lateral_limit and distance < best_distance:
			best_distance = distance
			best = i
	if best < 0:
		return
	ammo -= 1
	hit_flash = 0.08
	var primary: Dictionary = enemies[best]
	var target: Node3D = primary["node"]
	var gun: Node3D = player_rig["gun"]
	var x_offset: float = -0.56 if weapon == "PISTOLA DUPLA" and dual_side < 0 else 0.0
	dual_side *= -1
	var origin: Vector3 = gun.to_global(Vector3(x_offset,0,muzzle_offset))
	var end: Vector3 = target.position + Vector3(0,float(primary["aim"]),0)
	var secondary: Array[Dictionary] = []
	if weapon == "ESCOPETA":
		for entry in enemies:
			var other: Node3D = entry["node"]
			if other != target and other.position.z < player.position.z and player.position.distance_to(other.position) <= weapon_range and other.position.distance_to(target.position) <= 2.6:
				secondary.append(entry)
		secondary.sort_custom(func(left: Dictionary,right: Dictionary): return left["node"].position.distance_squared_to(target.position) < right["node"].position.distance_squared_to(target.position))
	elif weapon == "RIFLE DE PRECISÃO":
		# Arcade lane-based bonus: one more enemy behind the primary, never an unlimited chain.
		for entry in enemies:
			var other: Node3D = entry["node"]
			if other != target and other.position.z < target.position.z and absf(other.position.x-target.position.x) < 0.65 and player.position.distance_to(other.position) <= weapon_range:
				secondary.append(entry)
		secondary.sort_custom(func(left: Dictionary,right: Dictionary): return left["node"].position.z > right["node"].position.z)
	combat_fx.shot(origin,end)
	combat_audio.shot(weapon)
	var primary_damage: float = damage
	if weapon == "FUZIL" and str(primary["kind"]) in ["brute","boss"]:
		primary_damage *= 1.20
	_damage_enemy(primary,origin,primary_damage)
	var limit: int = 1 if weapon == "RIFLE DE PRECISÃO" else 2
	for i in range(mini(limit,secondary.size())):
		_damage_enemy(secondary[i],origin,damage*(0.60 if weapon == "RIFLE DE PRECISÃO" else 0.45))
	if ammo == 0:
		_start_reload()

func _damage_enemy(entry: Dictionary, origin: Vector3, amount: float) -> void:
	var index: int = enemies.find(entry)
	if index < 0:
		return
	var target: Node3D = entry["node"]
	var end: Vector3 = target.position + Vector3(0,float(entry["aim"]),0)
	var tracer := _box(self,(origin+end)/2,Vector3(0.032,0.032,maxf(origin.distance_to(end),0.01)),Color(1,0.78,0.27))
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if origin.distance_squared_to(end) > 0.0001:
		tracer.look_at(end)
	get_tree().create_timer(0.06,false).timeout.connect(tracer.queue_free)
	entry["hp"] = float(entry["hp"])-amount
	var lethal: bool = float(entry["hp"]) <= 0
	if entry["kind"] == "boss":
		boss_hp = maxf(0,float(entry["hp"]))
		if lethal:
			boss_defeated = true
			_clear_boss_warning()
			notice.text = "COLOSSO ELIMINADO"
			flash_left = 3.0
	var direction: Vector3 = (end-origin).normalized()
	combat_fx.impact(end,direction,lethal)
	combat_audio.hit(player.position.distance_to(target.position))
	if lethal:
		loot.roll_drop(str(entry["kind"]),stage,target.position)
		combat_fx.fall(target,direction,entry["rig"],str(entry["kind"]))
		enemies.remove_at(index)
		kills += 1
		if mastery_snapshot.has(weapon):
			mastery_earned[weapon] = mini(Mastery.threshold(Mastery.MAX_LEVEL)-int(mastery_snapshot[weapon]),int(mastery_earned.get(weapon,0))+Mastery.experience(str(entry["kind"])))

func _physics_process(delta: float) -> void:
	if paused_run:
		return
	if finished:
		combat_fx.advance(delta,player.position.z)
		return
	elapsed += delta
	focus_left = maxf(0.0,focus_left-delta)
	focus_cooldown = maxf(0.0,focus_cooldown-delta)
	cooldown = maxf(0,cooldown-delta)
	dash_time = maxf(0,dash_time-delta)
	var key_move: float = Input.get_axis("ui_left","ui_right")
	if key_move != 0.0:
		move_dir = signf(key_move)
		target_x = clampf(target_x+key_move*6.0*delta,-4.0,4.0)
	var previous_position: Vector3 = player.position
	player.position.x = move_toward(player.position.x,target_x,(16.0 if dash_time>0 else 9.0)*delta)
	player.position.z -= SPEED*delta
	if cash.advance(previous_position,player.position,elapsed) > 0:
		combat_audio.pickup()
	if loot.advance(previous_position,player.position,elapsed) > 0:
		combat_audio.pickup()
		hud.show_loot(loot.recent)
	hud.advance_loot(delta)
	weather.advance(delta,player.position)
	combat_audio.mix_weather(delta,weather.mode,weather.intensity)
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
				combat_audio.collision()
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
	var horde_now: bool = EnemyProfiles.is_horde(elapsed,run_duration)
	if horde_now and not horde_active:
		notice.text = "HORDA SE APROXIMANDO"
		flash_left = 2.0
	horde_active = horde_now
	if Campaign.boss_stage(stage) and not boss_spawned and elapsed >= run_duration-24.0:
		_spawn_enemy("boss")
	if elapsed >= next_enemy and elapsed < run_duration-4 and enemies.size() < EnemyProfiles.MAX_ENEMIES-(1 if Campaign.boss_stage(stage) and not boss_spawned else 0):
		_spawn_enemy()
		var interval: float = maxf(0.65,maxf(0.85,1.4-elapsed/135.0)*float(difficulty_profile["spawn_scale"]))
		next_enemy = elapsed + interval*(0.65 if horde_active else 1.0)
	for i in range(enemies.size()-1,-1,-1):
		var entry: Dictionary = enemies[i]
		var enemy: Node3D = entry["node"]
		if entry["kind"] == "boss":
			_advance_boss(entry,delta)
		else:
			enemy.position.z += float(entry["speed"])*delta
			enemy.position.x = move_toward(enemy.position.x,player.position.x,float(entry["lateral"])*delta)
		if entry["kind"] == "crawler":
			Visual.animate_crawler(entry["rig"],elapsed+float(entry["phase"]))
		else:
			Visual.animate(entry["rig"],elapsed+float(entry["phase"]),true,float(entry["speed"]))
		if entry["kind"] != "boss" and enemy.position.distance_to(player.position)<float(entry["radius"]):
			if dash_time <= 0:
				hp = maxf(0,hp-float(entry["damage"])*armor_factor)
				combat_audio.collision()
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
		shot_timer = 1.0/(rate*(1.45 if focus_left > 0.0 else 1.0))
	flash_left -= delta
	if flash_left <= 0:
		notice.text = ""
	if elapsed >= run_duration or hp <= 0:
		_finish_run()
	_update_hud()

func _update_hud() -> void:
	hud.update_state(hp,elapsed,run_duration,weapon,ammo,capacity,reload_left,reload_duration/(reload_factor*float(mastery_bonus["reload"])),kills,collected,cooldown,finished)
	hud.update_mastery(Mastery.level(int(mastery_snapshot.get(weapon,0))),mastery_snapshot.has(weapon))
	hud.update_boss(boss_spawned and not boss_defeated and not finished,boss_hp)
	hud.update_actions(focus_left,focus_cooldown,ammo < capacity and reload_left <= 0.0,finished)
	if cash != null:
		hud.update_cash(cash.collected)
	if loot != null:
		hud.update_loot(LootCatalog.total(loot.bag))
