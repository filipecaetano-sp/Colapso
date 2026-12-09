extends Node2D
const Operation = preload("res://systems/operation.gd")
const Campaign = preload("res://systems/campaign.gd")
const FieldObjectives = preload("res://systems/field_objectives.gd")
const FieldContracts = preload("res://systems/field_contracts.gd")
var field_contracts
var field_objectives = null
const Balance = preload("res://systems/balance.gd")
const Loot = preload("res://systems/loot.gd")
const RunRules = preload("res://systems/run_rules.gd")
var permanent_drops: Array[Dictionary] = []
var knife_left := 0.0
var knife_flash := 0.0
var knife_angle := 0.0
var knife_button: Button
var encounter_boss_role := ""
const BOX_ART = preload("res://assets/art/recovery_box.svg")
var loot_rng := RandomNumberGenerator.new()
var cash_rng := RandomNumberGenerator.new()
const CASH_BUNDLE_ART = preload("res://assets/art/cash_bundle.svg")

func _roll_cash_drop(at: Vector2,kind: String) -> void:
	# Reserve a slot for boss rewards. Never discard existing cash to make
	# room; if the cap is reached by bosses, consolidate the nearest bundle.
	var limit := RunRules.CASH_MAX_GROUND
	if kind!="boss" and drops.size()>=limit-1:
		return
	var amount: int = RunRules.cash_drop_amount(kind,cash_rng.randf())
	if amount<=0:
		return
	if drops.size()>=limit:
		var nearest := 0
		var best := INF
		for i in range(drops.size()):
			var point: Vector2 = drops[i]["at"]
			var distance := point.distance_squared_to(at)
			if distance<best:
				best = distance
				nearest = i
		drops[nearest]["amount"] = int(drops[nearest]["amount"])+amount
		drops[nearest]["at"] = at
	else:
		drops.append({"at":at,"amount":amount})
	queue_redraw()
var box_drops: Array[Dictionary] = []
var collected_boxes: Array[int] = []
var operator_level := 1
const UI = preload("res://systems/ui_theme.gd")
const ModernAtlas = preload("res://systems/ui_atlas.gd")
const Feedback = preload("res://systems/combat_feedback.gd")
var feedback_layer
var objective_panel: PanelContainer
var action_bar: HBoxContainer
var player_panel: PanelContainer
var weapon_panel: PanelContainer
var gear_panel: PanelContainer
var weapon_icon: TextureRect
var displayed_weapon := -1
@export var campaign_stage := -1
const Boss = preload("res://systems/boss.gd")
var active_boss
var boss_defeated := 0
var survival_bosses := 0
var boss_panel: VBoxContainer
var boss_title: Label
var boss_health: ProgressBar
const Horde = preload("res://systems/horde.gd")
var horde := Horde.new()
var next_horde_slot := 0
var ambient_spawned := 0
var boss_reinforcement_phase := 1
var boss_reinforcement_pending := 0
var boss_reinforcement_spawned := 0
var boss_reinforcement_timer := 0.0
var operation
var dry_fire_left := 0.0
const Weather = preload("res://systems/weather.gd")
const EnvironmentSystem = preload("res://systems/environment.gd")
const Atmosphere = preload("res://systems/atmosphere.gd")
const BEAM_TEXTURE = preload("res://assets/art/environment_beam.svg")
var atmosphere_layer
var runtime_visual_tier := 3
var performance_clock := 0.0
var performance_frames := 0
var performance_seconds := 0.0
var performance_good_windows := 0
var performance_bad_windows := 0
var performance_fps := 60.0
var render_view := Rect2()
var render_bounds_enabled := false
var render_refresh_left := 0.0
var mobile_viewport_active := false
var previous_scale_mode := Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
var previous_scale_size := Vector2i.ZERO
var perf_draw_calls := 0
var perf_objects := 0
var perf_video_memory := 0.0
const PerfStats = preload("res://systems/performance_stats.gd")
var perf_frame_samples := PackedFloat64Array()
var perf_gpu_samples := PackedFloat64Array()
var perf_render_cpu_samples := PackedFloat64Array()
var perf_render_timing_active := false
var perf_last_usec: int = 0
var perf_overlay: Label
var perf_overlay_layer: CanvasLayer
var perf_profile_enabled := false
var perf_reports: Array[Dictionary] = []
var perf_scenario := "normal"
const PERF_SCENARIOS := ["normal","sem_luzes_dinamicas","sem_sombras","sem_materiais_normais","sem_clima_visual","atlas_integral_referencia","sprites_integrais_referencia","decals_sem_cache_referencia","ambiente_global_referencia","luzes_salas_referencia","luminarias_sem_cache_referencia","luzes_fixas_referencia"]
const PerfActorArt = preload("res://systems/actor_art.gd")
const SpatialAmbient = preload("res://systems/spatial_ambient.gd")
var spatial_ambient
var spatial_ambient_reference := false
var room_light_reference := false
var fixture_visibility_rays := 0
var fixed_lighting_reference := false
var fixed_lighting_map := false

func _set_spatial_ambient_reference(enabled: bool) -> void:
	spatial_ambient_reference = enabled
	if not is_instance_valid(spatial_ambient):
		return
	var shared: ShaderMaterial = null if enabled else spatial_ambient.material
	for item in [level,level.ground_layer,fx,player.art,projectiles,atmosphere_layer,environment_system,devices,field_objectives,operation,vip]:
		if is_instance_valid(item) and item is CanvasItem:
			item.material = shared
	for enemy in enemies:
		if is_instance_valid(enemy) and is_instance_valid(enemy.art):
			enemy.art.material = shared
	for entry in corpses:
		var body = entry["node"]
		if is_instance_valid(body) and is_instance_valid(body.art):
			body.art.material = shared

func _perf_reset_window() -> void:
	perf_last_usec = 0
	perf_frame_samples.clear()
	perf_gpu_samples.clear()
	perf_render_cpu_samples.clear()
	performance_clock = 0.0
	performance_seconds = 0.0
	performance_frames = 0

func _perf_apply_scenario(index: int) -> void:
	if not perf_profile_enabled or state!="paused":
		return
	perf_scenario = str(PERF_SCENARIOS[clampi(index,0,PERF_SCENARIOS.size()-1)])
	var lights_on := perf_scenario!="sem_luzes_dinamicas"
	for light in fixture_light_pool+blast_lights+[lamp,glow]:
		light.enabled = lights_on
	set_dynamic_shadows(runtime_visual_tier>=2 and perf_scenario!="sem_sombras" and lights_on)
	level.set_runtime_materials(runtime_visual_tier>=2 and perf_scenario!="sem_materiais_normais")
	level.set_room_art_reference(perf_scenario=="atlas_integral_referencia")
	PerfActorArt.directional_full_reference = perf_scenario=="sprites_integrais_referencia"
	fx.set_decal_reference(perf_scenario=="decals_sem_cache_referencia")
	_set_spatial_ambient_reference(perf_scenario=="ambiente_global_referencia")
	room_light_reference = perf_scenario=="luzes_salas_referencia"
	fixed_lighting_reference = perf_scenario=="luzes_fixas_referencia"
	environment_system.set_fixed_decoration_reference(perf_scenario=="luminarias_sem_cache_referencia")
	lighting_refresh_left = 0.0
	atmosphere_layer.diagnostic_plain_puddles = perf_scenario=="sem_materiais_normais"
	atmosphere_layer.visible = perf_scenario!="sem_clima_visual"
	weather.visible = perf_scenario!="sem_clima_visual"
	_perf_reset_window()
	if is_instance_valid(perf_overlay):
		perf_overlay.text = "PERF: "+perf_scenario+" | coletando amostras"

func _perf_enrich(report: Dictionary) -> void:
	var lights := 0
	var shadows := 0
	for light in fixture_light_pool+blast_lights+[lamp,glow]:
		if is_instance_valid(light) and light.enabled and light.visible:
			lights += 1
			if light.shadow_enabled:
				shadows += 1
	var pixels := get_viewport().get_texture().get_size()
	var window_pixels := DisplayServer.window_get_size()
	report.merge({"version":ProjectSettings.get_setting("application/config/version"),"scenario":perf_scenario,"mission":mission_mode,"chapter":campaign_stage,"period":environment_system.period,"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"os":OS.get_name(),"os_version":OS.get_version(),"viewport_texture_size":[pixels.x,pixels.y],"window_size":[window_pixels.x,window_pixels.y],"refresh_hz":DisplayServer.screen_get_refresh_rate(),"fps_current":Engine.get_frames_per_second(),"corpses":corpses.size(),"lights":lights,"shadow_lights":shadows,"occluders":level.active_occluders,"fx_particles":fx.particles.size(),"room_atlas_submitted_world_area":level.room_art_draw_area,"room_atlas_draw_regions":level.room_art_draw_regions,"room_atlas_full_reference":level.room_art_full_reference,"directional_full_reference":PerfActorArt.directional_full_reference,"directional_bounds_families":PerfActorArt.directional_bounds.size(),"fx_decal_rebuilds":fx.decal_draw_rebuilds,"fx_dynamic_rebuilds":fx.dynamic_draw_rebuilds,"blood_stains":fx.stains.size(),"scorch_marks":fx.scorch.size(),"casings":fx.casings.size(),"settled_fragments":fx.settled_fragments.size(),"impact_marks":fx.impact_marks.size(),"smoke_clouds":fx.smoke_clouds.size(),"decals_reference":fx.decal_reference,"spatial_ambient":not spatial_ambient_reference,"ambient_mask_size":[spatial_ambient.mask_image.get_width(),spatial_ambient.mask_image.get_height()],"ambient_uniform_updates":spatial_ambient.uniform_updates,"fixed_lighting":spatial_ambient.fixed_active,"fixed_light_sources":spatial_ambient.fixed_ids.size(),"fixed_light_build_usec":spatial_ambient.fixed_build_usec,"room_light_reference":room_light_reference,"room_light_cached_textures":environment_system.room_light_textures.size(),"room_light_build_usec":environment_system.room_light_build_usec,"room_light_unique_textures":environment_system.room_light_unique_textures,"room_light_shared_hits":environment_system.room_light_shared_hits,"fixture_visibility_rays":fixture_visibility_rays,"fixture_decoration_rebuilds":environment_system.fixture_decoration_rebuilds,"electrical_rebuilds":environment_system.electrical_rebuilds})

func _perf_export(status: Label) -> void:
	var report := {"schema":2,"note":"Frame intervals are process timestamps. Optional viewport GPU/CPU timers are distinct engine render measurements; unavailable is null, never zero. Engine memory counters may be unavailable. Short windows limit 0.1% low reliability.","windows":perf_reports}
	var payload := JSON.stringify(report,"  ")
	var file := FileAccess.open("user://colapso_performance.json",FileAccess.WRITE)
	var saved := file!=null
	if saved:
		file.store_string(payload)
		file.close()
	DisplayServer.clipboard_set(payload)
	status.text = ("JSON salvo e enviado à área de transferência. " if saved else "Falha ao salvar; enviado à área de transferência. ")+str(perf_reports.size())+" janelas. Cole em uma mensagem."

func _perf_dialog() -> void:
	if not perf_profile_enabled or state!="paused":
		return
	var dialog := AcceptDialog.new()
	dialog.title = "Diagnóstico de desempenho"
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(540,220)
	content.add_theme_constant_override("separation",10)
	dialog.add_child(content)
	var info := Label.new()
	info.text = "Isolamento apenas para diagnóstico. Selecione e continue a partida por pelo menos 12 s. Volte a Normal após o teste."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(info)
	var scenarios := OptionButton.new()
	for title_text in ["Normal (qualidade selecionada)","Sem luzes dinâmicas","Sem sombras dinâmicas","Sem materiais normal/especular","Sem clima visual","Atlas integral (referência A/B)","Sprites integrais (referência A/B)","Marcas sem cache (referência A/B)","Ambiente global (referência A/B)","Luzes de salas originais (A/B)","Luminárias sem cache (A/B)","Luzes fixas originais (A/B)"]:
		scenarios.add_item(title_text)
	scenarios.select(maxi(0,PERF_SCENARIOS.find(perf_scenario)))
	content.add_child(scenarios)
	scenarios.item_selected.connect(_perf_apply_scenario)
	var export_button := Button.new()
	export_button.text = "EXPORTAR / COPIAR JSON"
	export_button.custom_minimum_size.y = 48
	content.add_child(export_button)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "%d janelas completas nesta missão." % perf_reports.size()
	content.add_child(status)
	export_button.pressed.connect(_perf_export.bind(status))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(620,320))

func _toggle_perf_overlay() -> void:
	if perf_profile_enabled and perf_scenario!="normal":
		return
	perf_profile_enabled = not perf_profile_enabled
	perf_render_timing_active = perf_profile_enabled and DisplayServer.get_name()!="headless"
	if DisplayServer.get_name()!="headless":
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),perf_render_timing_active)
	_perf_reset_window()
	if not perf_profile_enabled:
		if is_instance_valid(perf_overlay_layer):
			perf_overlay_layer.queue_free()
		perf_overlay = null
		perf_overlay_layer = null
		return
	perf_overlay_layer = CanvasLayer.new()
	perf_overlay_layer.layer = 100
	add_child(perf_overlay_layer)
	perf_overlay = Label.new()
	perf_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perf_overlay.position = Vector2(240,60)
	perf_overlay.add_theme_font_size_override("font_size",15)
	perf_overlay.add_theme_color_override("font_shadow_color",Color.BLACK)
	perf_overlay.add_theme_constant_override("shadow_offset_x",2)
	perf_overlay.add_theme_constant_override("shadow_offset_y",2)
	perf_overlay.text = "PERF: coletando amostras"
	perf_overlay_layer.add_child(perf_overlay)

static func should_use_mobile_viewport(native_size: Vector2i,base_size: Vector2i) -> bool:
	return native_size.x>0 and native_size.y>0 and base_size.x>0 and base_size.y>0 and float(native_size.x)*float(native_size.y)>1.5*float(base_size.x)*float(base_size.y)

func _configure_mobile_viewport(_force_reduction: bool=false) -> void:
	if not OS.has_feature("mobile"):
		return
	var window := get_tree().root
	var base_size := window.content_scale_size
	var native_size := DisplayServer.window_get_size()
	if graphics_tier==3:
		return
	if not should_use_mobile_viewport(native_size,base_size):
		return
	if window.content_scale_mode!=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		return
	previous_scale_mode = window.content_scale_mode
	previous_scale_size = base_size
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	mobile_viewport_active = true

func _exit_tree() -> void:
	if perf_render_timing_active and is_instance_valid(get_viewport()):
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),false)
	PerfActorArt.directional_full_reference = false
	if mobile_viewport_active and is_instance_valid(get_window()):
		var window := get_window()
		window.content_scale_mode = previous_scale_mode
		window.content_scale_size = previous_scale_size
		mobile_viewport_active = false

func _refresh_render_window() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(level):
		return
	var dimensions: Vector2 = get_viewport_rect().size/camera.zoom
	render_view = Rect2(camera.get_screen_center_position()-dimensions*0.5,dimensions)
	render_bounds_enabled = true
	level.set_render_window(render_view)
	fx.set_render_window(render_view)
	if is_instance_valid(environment_system):
		environment_system.set_render_window(render_view)
	var actor_view := render_view.grow(300.0)
	for enemy in enemies:
		if is_instance_valid(enemy) and is_instance_valid(enemy.art):
			enemy.art.set_render_culled(not actor_view.has_point(enemy.global_position))
	for entry in corpses:
		var body = entry["node"]
		if is_instance_valid(body) and is_instance_valid(body.art):
			body.art.set_render_culled(not actor_view.has_point(body.global_position))

func light_intersects_view(at: Vector2,texture: Texture2D,scale_value: float) -> bool:
	if not render_bounds_enabled:
		return true
	var half := texture.get_size()*scale_value*0.5
	return render_view.grow(96.0).intersects(Rect2(at-half,half*2.0),true)
var environment_system = null
var environment_seed_override := -1
var environment_period_override := -1
var weather
var groan_timer := 1.0
const Devices = preload("res://systems/objective_devices.gd")
var devices
const VIP = preload("res://systems/vip.gd")
const Director = preload("res://systems/survival_director.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Challenges = preload("res://systems/challenges.gd")
const Daily = preload("res://systems/daily_challenge.gd")
const SpecialEncounter = preload("res://systems/special_encounter.gd")
var special_encounter: Node2D
@export var daily_challenge := false
var daily_day := -1
@export var challenge_id := ""
var difficulty_id := "normal"
@export var mission_mode := "extraction"
var vip
var director
var interact_button: Button
var earned_tokens := 0
var revive_used := false
var decline_revive: Button
const Level = preload("res://systems/level.gd")
const Player = preload("res://systems/player.gd")
const Enemy = preload("res://systems/enemy.gd")
const Weapons = preload("res://systems/weapons.gd")
const TacticalMap = preload("res://systems/tactical_map.gd")
const Controls = preload("res://systems/controls.gd")
const TouchAction = preload("res://systems/hud_touch_button.gd")
const COMBAT_ZOOM := 0.84
const WEAPON_FRAME = preload("res://assets/art/hud/weapon_frame.svg")
const STATUS_FRAME = preload("res://assets/art/hud/status_frame.svg")
const HEALTH_ICON = preload("res://assets/art/hud/health.svg")
const VEST_ICON = preload("res://assets/art/hud/vest.svg")
const CASH_ICON = preload("res://assets/art/hud/cash.svg")
const CRATE_ICON = preload("res://assets/art/hud/crate.svg")
const GRENADE_PRICE := 60
var hud_vest: Label
var ammo_buy_button: Button
var grenade_buy_button: Button
var ammo_buy_label: Label
var grenade_buy_label: Label
var run_rare_count := 0
var boss_cache_count := 0
var premium_buy_button: Button
var premium_buy_label: Label
var crate_summary_button: Button
var premium_rounds: Dictionary = {}
var hud_slots: Control
var previous_weapon_button: Button
var next_weapon_button: Button
const HUDSlots = preload("res://systems/hud_slots.gd")
const PREMIUM_MULTIPLIER := 1.30
var hud_cash: Label
var hud_boxes: Label
var hud_time: Label
var hud_actions: Array[Button] = []
var run_cache_count := 0
const Projectiles = preload("res://systems/projectiles.gd")
const FX = preload("res://systems/fx.gd")
const TacticalGear = preload("res://systems/tactical_gear.gd")
var tactical_gear
var grenade_select_button: Button
var turret_button: Button
const Sound = preload("res://systems/sound.gd")
const Profile = preload("res://systems/profile.gd")
const Graphics = preload("res://systems/graphics.gd")
var graphics_tier := 3
const Classes = preload("res://systems/classes.gd")
const Abilities = preload("res://systems/class_abilities.gd")
const Masteries = preload("res://systems/masteries.gd")
var pending_grenade_blasts: Array[Vector2] = []
var secondary_buttons: Dictionary = {}
var energy_bar: ProgressBar
var energy_label: Label
const LIGHT_TEXTURE = preload("res://assets/art/light.svg")
const QUOTAS := [24,36,48]
const MAX_ENEMIES := Horde.MAX_ACTIVE
var spawn_sector_cursor := 0
var level
var player
var controls
var camera: Camera2D
var fx
var projectiles
var camera_lead := Vector2.ZERO
var sound
var enemies: Array = []
var drops: Array[Dictionary] = []
var sector := 0
var sector_spawned := 0
var sector_kills := 0
var sector_clear := false
var kills := 0
var cash := 0
var spawn_timer := 0.6
var elapsed := 0.0
var state := "active"
var profile_path := Profile.PATH
var rng := RandomNumberGenerator.new()
var stats: Label
var objective: Label
var ammo_text: Label
var weapon_label: Label
var reload_bar: ProgressBar
var tactical_map
var reload_button: Button
var health_label: Label
var health_bar: ProgressBar
var overlay: ColorRect
var result_text: Label
var action: Button
var grenade_button: Button
var ability_button: Button
var desktop_aim := false
var corpses: Array[Dictionary] = []
var pending_blasts: Array[Vector2] = []
var player_projectiles: Array[Dictionary] = []
const MAX_PLAYER_PROJECTILES := 8
var glow: PointLight2D
var flash_left := 0.0
var recovered: Array[String] = []
var recovered_weapons: Array[Dictionary] = []
var gear_notice := ""
var gear_notice_left := 0.0
var gear_label: Label
var ambient_light: CanvasModulate
var lamp: PointLight2D
var scene_lights: Array[PointLight2D] = []
var light_clock := 0.0
const NEUTRAL_LIGHT = preload("res://assets/art/neutral_light.svg")
var shadow_quality_enabled := true
var local_shadow_index := -1
var lighting_refresh_left := 0.0
var extra_scene_lights: Array[PointLight2D] = []
var fixture_light_pool: Array[PointLight2D] = []
var blast_lights: Array[PointLight2D] = []
var selected_fixtures: Array[Dictionary] = []
var fixture_visibility: Dictionary = {}

func _configure_soft_shadows(light: PointLight2D) -> void:
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5 if graphics_tier==3 else Light2D.SHADOW_FILTER_NONE
	light.shadow_filter_smooth = 1.2
	light.shadow_color = Color(0.10,0.13,0.15,0.40)
	light.shadow_item_cull_mask = 1

func set_dynamic_shadows(enabled: bool) -> void:
	shadow_quality_enabled = enabled
	if is_instance_valid(lamp):
		lamp.shadow_enabled = enabled
	for light in scene_lights+extra_scene_lights:
		light.shadow_enabled = false
	local_shadow_index = -1
	lighting_refresh_left = 0.0
	if is_instance_valid(level) and is_instance_valid(player):
		level.refresh_shadow_occluders(player.position,true,runtime_visual_tier if enabled else 0)
var hud_clock := 0.0
func _ready() -> void:
	PerfActorArt.directional_full_reference = false
	rng.randomize()
	loot_rng.randomize()
	cash_rng.randomize()
	var career := Profile.read(profile_path)
	difficulty_id = Difficulty.valid(career.get("difficulty_id","normal"))
	daily_day = Daily.today() if daily_challenge and mission_mode=="endless" else -1
	challenge_id = Daily.contract(daily_day) if daily_day>=0 else (Challenges.valid(challenge_id) if mission_mode=="endless" else "")
	graphics_tier = Graphics.read(profile_path)
	_configure_mobile_viewport()
	runtime_visual_tier = graphics_tier
	shadow_quality_enabled = graphics_tier>=2
	level = Level.new()
	level.graphics_tier = graphics_tier
	level.authored_operation = mission_mode=="operation"
	level.campaign_stage = campaign_stage
	level.open_campaign = Campaign.is_open(campaign_stage)
	level.exterior_expansion = level.open_campaign
	level.z_index = -2
	add_child(level)
	devices = Devices.new()
	devices.mode = "extraction" if level.open_campaign else mission_mode
	devices.z_index = -1
	add_child(devices)
	if level.open_campaign:
		field_objectives = FieldObjectives.new()
		field_objectives.z_index = -1
		field_objectives.difficulty_id = difficulty_id
		field_objectives.configure(level,campaign_stage)
		add_child(field_objectives)
		field_contracts = FieldContracts.new()
		field_contracts.z_index = -1
		field_contracts.configure(level,level.layout_seed+983,campaign_stage)
		add_child(field_contracts)
	if mission_mode=="operation":
		operation = Operation.new()
		operation.z_index = -1
		add_child(operation)
	if mission_mode=="endless":
		director = Director.new()
		director.difficulty_id = difficulty_id
		director.challenge_id = challenge_id
		director.daily_day = daily_day
		for i in range(2):
			level.open_door(i)
	fx = FX.new()
	add_child(fx)
	tactical_gear = TacticalGear.new()
	tactical_gear.mission = self
	tactical_gear.z_index = 1
	add_child(tactical_gear)
	projectiles = Projectiles.new()
	projectiles.z_index = 3
	add_child(projectiles)
	player = Player.new()
	player.position = level.world_entry if level.open_campaign else Vector2(115,640)
	add_child(player)
	player.z_index = 2
	if challenge_id in Challenges.SPECIAL_IDS and (float(Challenges.value(challenge_id,"hold",0.0))>0.0 or float(Challenges.value(challenge_id,"wave_seconds",0.0))>0.0):
		special_encounter = SpecialEncounter.new()
		special_encounter.z_index = -1
		special_encounter.configure(challenge_id,player.position)
		add_child(special_encounter)
	if mission_mode=="rescue":
		vip = VIP.new()
		vip.position = field_objectives.sites[2]+Vector2(0,42) if is_instance_valid(field_objectives) else level.caches[4]["at"]
		vip.level = level
		vip.player = player
		vip.z_index = 2
		add_child(vip)
	operator_level = Classes.level(int(career["xp"]))
	player.configure_class(career)
	player.configure_armor(career)
	player.configure_weaponry(career)
	if level.open_campaign:
		player.begin_campaign_run(career)
		level.configure_run_caches(loot_rng)
	for slot in Profile.SLOTS:
		player.set_equipment(slot,career["equip_"+slot])
	camera = Camera2D.new()
	camera.zoom = Vector2.ONE*COMBAT_ZOOM
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = Level.WIDTH
	camera.limit_bottom = Level.HEIGHT
	player.add_child(camera)
	camera.make_current()
	sound = Sound.new()
	add_child(sound)
	sound.set_chapter_theme(campaign_stage)
	weather = Weather.new()
	weather.wind_enabled = true
	weather.particle_limit = int(Graphics.RAIN_COUNT[graphics_tier])
	weather.z_index = 4
	weather.target_intensity = 0.85 if mission_mode=="power" else (0.45 if mission_mode=="vaccine" else (0.28 if mission_mode=="operation" else 0.0))
	if Campaign.valid(campaign_stage):
		weather.target_intensity = float(Campaign.STAGES[campaign_stage]["rain"])
	weather.configure_cover(level)
	player.add_child(weather)
	fx.cover = weather
	environment_system = EnvironmentSystem.new()
	environment_system.z_index = -1
	var visual_seed: int = environment_seed_override if environment_seed_override>=0 else int(Time.get_ticks_usec())
	environment_system.configure(visual_seed,weather.target_intensity)
	weather.set_wind_seed(visual_seed+7407)
	if environment_period_override>=0:
		environment_system.set_period(environment_period_override)
	environment_system.build_fixtures(level)
	environment_system.prepare_room_light_textures(level,NEUTRAL_LIGHT)
	environment_system.build_electrical(level)
	atmosphere_layer = Atmosphere.new()
	atmosphere_layer.z_index = -1
	atmosphere_layer.configure(level,visual_seed,weather.target_intensity)
	add_child(atmosphere_layer)
	add_child(environment_system)
	spatial_ambient = SpatialAmbient.new()
	spatial_ambient.configure(level)
	fixed_lighting_map = level.open_campaign and campaign_stage==0
	if fixed_lighting_map:
		spatial_ambient.prepare_fixed_lighting(environment_system,Color("#e0bd86"))
	_set_spatial_ambient_reference(false)
	_build_lighting()
	_build_hud()
	_update_hud()
	if Graphics.diagnostic_enabled(profile_path) or OS.get_cmdline_user_args().has("--perf-overlay"):
		_toggle_perf_overlay()
# Only optional effects are adapted; textures, gameplay, lighting period,
# save settings and player input stay unchanged. Desktop/headless tests
# retain their explicit quality selection.
func _process(delta: float) -> void:
	if state!="active":
		perf_last_usec = 0
		return
	var mobile := OS.has_feature("mobile")
	if not mobile and not perf_profile_enabled:
		return
	var now := Time.get_ticks_usec()
	if perf_last_usec>0:
		perf_frame_samples.append(float(now-perf_last_usec)/1000.0)
	perf_last_usec = now
	if perf_render_timing_active:
		var viewport_rid := get_viewport().get_viewport_rid()
		var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
		var render_cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
		if is_finite(gpu_ms) and gpu_ms>0.0:
			perf_gpu_samples.append(gpu_ms)
		if is_finite(render_cpu_ms) and render_cpu_ms>0.0:
			perf_render_cpu_samples.append(render_cpu_ms)
	# Desktop visual tests retain their uncropped reference.
	if mobile:
		render_refresh_left -= delta
		if render_refresh_left<=0.0:
			render_refresh_left = 0.08
			_refresh_render_window()
	performance_seconds += maxf(delta,0.0)
	performance_frames += 1
	if performance_seconds<3.0:
		return
	performance_fps = float(performance_frames)/maxf(0.001,performance_seconds)
	performance_seconds = 0.0
	performance_frames = 0
	perf_draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	perf_objects = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	perf_video_memory = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	performance_clock += 3.0
	if performance_clock>=12.0:
		performance_clock = 0.0
		var stats := PerfStats.summarize(perf_frame_samples)
		perf_frame_samples.clear()
		var report := {"frames":stats,"gpu_ms":null,"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"physics_objects":Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS),"physics_pairs":Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS),"route_cache_hits":level.route_cache_hits,"route_cache_misses":level.route_cache_misses,"render_window_updates":level.render_window_updates,"ground_draw_rebuilds":level.ground_draw_rebuilds,"fps":performance_fps,"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,"static_ram":Performance.get_monitor(Performance.MEMORY_STATIC),"draw_calls":perf_draw_calls,"rendered_objects":perf_objects,"video_memory":perf_video_memory,"tier":runtime_visual_tier,"viewport_cap":mobile_viewport_active,"active_enemies":enemies.size(),"drawn_walls":level.drawn_wall_count,"drawn_props":level.drawn_prop_count}
		var gpu_stats := PerfStats.summarize(perf_gpu_samples)
		var render_cpu_stats := PerfStats.summarize(perf_render_cpu_samples)
		report["gpu_ms"] = gpu_stats.get("mean_ms",null)
		report["gpu_render_samples"] = gpu_stats
		report["cpu_render_samples"] = render_cpu_stats
		report["gpu_timer_available"] = not perf_gpu_samples.is_empty()
		report["gpu_timer_note"] = "Godot viewport render timing; not whole-device GPU utilization or presentation time. Zero/unavailable samples omitted."
		report["gpu_timer_positive_samples"] = perf_gpu_samples.size()
		report["render_cpu_timer_positive_samples"] = perf_render_cpu_samples.size()
		perf_gpu_samples.clear()
		perf_render_cpu_samples.clear()
		_perf_enrich(report)
		print("COLAPSO_PERF ",JSON.stringify(report))
		if perf_profile_enabled:
			perf_reports.append(report)
			if perf_reports.size()>150:
				perf_reports.pop_front()
		if is_instance_valid(perf_overlay):
			perf_overlay.text = "%s | FPS %.1f / média %.1f | frame %.2f ms\n1%% low %.1f | 0.1%% low %.1f | P95/P99 %.2f/%.2f ms\nCPU %.2f ms | Física %.2f ms | GPU %s\nDraw %d | Nós %d | Zumbis %d | Luzes %d/%d sombras\nPartículas FX %d | RAM motor %.1f MB | VRAM motor %.1f MB\n%s | %s | %dx%d" % [perf_scenario,float(report["fps_current"]),float(stats.get("fps_mean",0)),float(stats.get("mean_ms",0)),float(stats.get("fps_1pct_low",0)),float(stats.get("fps_0_1pct_low",0)),float(stats.get("p95_ms",0)),float(stats.get("p99_ms",0)),report["process_ms"],report["physics_ms"],"%.2f ms" % float(report["gpu_ms"]) if report["gpu_ms"]!=null else "n/d",perf_draw_calls,int(report["nodes"]),enemies.size(),report["lights"],report["shadow_lights"],report["fx_particles"],float(report["static_ram"])/1048576.0,float(report["video_memory"])/1048576.0,str(report["renderer"]),str(report["gpu"]),report["viewport_texture_size"][0],report["viewport_texture_size"][1]]
	if not mobile:
		return
	# Ultra is a strict user-selected quality contract: measure, never downgrade.
	if graphics_tier==3 or perf_profile_enabled:
		return
	if performance_fps<43.0:
		performance_bad_windows += 1
		performance_good_windows = 0
	elif performance_fps>57.0:
		performance_good_windows += 1
		performance_bad_windows = 0
	else:
		performance_bad_windows = 0
		performance_good_windows = 0
	var next := runtime_visual_tier
	if performance_bad_windows>=2:
		next = maxi(0,next-1)
		performance_bad_windows = 0
	elif performance_good_windows>=5:
		next = mini(graphics_tier,next+1)
		performance_good_windows = 0
	if next!=runtime_visual_tier:
		runtime_visual_tier = next
		if next<graphics_tier and not mobile_viewport_active:
			_configure_mobile_viewport(true)
		lighting_refresh_left = 0.0
		weather.particle_limit = int(Graphics.RAIN_COUNT[next])
		level.set_runtime_materials(next>=2)
		level.refresh_shadow_occluders(player.position,true,next if shadow_quality_enabled else 0)

func _physics_process(delta: float) -> void:
	if state!="active":
		return
	elapsed += delta
	knife_left = maxf(0.0,knife_left-delta)
	if knife_flash>0.0:
		knife_flash = maxf(0.0,knife_flash-delta)
		queue_redraw()
	dry_fire_left = maxf(0.0,dry_fire_left-delta)
	var movement: Vector2 = controls.movement
	if controls.left_id < 0:
		movement = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	var aim: Vector2 = controls.aim
	var fire: bool = controls.aiming
	if controls.right_id < 0 and desktop_aim and not OS.has_feature("mobile"):
		aim = player.global_position.direction_to(get_global_mouse_position())
		fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control()==null
	var before_exploration_move: Vector2 = player.position
	level.advance_crate_impulses(delta,atmosphere_layer.wetness>0.45)
	player.advance(delta,movement,aim)
	for collision_index in range(player.get_slide_collision_count()):
		var contact: KinematicCollision2D = player.get_slide_collision(collision_index)
		if movement.dot(contact.get_normal())<-0.2:
			if level.push_crate(contact.get_collider(),-contact.get_normal(),delta):
				break
	_update_camera(delta,movement,aim)
	tactical_map.update_map(delta,sector,sector_clear)
	if movement.length()>0.2:
		player.step_timer -= delta
		if player.step_timer<=0.0:
			sound.play_step(player.position)
			player.step_timer = 0.31
	if fire:
		if player.magazines[player.weapon]<=0:
			if player.reserves[player.weapon]<=0 and dry_fire_left<=0.0:
				sound.play_at("dry_fire",player.position,-12)
				dry_fire_left = 0.35
			_reload()
		else:
			shoot()
	level.advance_doors(delta)
	devices.advance(delta)
	if devices.failed:
		finish(false)
		return
	if is_instance_valid(vip):
		vip.advance(delta)
	var escort_available: bool = is_instance_valid(vip) and vip.released and vip.health>0.0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.windup<=0.0 and enemy.charge_left<=0.0:
			if enemy==active_boss and active_boss.warning_left>0.0:
				continue
			# Hysteresis prevents repeated route resets while escort and player
			# are nearly equidistant. A downed escort is no longer a target.
			var vip_margin := -15.0 if enemy.target==vip else 45.0
			enemy.target = vip if escort_available and enemy.kind!="spitter" and enemy.position.distance_to(vip.position)+vip_margin<enemy.position.distance_to(player.position) else player
	horde.refresh(delta,enemies)
	var nearby_threats := 0
	for candidate in enemies:
		if is_instance_valid(candidate) and not candidate.dead and candidate.position.distance_squared_to(player.position)<220.0*220.0:
			nearby_threats += 1
	var ammo_fraction := float(player.magazines[player.weapon]+player.reserves[player.weapon])/maxf(1.0,float(player.weapon_spec()["capacity"])*3.0)
	horde.advance_pacing(delta,player.health/100.0,nearby_threats,ammo_fraction)
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			var burn: float = enemy.advance_status(delta)
			if burn>0.0:
				_damage(enemy,burn,Vector2.ZERO,true)
			if not enemy.dead:
				enemy.advance(delta)
	_advance_player_projectiles(delta)
	tactical_gear.advance(delta)
	projectiles.advance(delta,player)
	_collect()
	_collect_cache()
	_collect_weapon_cache()
	gear_notice_left = maxf(0.0,gear_notice_left-delta)
	var inside: bool = level.is_inside(player.position)
	environment_system.advance_weather(delta,inside)
	weather.target_intensity = environment_system.rain_now
	weather.advance(delta,inside)
	if environment_system.consume_thunder():
		sound.play_at("thunder",player.position,-24.0)
	sound.advance(delta)
	groan_timer -= delta
	if groan_timer<=0.0 and not enemies.is_empty():
		var nearest_enemy = null
		var nearest_distance := 620.0
		for candidate in enemies:
			if not is_instance_valid(candidate) or candidate.dead:
				continue
			var distance: float = player.position.distance_to(candidate.position)
			if distance<nearest_distance:
				nearest_enemy = candidate
				nearest_distance = distance
		if nearest_enemy!=null:
			sound.play_at("zombie_%d"%rng.randi_range(0,3),nearest_enemy.position,-20)
		groan_timer = rng.randf_range(1.8,3.4)
	_update_environment_lighting(delta,inside)
	atmosphere_layer.advance(delta,player.position,inside,environment_system.rain_now,weather.wind_direction*weather.world_wind,environment_system.period,runtime_visual_tier,selected_fixtures)
	fx.airflow = weather.wind_direction*weather.world_wind*28.0
	environment_system.advance_electrical(delta,player.position)
	for at in environment_system.drain_electrical_events():
		if player.position.distance_squared_to(at)<900.0*900.0:
			fx.electrical_arc(at)
			sound.play_at("electrical",at,-24.0)
	_advance_corpses(delta)
	_process_blasts()
	_advance_boss_reinforcements(delta)
	flash_left = maxf(0.0,flash_left-delta)
	var glow_active := flash_left>0.0
	if glow.visible!=glow_active:
		glow.visible = glow_active
	if glow_active:
		glow.energy = flash_left*(15.0 if environment_system.period==EnvironmentSystem.NIGHT else 9.0)
	fx.outdoor_rain = environment_system.rain_now
	fx.advance(delta)
	_update_blast_lighting()
	feedback_layer.advance(delta,fire or aim.length_squared()>0.05,_feedback_goal())
	if is_instance_valid(field_objectives):
		_advance_exploration_ambush(delta,player.position.distance_to(before_exploration_move))
		_advance_field_contract(delta)
		_advance_field_mission(delta)
		_tick_hud(delta)
		return
	if mission_mode=="endless":
		_advance_endless(delta)
		if player.health<=0.0 and state=="active":
			_offer_revive()
		_tick_hud(delta)
		return
	if mission_mode=="operation":
		_advance_operation(delta)
		if player.health<=0.0:
			_offer_revive()
		_tick_hud(delta)
		return
	spawn_timer -= delta
	if not sector_clear and spawn_timer<=0.0 and sector_spawned<QUOTAS[sector] and enemies.size()<MAX_ENEMIES:
		_spawn_horde_pack(sector+1)
	if not sector_clear and sector_kills>=QUOTAS[sector] and devices.can_clear(sector):
		sector_clear = true
		if sector<2:
			level.open_door(sector)
		player.checkpoint_heal(20.0)
		player.resupply(2)
		player.grenades = mini(player.grenade_capacity(),player.grenades+1)
	if sector_clear and sector<2 and player.position.x>(sector+1)*1200+35:
		sector += 1
		sector_clear = false
		sector_spawned = 0
		sector_kills = 0
		spawn_timer = 0.7
	if is_instance_valid(vip) and vip.health<=0.0:
		finish(false)
	elif player.health<=0.0:
		_offer_revive()
	elif sector==2 and sector_clear and player.position.x>3430 and absf(player.position.y-640)<85:
		if devices.can_extract() and (not is_instance_valid(vip) or (vip.released and vip.position.x>3310 and vip.position.distance_to(player.position)<150.0)):
			finish(true)
	_tick_hud(delta)
func _advance_exploration_ambush(delta: float,travel: float) -> void:
	# Exploration packs are separate from authored objectives. Existing
	# actors remain in the world and continue pursuit after activation.
	if state!="active" or not is_instance_valid(field_objectives) or player.health<=0.0:
		return
	horde.advance_exploration(delta,travel if field_objectives.active<0 else 0.0)
	if field_objectives.active>=0 or field_objectives.can_extract():
		return
	var zone: String = level.exploration_zone(player.position)
	if not horde.ambush_ready(zone,travel,enemies.size(),ambient_spawned,campaign_stage):
		return
	var before := ambient_spawned
	var planned := Horde.ambush_pack_size(campaign_stage,ambient_spawned,enemies.size())
	for i in range(planned):
		var previous := ambient_spawned
		var kind := InfectedRoles.ambient_kind(campaign_stage,ambient_spawned)
		spawn_enemy(kind,false,true)
		if ambient_spawned==previous:
			break
	if ambient_spawned>before:
		horde.commit_ambush(zone)
		gear_notice = "EMBOSCADA · INFECTADOS EM APROXIMAÇÃO"
		gear_notice_left = 2.5
	else:
		# Retry after a short delay, without consuming the zone or budget.
		horde.exploration_cooldown = 0.8

func _advance_field_contract(delta: float) -> void:
	if not is_instance_valid(field_contracts) or field_contracts.active<0:
		return
	if state!="active" or player.health<=0.0 or field_objectives.active>=0 or field_objectives.can_extract():
		field_contracts.cancel()
		return
	var point: Vector2 = field_contracts.entries[field_contracts.active]["at"]
	var reward: Dictionary = field_contracts.advance(delta,player.position,_weapon_link_clear(player.position,point))
	if reward.is_empty():
		return
	cash += int(reward["cash"])
	var grade: int = int(reward["grade"])
	if grade>=0 and collected_boxes.size()<Loot.MAX_SESSION:
		collected_boxes.append(mini(Loot.GRADES.size()-1,grade+floori(float(campaign_stage)/2.0)))
	var ammo_reward := int(reward.get("ammo",0))
	if ammo_reward>0:
		player.resupply(ammo_reward)
	var heal_reward := float(reward.get("heal",0.0))
	if heal_reward>0.0:
		player.checkpoint_heal(heal_reward)
	player.grenades = mini(player.grenade_capacity(),player.grenades+int(reward.get("grenades",0)))
	gear_notice = "CONTRATO CONCLUÍDO · +$%d" % int(reward["cash"])
	gear_notice_left = 3.0
	sound.play_at("cash",player.position,-9)

func _begin_field_contract() -> bool:
	if not is_instance_valid(field_contracts) or field_contracts.active>=0 or field_objectives.active>=0 or field_objectives.can_extract() or player.health<=0.0:
		return false
	var index: int = field_contracts.nearest(player.position)
	if index<0:
		return false
	var point: Vector2 = field_contracts.entries[index]["at"]
	if not _weapon_link_clear(player.position,point) or not field_contracts.begin(index):
		return false
	# Bounded optional pressure uses the existing ambient budget. It never
	# advances the primary kill quota and is not a prerequisite for extraction.
	var id: String = str(field_contracts.entries[index]["id"])
	for i in range(int(FieldContracts.DATA[id].get("pressure",0))):
		var before := ambient_spawned
		spawn_enemy(InfectedRoles.ambient_kind(campaign_stage,ambient_spawned),false,true)
		if ambient_spawned==before:
			break
	gear_notice = str(FieldContracts.DATA[id]["name"]).to_upper()+" · PERMANEÇA PRÓXIMO"
	gear_notice_left = 3.0
	return true

func _advance_field_mission(delta: float) -> void:
	# Sector is now a geographic lighting/spawn hint, not a progression lock.
	sector = clampi(floori(player.position.x/1200.0),0,2)
	field_objectives.advance(delta)
	if field_objectives.failed or (is_instance_valid(vip) and vip.health<=0.0):
		finish(false)
		return
	if player.health<=0.0:
		_offer_revive()
		return
	if field_objectives.active>=0:
		spawn_timer -= delta
		if spawn_timer<=0.0 and sector_spawned<_quota() and enemies.size()<MAX_ENEMIES:
			_spawn_horde_pack(field_objectives.completed()+floori(float(campaign_stage)/2.0))
		if sector_kills>=_quota() and enemies.is_empty():
			var point: Vector2 = field_objectives.sites[field_objectives.active]
			if not field_objectives.advance_hold(delta,player.position,_weapon_link_clear(player.position,point)):
				return
			field_objectives.complete()
			sector_clear = field_objectives.can_extract()
			player.checkpoint_heal(12.0)
			player.resupply(2)
			player.grenades = mini(player.grenade_capacity(),player.grenades+1)
			gear_notice = "OBJETIVO CONCLUÍDO · SUPRIMENTOS REPOSTOS"
			gear_notice_left = 3.0
			sound.play_at("cash",player.position,-9)
	if field_objectives.can_extract() and player.position.distance_to(field_objectives.extraction)<78.0:
		if not is_instance_valid(vip) or (vip.released and vip.position.distance_to(field_objectives.extraction)<150.0):
			finish(true)

func _feedback_goal() -> Vector2:
	if is_instance_valid(field_objectives):
		if field_objectives.can_extract() and is_instance_valid(vip) and not vip.released:
			return vip.position
		return field_objectives.goal(player.position)
	if mission_mode=="endless":
		if is_instance_valid(special_encounter) and special_encounter.needs_hold():
			return special_encounter.position
		return Vector2.INF
	if mission_mode=="operation":
		if not operation.activated[sector] or (operation.secured[sector] and not operation.armed[sector]):
			return operation.BEACONS[sector]
		if not operation.armed[sector]:
			return Vector2.INF
	var goal: Vector2 = devices.target(sector)
	if goal.is_finite():
		return goal
	if is_instance_valid(vip) and not vip.released and sector==2:
		return vip.position
	if sector_clear:
		return Vector2(3480,640) if sector==2 else level.gate_route(sector,player.position)
	return Vector2.INF

func _tick_hud(delta: float) -> void:
	hud_clock += delta
	if hud_clock>=0.066 or state!="active":
		hud_clock = 0.0
		_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:
		_toggle_perf_overlay()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		desktop_aim = true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R: _reload()
			KEY_Q: _switch()
			KEY_G: grenade()
			KEY_T: cycle_grenade_type()
			KEY_B: buy_deploy_turret()
			KEY_E: interact()
			KEY_F: _ability()
			KEY_C: _secondary_ability("tactical")
			KEY_X: _secondary_ability("support")
			KEY_V: melee()
			KEY_ESCAPE: toggle_pause()
const InfectedRoles = preload("res://systems/infected_roles.gd")
const EliteTraits = preload("res://systems/elite_traits.gd")
const LIVE_MONSTERS := InfectedRoles.LIVE

static func live_monster_kind(requested: String) -> String:
	return InfectedRoles.resolve(requested)

func _advance_boss_reinforcements(delta: float) -> void:
	if state!="active" or not is_instance_valid(active_boss) or active_boss.dead or player.health<=0.0:
		return
	boss_reinforcement_timer = maxf(0.0,boss_reinforcement_timer-delta)
	if boss_reinforcement_timer>0.0:
		return
	var phase_now: int = active_boss.phase_for_health()
	if boss_reinforcement_pending<=0 and boss_reinforcement_phase<phase_now:
		boss_reinforcement_phase += 1
		boss_reinforcement_pending = Horde.reinforcement_size(boss_reinforcement_phase)
	if boss_reinforcement_pending<=0:
		return
	var before := boss_reinforcement_spawned
	for i in range(boss_reinforcement_pending):
		var previous := boss_reinforcement_spawned
		var kind := InfectedRoles.reinforcement_kind(active_boss.variant,boss_reinforcement_phase,boss_reinforcement_pending)
		spawn_enemy(kind,false,false,true)
		if boss_reinforcement_spawned==previous:
			break
		boss_reinforcement_pending -= 1
	if boss_reinforcement_spawned>before:
		gear_notice = "REFORÇOS DO CHEFE · MANTENHA DISTÂNCIA"
		gear_notice_left = 2.5
	boss_reinforcement_timer = 1.0 if boss_reinforcement_pending>0 else 3.0

func _spawn_horde_pack(intensity: int) -> void:
	var pressure_value: float = horde.effective_pressure(director.pressure if mission_mode=="endless" else 1.0)
	var planned := Horde.surge_pack_size(intensity,_quota()-sector_spawned,enemies.size(),pressure_value)
	var before := sector_spawned
	for i in range(planned):
		var kind := ""
		if mission_mode=="operation":
			kind = Operation.kind_for_slot(sector,sector_spawned)
		elif mission_mode=="endless" and director.is_boss_wave() and sector_spawned==_quota()-1:
			kind = director.boss_kind()
		var previous := sector_spawned
		spawn_enemy(kind)
		if sector_spawned==previous:
			break
	var cadence: float = director.spawn_interval_factor() if mission_mode=="endless" else Difficulty.scale(difficulty_id,"interval")
	spawn_timer = 0.25 if sector_spawned==before else maxf(0.12,Horde.pack_interval(intensity,pressure_value,enemies.size())*cadence)
 
func _pick_horde_entry(candidates: Array,minimum: float=Horde.MIN_SPAWN_DISTANCE,concealed_only: bool=false) -> Vector2:
	# Rank before expensive route queries. Avoid occupied and blocked
	# cells; choose different octants before reusing a crowded entrance.
	var scored: Array[Dictionary] = []
	var origin: Vector2 = player.position
	# Camera coverage is in world coordinates. Prefer concealed/offscreen
	# entries rather than visibly materializing a pack beside the player.
	var octant_counts: Array[int] = [0,0,0,0,0,0,0,0]
	for active in enemies:
		if is_instance_valid(active) and not active.dead and active.position.distance_squared_to(origin)<Horde.MAX_SPAWN_DISTANCE*Horde.MAX_SPAWN_DISTANCE:
			octant_counts[Horde.spawn_octant(origin,active.position)] += 1
	var camera_size: Vector2 = get_viewport_rect().size/camera.zoom
	var camera_rect := Rect2(camera.get_screen_center_position()-camera_size*0.5,camera_size).grow(60.0)
	for point_value in candidates:
		var point: Vector2 = point_value
		var distance := origin.distance_to(point)
		if distance<minimum or distance>Horde.MAX_SPAWN_DISTANCE or not level.spawn_cell_clear(point):
			continue
		var occupied := false
		var local_density := 0
		for active in enemies:
			if not is_instance_valid(active) or active.dead:
				continue
			var gap: float = active.position.distance_squared_to(point)
			if gap<Horde.SPAWN_SPACING*Horde.SPAWN_SPACING:
				occupied = true
				break
			if gap<180.0*180.0:
				local_density += 1
		if occupied:
			continue
		var octant := Horde.spawn_octant(origin,point)
		var separation := mini(posmod(octant-spawn_sector_cursor,8),posmod(spawn_sector_cursor-octant,8))
		var hidden := not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(origin,point,1)).is_empty()
		var offscreen := not camera_rect.has_point(point)
		if concealed_only and not hidden and not offscreen:
			continue
		var crowd_cost := Horde.entry_crowd_cost(octant_counts[octant],octant_counts[posmod(octant-1,8)]+octant_counts[posmod(octant+1,8)])
		var score := -float(separation)*80.0-float(local_density)*48.0-crowd_cost+minf(distance,900.0)*0.10+(100.0 if hidden else 0.0)+(65.0 if offscreen else 0.0)+rng.randf_range(0.0,12.0)
		scored.append({"point":point,"score":score,"octant":octant})
	scored.sort_custom(func(left: Dictionary,right: Dictionary) -> bool: return float(left["score"])>float(right["score"]))
	for entry in scored:
		var point: Vector2 = entry["point"]
		if not level.path_between(point,origin).is_empty():
			spawn_sector_cursor = posmod(int(entry["octant"])+3,8)
			return point
	return Vector2.INF

func spawn_enemy(kind: String = "",legacy_test: bool=false,ambient: bool=false,reinforcement: bool=false) -> void:
	if enemies.size()>=MAX_ENEMIES:
		return
	if reinforcement:
		if not is_instance_valid(active_boss) or active_boss.dead or kind not in LIVE_MONSTERS or boss_reinforcement_spawned>=8:
			return
	elif ambient:
		if not is_instance_valid(field_objectives) or field_objectives.active>=0 or field_objectives.can_extract() or kind not in LIVE_MONSTERS or ambient_spawned>=Horde.ambush_budget(campaign_stage) or enemies.size()>=Horde.AMBUSH_MAX_ACTIVE:
			return
	elif sector_spawned>=_quota():
		return
	var x: float = (clampi(floori(player.position.x/1200.0),0,2) if mission_mode=="endless" else sector)*1200.0
	var candidates := [Vector2(x+1080,550),Vector2(x+1080,720),Vector2(x+100,465),Vector2(x+590,800),Vector2(x+610,410),Vector2(x+300,820),Vector2(x+260,440)]
	if mission_mode=="operation":
		candidates.append_array([Vector2(x+110,680),Vector2(x+1050,650),Vector2(x+410,825),Vector2(x+650,570),Vector2(x+190,780),Vector2(x+870,610)])
	if is_instance_valid(field_objectives):
		candidates = level.global_spawn_candidates(player.position)
	elif level.chapter_layout or player.position.y>1440.0:
		candidates = level.chapter_spawn_points(clampi(floori(player.position.x/1200.0),0,2))
		if player.position.y>1440.0:
			var nearby: Array[Vector2] = []
			for point in candidates:
				if point.y>1440.0:
					nearby.append(point)
			candidates = nearby
	var chosen := Vector2.INF
	if legacy_test and OS.has_feature("editor"):
		# Preserve isolated legacy regression fixtures.
		var reachable: Array[Vector2] = []
		var distant: Array[Vector2] = []
		for p in candidates:
			if level.chapter_layout or player.position.y>1440.0:
				if not level.spawn_cell_clear(p) or player.position.distance_to(p)<160.0 or player.position.distance_to(p)>1150.0:
					continue
				var occupied_chapter := false
				for active in enemies:
					if is_instance_valid(active) and not active.dead and active.position.distance_to(p)<48.0:
						occupied_chapter = true
						break
				if occupied_chapter:
					continue
			if not level.path_between(p,player.position).is_empty():
				reachable.append(p)
				if player.position.distance_to(p)>300.0:
					distant.append(p)
		if reachable.is_empty():
			return
		var choices: Array[Vector2] = distant if not distant.is_empty() else reachable
		chosen = choices[rng.randi_range(0,choices.size()-1)]
		if mission_mode=="operation":
			# Prefer distinct approach directions without teleporting into the player.
			# Use exact clear cells; path_between alone can snap a blocked origin.
			var safe: Array[Vector2] = []
			for point in reachable:
				if player.position.distance_to(point)<240.0 or not level.spawn_cell_clear(point):
					continue
				var occupied := false
				for active in enemies:
					if is_instance_valid(active) and not active.dead and active.position.distance_to(point)<48.0:
						occupied = true
						break
				if not occupied:
					safe.append(point)
			if safe.is_empty():
				return
			var prefer_left := sector_spawned%2==1
			var best_score := -INF
			for point in safe:
				var score: float = player.position.distance_to(point)*0.15
				if (point.x<player.position.x)==prefer_left:
					score += 100.0
				if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position,point,1)).is_empty():
					score += 60.0
				score += rng.randf_range(0.0,20.0)
				if score>best_score:
					best_score = score
					chosen = point
	else:
		chosen = _pick_horde_entry(candidates,Horde.MIN_SPAWN_DISTANCE,ambient)
		# Ambient threats always enter at a safe distance from concealment.
		# Authored objectives may use closer clear points to avoid a stall.
		if not chosen.is_finite() and mission_mode!="operation" and not ambient:
			chosen = _pick_horde_entry(candidates,180.0)
	if not chosen.is_finite():
		return
	if kind.is_empty() and mission_mode=="endless":
		kind = director.choose(rng)
	var role := ""
	if kind.is_empty() and is_instance_valid(field_objectives):
		role = RunRules.boss_role(field_objectives.completed(),sector_spawned,_quota())
		kind = InfectedRoles.campaign_boss(campaign_stage,role) if not role.is_empty() else RunRules.enemy_kind(rng,campaign_stage,field_objectives.completed())
	if kind.is_empty():
		var roll: float = rng.randf()
		if sector>=2 and roll<0.055:
			kind = "frostguard"
		elif sector>=1 and roll<0.10:
			kind = "regenerator"
		elif sector>=2 and roll<0.16:
			kind = "shielded"
		elif sector>=1 and roll<0.21:
			kind = "bloater"
		elif sector>=2 and roll<0.29:
			kind = "charger"
		elif sector>=1 and roll<0.38:
			kind = "spitter"
		elif sector>=1 and roll<0.46:
			kind = "brute"
		else:
			kind = "runner" if roll<(0.35 if sector==0 else 0.58) else "walker"
	# Production restores tactical roles, not retired artwork. Isolated
	# legacy fixtures retain their original visual setup.
	var production_roster := not legacy_test or not OS.has_feature("editor")
	if production_roster:
		kind = live_monster_kind(kind)
	var is_boss := kind in InfectedRoles.BOSSES
	var enemy: CharacterBody2D = Boss.new() if is_boss else Enemy.new()
	if is_boss:
		enemy.variant = kind
	enemy.kind = "brute" if is_boss else kind
	enemy.approved_role_visual = production_roster and not is_boss
	if enemy.approved_role_visual and not ambient and not reinforcement:
		var elite_progress: int = director.wave-1 if mission_mode=="endless" else (field_objectives.completed()+campaign_stage if is_instance_valid(field_objectives) else sector)
		var elite_count := 0
		for active in enemies:
			if is_instance_valid(active) and not active.dead and not active.elite_trait.is_empty():
				elite_count += 1
		enemy.elite_trait = EliteTraits.choose(kind,elite_progress,sector_spawned,elite_count)
	enemy.horde_slot = next_horde_slot
	enemy.horde_coordinator = horde
	enemy.ambient_encounter = ambient
	enemy.reinforcement_encounter = reinforcement
	next_horde_slot += 1
	enemy.position = chosen
	enemy.target = player
	enemy.level = level
	enemy.z_index = 2
	add_child(enemy)
	if not spatial_ambient_reference and is_instance_valid(spatial_ambient):
		enemy.art.material = spatial_ambient.material
	enemy.spit.connect(projectiles.launch.bind("blast" if is_boss else "chemical"))
	if not is_boss and kind in LIVE_MONSTERS:
		enemy.primordial_cue.connect(_primordial_cue.bind(InfectedRoles.visual_family(kind)=="predator"))
		enemy.breach_hit.connect(_hit_prop)
	if is_boss:
		active_boss = enemy
		boss_reinforcement_phase = 1
		boss_reinforcement_pending = 0
		boss_reinforcement_spawned = 0
		boss_reinforcement_timer = 0.0
		encounter_boss_role = role
		if not role.is_empty():
			enemy.max_health = (270.0+campaign_stage*45.0) if role=="subchief" else (550.0+campaign_stage*85.0)
			enemy.health = enemy.max_health
			enemy.health_ceiling = enemy.max_health
			enemy.damage = 16.0 if role=="subchief" else 24.0
			enemy.art.scale = Vector2.ONE*(0.90 if role=="subchief" else 1.15)
		enemy.shockwave.connect(_boss_shockwave)
		tactical_map.boss = enemy
		gear_notice = ("SUBCHEFE · " if role=="subchief" else "CHEFE FINAL · " if role=="final" else "AMEAÇA CRÍTICA · ")+str(enemy.display_name())
		gear_notice_left = 3.0
	if mission_mode=="endless":
		enemy.health *= director.health_multiplier()
		enemy.damage *= director.damage_multiplier()
		enemy.health_ceiling = enemy.health
		if is_boss:
			enemy.max_health = enemy.health
			enemy.special_damage_scale = director.damage_multiplier()
	elif difficulty_id!="normal":
		enemy.health *= Difficulty.scale(difficulty_id,"health")
		enemy.damage *= Difficulty.scale(difficulty_id,"damage")
		enemy.health_ceiling = enemy.health
		if is_boss:
			enemy.max_health = enemy.health
			enemy.special_damage_scale = Difficulty.scale(difficulty_id,"damage")
	enemies.append(enemy)
	if reinforcement:
		boss_reinforcement_spawned += 1
	elif ambient:
		ambient_spawned += 1
	else:
		sector_spawned += 1
	sound.play_at("zombie_%d"%rng.randi_range(0,3),enemy.position,-18)
func _primordial_cue(at: Vector2,event: String,variant: int,heading: Vector2,predator: bool=false) -> void:
	# Existing licensed clips, tuned per action. Distance gate and the
	# shared voice pool bound CPU/audio pressure in crowded encounters.
	if not is_instance_valid(player) or player.global_position.distance_to(at)>700.0:
		return
	match event:
		"step":
			var key := "metalstep_%d" % (variant%4) if level.is_inside(at) else "step_%d" % (variant%4)
			if not sound.streams.has(key):
				key = "step_%d" % (variant%4)
			sound.play_at(key,at,-23.0 if predator else -19.0,1.05 if predator else 0.72)
		"windup":
			sound.play_at("zombie_%d" % (1+variant),at,-18.0 if predator else -16.0,(1.12 if variant==0 else 0.96) if predator else (0.82 if variant==0 else 0.68))
		"hit":
			sound.play_at("collision",at,(-19.0 if variant==0 else -15.0) if predator else (-15.0 if variant==0 else -11.0),(1.02 if variant==0 else 0.90) if predator else (0.84 if variant==0 else 0.70))
			# Small dust burst at the attacker's feet; bounded by the existing
			# particle budget. No fabricated blood or additional damage.
			if variant==1 and not predator:
				fx.emit(at,heading,5,Color(0.55,0.51,0.43,0.28),46.0,0.22)
		"miss":
			# No hit sound or false damage feedback on a successful dodge.
			pass

func _boss_shockwave(at: Vector2) -> void:
	fx.blast(at)
	sound.play_at("explosion",at,-8)

func _quota() -> int:
	if is_instance_valid(field_objectives):
		return field_objectives.quota()
	if mission_mode=="operation":
		return Operation.SIZES[sector]
	return director.quota() if mission_mode=="endless" else QUOTAS[sector]
func _advance_operation(delta: float) -> void:
	if operation.trigger(player.position,sector):
		gear_notice = "SINAL DETECTADO · EMBOSCADA"
		gear_notice_left = 3.0
		spawn_timer = 0.12
	if operation.activated[sector] and not operation.secured[sector]:
		spawn_timer -= delta
		if spawn_timer<=0.0 and sector_spawned<_quota() and enemies.size()<MAX_ENEMIES:
			_spawn_horde_pack(sector+1)
		if sector_kills>=_quota() and enemies.is_empty():
			operation.secured[sector] = true
			operation.queue_redraw()
	if operation.armed[sector] and sector<2 and player.position.x>(sector+1)*1200+35:
		sector += 1
		sector_spawned = 0
		sector_kills = 0
		sector_clear = false
	if sector==2 and operation.armed[2] and player.health>0.0 and player.position.x>3430 and absf(player.position.y-640)<85:
		finish(true)
func _advance_endless(delta: float) -> void:
	if not challenge_id.is_empty() and (player.health<=0.0 or Challenges.expired(challenge_id,elapsed)):
		finish(false)
		return
	if director.rest>0.0:
		director.rest = maxf(0.0,director.rest-delta)
		return
	if is_instance_valid(special_encounter):
		var clear := true
		if special_encounter.needs_hold() and player.position.distance_squared_to(special_encounter.position)<=SpecialEncounter.RADIUS*SpecialEncounter.RADIUS:
			clear = _weapon_link_clear(player.position,special_encounter.position) if player.position.distance_squared_to(special_encounter.position)>1.0 else true
		special_encounter.advance(delta,player.position,clear)
		if special_encounter.expired():
			finish(false)
			return
	spawn_timer -= delta
	if spawn_timer<=0.0 and sector_spawned<_quota() and enemies.size()<MAX_ENEMIES:
		_spawn_horde_pack(mini(4,director.wave-1))
	if sector_kills>=_quota() and enemies.is_empty():
		if is_instance_valid(special_encounter) and special_encounter.needs_hold():
			return
		director.next_wave(player.health,elapsed)
		if Challenges.cleared(challenge_id,director.completed,elapsed,player.health):
			finish(true)
			return
		if is_instance_valid(special_encounter):
			special_encounter.reset_wave()
		var wave_modifier: String = director.modifier()
		if not wave_modifier.is_empty():
			gear_notice = "ONDA ESPECIAL · "+str(Difficulty.MOD_DATA[wave_modifier]["name"]).to_upper()
			gear_notice_left = 4.0
		earned_tokens = director.tokens() if challenge_id.is_empty() else 0
		sector_spawned = 0
		sector_kills = 0
		var checkpoint_heal := float(Challenges.value(challenge_id,"heal",12.0))
		if checkpoint_heal>0.0:
			player.checkpoint_heal(checkpoint_heal)
		player.resupply(int(Challenges.value(challenge_id,"ammo",3)))
		player.grenades = mini(player.grenade_capacity(),player.grenades+int(Challenges.value(challenge_id,"grenades",1)))
func interact() -> bool:
	if state!="active":
		return false
	if is_instance_valid(field_objectives):
		if is_instance_valid(vip) and not vip.released and field_objectives.can_extract() and player.position.distance_to(vip.position)<75.0:
			vip.released = true
			gear_notice = "VIP LIBERADO · PROTEJA-O"
			gear_notice_left = 4.0
			return true
		var index: int = field_objectives.nearest_available(player.position)
		if index>=0:
			var site: Vector2 = field_objectives.sites[index]
			var close: bool = player.position.distance_to(site)<=80.0
			if close and (player.position.distance_to(site)<20.0 or get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position,site,1)).is_empty()):
				if field_objectives.begin(player.position):
					if is_instance_valid(field_contracts):
						field_contracts.cancel()
					sector_spawned = 0
					sector_kills = 0
					spawn_timer = 0.12
					gear_notice = "SINAL ATIVADO · CONTENHA A HORDA"
					gear_notice_left = 3.0
					sound.play_at("door_open",player.position,-10)
					return true
		if level.request_nearby_door(player.position):
			sound.play_at("door_open",player.position,-10)
			return true
		return _begin_field_contract()
	if mission_mode=="operation" and operation.arm(player.position,sector):
		sector_clear = true
		if sector<2:
			level.open_door(sector)
		player.checkpoint_heal(15.0)
		player.resupply(2)
		player.grenades = mini(player.grenade_capacity(),player.grenades+1)
		gear_notice = "TERMINAL ATIVADO · SUPRIMENTOS REPOSTOS"
		gear_notice_left = 3.0
		sound.play_at("door_open",player.position,-10)
		return true
	if devices.interact(player.position,sector):
		gear_notice = "GERADOR ATIVADO" if mission_mode=="power" else "VACINA RECUPERADA · EXTRAIA"
		gear_notice_left = 4.0
		sound.play_at("cash",player.position,-8)
		return true
	if is_instance_valid(vip) and not vip.released and player.position.distance_to(vip.position)<75.0:
		vip.released = true
		gear_notice = "VIP LIBERADO · PROTEJA-O"
		gear_notice_left = 4.0
		return true
	if level.request_nearby_door(player.position):
		sound.play_at("door_open",player.position,-10)
		return true
	return false
func _update_camera(delta: float,movement: Vector2,aim: Vector2) -> void:
	var desired: Vector2 = movement.limit_length()*42.0
	if aim.length_squared()>0.05:
		desired += aim.normalized()*64.0
	camera_lead = camera_lead.lerp(desired.limit_length(86.0),minf(1.0,delta*5.0))
	camera.position = camera_lead
func melee() -> bool:
	if state!="active" or player.health<=0.0 or not is_instance_valid(field_objectives) or knife_left>0.0:
		return false
	knife_left = RunRules.KNIFE_COOLDOWN
	knife_flash = 0.16
	knife_angle = player.facing.angle()
	player.art.begin_knife(knife_angle)
	var candidates: Array = []
	for target in enemies:
		if not is_instance_valid(target) or target.dead:
			continue
		var offset: Vector2 = target.position-player.position
		if offset.length()>RunRules.KNIFE_REACH or (offset.length()>5.0 and offset.normalized().dot(player.facing)<0.35):
			continue
		var wall := PhysicsRayQueryParameters2D.create(player.position,target.position,1)
		if get_world_2d().direct_space_state.intersect_ray(wall).is_empty():
			candidates.append(target)
	candidates.sort_custom(func(a,b): return a.position.distance_squared_to(player.position)<b.position.distance_squared_to(player.position))
	for i in range(mini(2,candidates.size())):
		_damage(candidates[i],RunRules.KNIFE_DAMAGE*Masteries.damage_factor(player.mastery_profile,"knife"),player.facing*100.0,false,"knife")
	queue_redraw()
	return true

# Walls and physical bodies retain their original ray priority. Enlarged
# hurtboxes never grant penetration through cover or duplicate pellet hits.
func _bullet_ray(origin: Vector2,end: Vector2,excluded: Array[RID]) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var ignored: Array[RID] = []
	ignored.assign(excluded)
	for attempt in range(enemies.size()+1):
		var query := PhysicsRayQueryParameters2D.create(origin,end,1|4|16,ignored)
		query.collide_with_areas = true
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return hit
		var collider = hit["collider"]
		if not is_instance_valid(collider):
			return {}
		if not collider is Area2D:
			return hit
		var owner = collider.get_parent()
		if not is_instance_valid(owner) or not enemies.has(owner) or owner.dead:
			ignored.append(collider.get_rid())
			continue
		# The larger radius may overlap a wall. Reject an entirely covered
		# actor rather than allowing a shot to reach around the wall.
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(origin,owner.global_position,1)).is_empty():
			ignored.append(collider.get_rid())
			continue
		hit["collider"] = owner
		return hit
	return {}

# All secondary effects resolve against the pre-hit world and use the same
# damage/loot path as ordinary shots. Cover is authoritative.
func _weapon_link_clear(a: Vector2,b: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a,b,1)).is_empty()

func _weapon_trace(a: Vector2,b: Vector2,spec: Dictionary) -> void:
	if spec.has("trace_tint"):
		fx.trace(a,b,float(spec["trace_width"]),Color(str(spec["trace_tint"])))
	else:
		fx.trace(a,b,float(spec["trace_width"]))

func _extend_electric_hits(hits: Dictionary,spec: Dictionary) -> void:
	if hits.is_empty():
		return
	var first = hits.keys()[0]
	if not is_instance_valid(first) or not enemies.has(first):
		return
	var source = first
	var strength := 1.0
	var base: float = float(hits[first]["damage"])
	for hop in range(clampi(int(spec.get("chain_count",0)),0,3)):
		var nearest = null
		var best := pow(float(spec["chain_range"]),2)
		for candidate in enemies:
			if not is_instance_valid(candidate) or candidate.dead or hits.has(candidate):
				continue
			var distance: float = source.position.distance_squared_to(candidate.position)
			if distance<best and _weapon_link_clear(source.position,candidate.position):
				best = distance
				nearest = candidate
		if nearest==null:
			break
		strength *= float(spec["chain_retention"])
		var direction: Vector2 = source.position.direction_to(nearest.position)
		hits[nearest] = {"damage":base*strength,"force":direction*float(spec["impact_force"])*strength,"at":nearest.position,"direction":direction}
		_weapon_trace(source.position,nearest.position,spec)
		source = nearest

func _resolve_weapon_hits(hits: Dictionary,spec: Dictionary,track: String="",premium: bool=false) -> void:
	for target in hits:
		if not is_instance_valid(target):
			continue
		var entry: Dictionary = hits[target]
		if enemies.has(target):
			_damage(target,float(entry["damage"]),entry["force"],false,track,premium)
			feedback_layer.notify_hit(target.dead)
			if not target.dead and spec.has("element"):
				target.apply_element(str(spec["element"]),int(spec["element_rank"]))
				var element_tint := Color("#ff964a") if spec["element"]=="fire" else Color("#8ad7ef")
				fx.emit(entry["at"],entry["direction"],4,element_tint,85.0,0.24)
		else:
			var material: String = level.material_of(target)
			_hit_prop(target,float(entry["damage"]),entry["force"])
			fx.material_impact(entry["at"],-entry["direction"],material)
			sound.play_material_impact(material,entry["at"])

func _player_projectile_impact(at: Vector2,direction: Vector2,spec: Dictionary,damage_scale: float,direct: Object) -> void:
	var hits := {}
	var radius := float(spec["splash_radius"])
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var distance: float = enemy.position.distance_to(at)
		if enemy!=direct and (distance>radius or not _weapon_link_clear(at,enemy.position)):
			continue
		var factor := 1.0 if enemy==direct else lerpf(1.0,0.35,clampf(distance/radius,0.0,1.0))
		var heading: Vector2 = at.direction_to(enemy.position) if distance>0.01 else direction
		hits[enemy] = {"damage":float(spec["damage"])*damage_scale*factor,"force":heading*float(spec["impact_force"])*factor,"at":enemy.position,"direction":heading}
	# Snapshot scenery exposure too. Destruction cannot expose a second
	# target during the same blast.
	for body in level.damageables:
		if not is_instance_valid(body):
			continue
		var distance: float = at.distance_to(body.position)
		if body!=direct and distance>radius:
			continue
		var cover := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,body.position,1))
		if body!=direct and not cover.is_empty() and cover.get("collider")!=body:
			continue
		var factor := 1.0 if body==direct else lerpf(0.65,0.25,clampf(distance/radius,0.0,1.0))
		var heading: Vector2 = at.direction_to(body.position)
		hits[body] = {"damage":float(spec["damage"])*damage_scale*factor,"force":heading*float(spec["impact_force"])*factor,"at":body.position,"direction":heading}
	fx.blast(at)
	sound.play_at("explosion",at,-8)
	_resolve_weapon_hits(hits,spec,str(spec.get("mastery_track","")),bool(spec.get("mastery_premium",false)))

func _advance_player_projectiles(delta: float) -> void:
	for i in range(player_projectiles.size()-1,-1,-1):
		var projectile: Dictionary = player_projectiles[i]
		var spec: Dictionary = projectile["spec"]
		var start: Vector2 = projectile["at"]
		var direction: Vector2 = projectile["direction"]
		var travel := minf(float(projectile["remaining"]),float(spec["projectile_speed"])*maxf(delta,0.0))
		if travel<=0.0:
			continue
		var end := start+direction*travel
		var excluded: Array[RID] = [player.get_rid()]
		var hit := _bullet_ray(start,end,excluded)
		if not hit.is_empty():
			end = hit["position"]
		_weapon_trace(start,end,spec)
		projectile["remaining"] = float(projectile["remaining"])-travel
		if not hit.is_empty() or float(projectile["remaining"])<=0.001:
			player_projectiles.remove_at(i)
			# Move the blast just to the near side of a solid impact.
			var at := end-direction*minf(2.0,start.distance_to(end))
			_player_projectile_impact(at,direction,spec,float(projectile["damage_scale"]),hit.get("collider"))
		else:
			projectile["at"] = end

func shoot() -> bool:
	if state!="active":
		return false
	var spec: Dictionary = player.weapon_spec()
	if spec.get("mode","direct")=="projectile" and player_projectiles.size()>=MAX_PLAYER_PROJECTILES:
		return false
	if not player.consume_shot():
		return false
	var premium := int(premium_rounds.get(player.weapon,0))>0
	if premium:
		premium_rounds[player.weapon] = int(premium_rounds[player.weapon])-1
	var damage_scale := PREMIUM_MULTIPLIER*Masteries.premium_factor(player.mastery_profile) if premium else 1.0
	var mastery_track := Masteries.weapon_track(player.weapon)
	var origin: Vector2 = player.position
	var visual_muzzle: Vector2 = origin+player.facing*float(spec["muzzle"])
	if spec.get("mode","direct")=="projectile":
		var direction: Vector2 = player.facing.rotated(rng.randf_range(-float(spec["spread"]),float(spec["spread"])))
		var projectile_spec := spec.duplicate()
		projectile_spec["mastery_track"] = mastery_track
		projectile_spec["mastery_premium"] = premium
		player_projectiles.append({"at":origin,"direction":direction,"remaining":float(spec["range"]),"spec":projectile_spec,"damage_scale":damage_scale})
		_weapon_muzzle_feedback(origin,visual_muzzle,spec)
		return true
	var hits: Dictionary = {}
	# Resolve all pellets against the same pre-shot world. Apply one combined
	# hit per target, preventing pellet-order artifacts and repeated stagger.
	for i in range(int(spec["pellets"])):
		var dir: Vector2 = player.facing.rotated(rng.randf_range(-float(spec["spread"]),float(spec["spread"])))
		var end: Vector2 = origin+dir*float(spec["range"])
		var excluded: Array[RID] = [player.get_rid()]
		var strength := 1.0
		var limit := clampi(int(spec.get("penetration",1)),1,3)
		for pass_index in range(limit):
			var hit: Dictionary = _bullet_ray(origin,end,excluded)
			if hit.is_empty():
				break
			var target = hit["collider"]
			var point: Vector2 = hit["position"]
			if not is_instance_valid(target):
				end = point
				break
			var entry: Dictionary = hits.get(target,{"damage":0.0,"force":Vector2.ZERO,"at":point,"direction":dir})
			entry["damage"] += float(spec["damage"])*strength*damage_scale
			entry["force"] += dir*float(spec["impact_force"])*strength
			hits[target] = entry
			# Never penetrate scenery, including destructible cover.
			# All targets are resolved before any damage changes the world.
			if not enemies.has(target) or pass_index==limit-1:
				end = point
				break
			excluded.append(target.get_rid())
			if is_instance_valid(target.bullet_hurtbox):
				excluded.append(target.bullet_hurtbox.get_rid())
			strength *= clampf(float(spec.get("retention",1.0)),0.0,1.0)
		# Ray starts at the actor for collision safety; visual trace begins at
		# muzzle distance along the ray, never beyond a close obstruction.
		var trace_start: Vector2 = origin+dir*minf(float(spec["muzzle"]),origin.distance_to(end))
		_weapon_trace(trace_start,end,spec)
	if spec.get("mode","direct")=="chain":
		_extend_electric_hits(hits,spec)
	_resolve_weapon_hits(hits,spec,mastery_track,premium)
	_weapon_muzzle_feedback(origin,visual_muzzle,spec)
	return true

func _weapon_muzzle_feedback(origin: Vector2,visual_muzzle: Vector2,spec: Dictionary) -> void:
	var safe_casing: Vector2 = fx.clipped_endpoint(origin,origin+player.facing*10.0)
	var safe_muzzle: Vector2 = fx.clipped_endpoint(origin,visual_muzzle)
	if not bool(spec.get("no_casing",false)):
		fx.casing(safe_casing,player.facing.orthogonal())
	fx.muzzle_smoke(safe_muzzle,player.facing,int(spec["family"]))
	glow.position = safe_muzzle-origin
	flash_left = 0.08
	sound.play_at(str(spec["sound"]),player.position,-5)
func _damage(enemy,damage: float,force: Vector2 = Vector2.ZERO,periodic: bool=false,track: String="",premium: bool=false) -> void:
	if not is_instance_valid(enemy) or enemy.dead:
		return
	var pos: Vector2 = enemy.position
	var effective_damage := EliteTraits.direct_damage(enemy.elite_trait,damage,periodic)
	var health_before: float = maxf(0.0,enemy.health)
	var killed: bool = enemy.hit(effective_damage,force)
	if state=="active" and not periodic:
		var actual := maxf(0.0,health_before-maxf(0.0,enemy.health))
		Masteries.credit(player.mastery_usage,track,actual)
		if premium:
			Masteries.credit(player.mastery_usage,"premium",actual)
	if not periodic or killed:
		fx.blood(pos,killed,force)
	if killed:
		enemies.erase(enemy)
		# Enemy.hit commits a directional visual death once, before removal.
		enemy.z_index = -1
		corpses.append({"node":enemy,"age":0.0})
		if corpses.size()>36:
			var old: Dictionary = corpses.pop_front()
			old["node"].queue_free()
		kills += 1
		if not enemy.ambient_encounter and not enemy.reinforcement_encounter:
			sector_kills += 1
			# Only objective/wave kills count for scheduled resupply.
			if sector_kills%6==0 and player.reserves[player.weapon]<int(player.weapon_spec()["capacity"])*2:
				player.resupply(1)
		if not is_instance_valid(field_objectives) and mission_mode!="endless" and kills%8==0 and box_drops.size()<Loot.MAX_DROPS and collected_boxes.size()<Loot.MAX_SESSION:
			box_drops.append({"at":pos,"grade":Loot.drop_grade(loot_rng,sector,operator_level)})
			queue_redraw()
		var defeated_boss: bool = enemy==active_boss
		if defeated_boss:
			active_boss = null
			tactical_map.boss = null
			if is_instance_valid(field_objectives):
				if encounter_boss_role=="final":
					boss_defeated += 1
				var probability := float(RunRules.PERMANENT_MINIBOSS_CHANCE if encounter_boss_role=="subchief" else RunRules.PERMANENT_BOSS_CHANCE)
				if loot_rng.randf()<probability:
					var reward: Dictionary = RunRules.roll_cache(loot_rng)
					reward["tier"] = maxi(1,int(reward["tier"]))
					reward["at"] = pos
					permanent_drops.append(reward)
				gear_notice = "CHEFE ABATIDO · PROCURE OS SUPRIMENTOS"
				player.resupply(2)
			elif mission_mode=="endless":
				survival_bosses += 1
				gear_notice = str(enemy.display_name())+" ABATIDO · CONCLUA A ONDA"
				player.resupply(2)
			else:
				boss_defeated += 1
				# The rare reward is usable now, but only extraction banks it.
				var reward_index := 5
				var reward_tier := 3
				player.set_rarity(reward_index,reward_tier)
				recovered_weapons.append({"weapon":reward_index,"tier":reward_tier})
				gear_notice = "CARCEREIRO ABATIDO · RIFLE ÉPICO"
				player.resupply(2)
			gear_notice_left = 5.0
			_update_hud()
		if enemy.kind=="bloater":
			fx.blast(pos)
			sound.play_at("explosion",pos,-11)
			if player.position.distance_to(pos)<105.0 and get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(pos,player.position,1)).is_empty():
				player.take_typed_damage(18.0,"blast")
		_roll_cash_drop(pos,"boss" if defeated_boss else enemy.kind)
func grenade() -> bool:
	if state!="active" or player.grenades<=0:
		return false
	player.grenades -= 1
	var target: Vector2 = player.position+player.facing*180.0
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position,target,1))
	if not wall.is_empty():
		target = wall["position"]-player.facing*8.0
	tactical_gear.grenade_effect(target,tactical_gear.grenade_id())
	_update_hud()
	return true

func cycle_grenade_type() -> void:
	if state!="active":
		return
	var id: String = tactical_gear.cycle_grenade()
	gear_notice = "GRANADA · "+str(TacticalGear.GRENADES[id]["name"]).to_upper()
	gear_notice_left = 2.0
	_update_hud()

func buy_deploy_turret() -> bool:
	if state!="active" or cash<TacticalGear.TURRET_PRICE or tactical_gear.turrets.size()>=TacticalGear.TURRET_CAP:
		return false
	var at: Vector2 = tactical_gear.placement()
	if not tactical_gear.deploy(at):
		gear_notice = "TORRE · SEM ESPAÇO LIVRE"
		gear_notice_left = 2.0
		_update_hud()
		return false
	cash -= TacticalGear.TURRET_PRICE
	gear_notice = "TORRE INSTALADA · %d DISPAROS" % TacticalGear.TURRET_AMMO
	gear_notice_left = 3.0
	sound.play_at("cash",player.position,-10.0)
	_update_hud()
	return true

func _hit_prop(body: Object,amount: float,force: Vector2=Vector2.ZERO) -> void:
	if not is_instance_valid(body):
		return
	environment_system.damage_electrical(body,amount)
	var destroyed: Dictionary = level.damage_prop(body,amount)
	if destroyed.is_empty():
		return
	var at: Vector2 = destroyed["at"]
	var material: String = destroyed["material"]
	var rect: Rect2 = destroyed["rect"]
	fx.emit(at,Vector2.ZERO,12,level.material_tint(material),110,0.4)
	fx.shatter(at,material,rect.size,force)
	if destroyed["kind"]=="barrel":
		pending_blasts.append(at)
		fx.ignite(at,level.is_inside(at))
	elif destroyed["kind"]=="glass":
		sound.play_at("glass_break",at,-15.0)
	elif destroyed["kind"] in ["door","barrier","barricade"]:
		sound.play_at("collision",at,-9)
	elif destroyed["kind"] in ["crate","furniture"]:
		_roll_cash_drop(at,str(destroyed["kind"]))
func _process_blasts() -> void:
	# Bounded queue, so chained barrels cannot recurse indefinitely.
	var count := 0
	while (not pending_blasts.is_empty() or not pending_grenade_blasts.is_empty()) and count<12:
		count += 1
		var from_grenade := not pending_grenade_blasts.is_empty()
		var at: Vector2 = pending_grenade_blasts.pop_front() if from_grenade else pending_blasts.pop_front()
		fx.blast(at)
		sound.play_at("explosion",at,-5)
		# Previously defeated bodies are visual only, with no score or loot.
		for entry in corpses:
			var corpse = entry["node"]
			if is_instance_valid(corpse) and float(entry["age"])<21.0:
				var center: Vector2 = corpse.global_position+corpse.art.civilian_body_offset()
				var distance := at.distance_to(center)
				if distance<=155.0 and distance>0.01 and get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,center,1)).is_empty():
					corpse.apply_corpse_impulse(at.direction_to(center)*lerpf(150.0,35.0,distance/155.0))
		for enemy in enemies.duplicate():
			if is_instance_valid(enemy) and enemy.position.distance_to(at)<=155.0:
				var cover: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,enemy.position,1))
				if cover.is_empty():
					var force_scale := lerpf(1.0,0.25,clampf(at.distance_to(enemy.position)/155.0,0.0,1.0))
					_damage(enemy,125.0*(Masteries.damage_factor(player.mastery_profile,"grenade") if from_grenade else 1.0),at.direction_to(enemy.position)*220.0*force_scale,false,"grenade" if from_grenade else "")
		# Snapshot exposure before changing cover, so damage order cannot
		# make one explosion pass through a barrier it just destroyed.
		var exposed: Array[Object] = []
		for body in level.damageables.keys():
			if is_instance_valid(body) and body.position.distance_to(at)<=155.0:
				var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,body.position,1))
				if hit.is_empty() or hit.get("collider")==body:
					exposed.append(body)
		for body in exposed:
			if is_instance_valid(body):
				var impulse: Vector2 = at.direction_to(body.position)*140.0*lerpf(1.0,0.25,clampf(at.distance_to(body.position)/155.0,0.0,1.0))
				_hit_prop(body,90.0,at.direction_to(body.position)*220.0)
				level.add_crate_impulse(body,impulse)
func _advance_corpses(delta: float) -> void:
	for i in range(corpses.size()-1,-1,-1):
		var entry: Dictionary = corpses[i]
		entry["age"] += delta
		if float(entry["age"])>=25.0:
			entry["node"].queue_free()
			corpses.remove_at(i)
		else:
			var body = entry["node"]
			var wet: bool = false
			if body.corpse_velocity.length_squared()>4.0:
				wet = float(atmosphere_layer.wetness)>0.45 and not level.is_inside(body.position)
			body.advance_corpse(delta,wet)
func set_environment_period(value: int) -> void:
	environment_system.set_period(value)
	lighting_refresh_left = 0.0
	_update_environment_lighting(1.0,level.is_inside(player.position))

func _build_lighting() -> void:
	ambient_light = CanvasModulate.new()
	ambient_light.color = Color(0.76,0.78,0.74)
	add_child(ambient_light)
	lamp = PointLight2D.new()
	lamp.texture = BEAM_TEXTURE
	lamp.texture_scale = 1.42
	lamp.energy = 0.32
	lamp.color = Color("#e0e9dd")
	_configure_soft_shadows(lamp)
	lamp.shadow_enabled = shadow_quality_enabled
	player.add_child(lamp)
	glow = PointLight2D.new()
	glow.texture = LIGHT_TEXTURE
	glow.texture_scale = 1.3
	glow.energy = 0.0
	glow.visible = false
	glow.color = Color("#ffd2a0")
	player.add_child(glow)
	for i in range(EnvironmentSystem.MAX_LOCAL_LIGHTS):
		var local_light := PointLight2D.new()
		local_light.texture = NEUTRAL_LIGHT
		_configure_soft_shadows(local_light)
		local_light.texture_scale = 2.0
		local_light.energy = 0.0
		local_light.visible = false
		add_child(local_light)
		fixture_light_pool.append(local_light)
		if i<3:
			scene_lights.append(local_light)
		else:
			extra_scene_lights.append(local_light)
	for i in range(2):
		var effect := PointLight2D.new()
		effect.texture = LIGHT_TEXTURE
		effect.texture_scale = 2.2
		effect.color = Color("#ffb370")
		effect.energy = 0.0
		effect.visible = false
		add_child(effect)
		blast_lights.append(effect)
	_update_environment_lighting(1.0,level.is_inside(player.position))

func _update_blast_lighting() -> void:
	var sources: Array[Dictionary] = []
	var limit := 2 if runtime_visual_tier>=2 else 1
	if fx.blasts.is_empty() and fx.fires.is_empty():
		for effect in blast_lights:
			if effect.visible:
				effect.visible = false
				effect.energy = 0.0
		return
	# Only visible-range explosions consume the two transient light slots.
	for index in range(fx.blasts.size()-1,-1,-1):
		var entry: Dictionary = fx.blasts[index]
		var point: Vector2 = entry["at"]
		if point.distance_squared_to(player.position)>=900.0*900.0 or not light_intersects_view(point,LIGHT_TEXTURE,2.9):
			continue
		var amount := clampf(float(entry["time"])/0.55,0.0,1.0)
		sources.append({"at":point,"energy":amount*amount*1.7,"scale":2.0+(1.0-amount)*0.9,"color":Color("#ffb370")})
		if sources.size()>=limit:
			break
	if sources.size()<limit:
		var nearby: Array[Dictionary] = []
		for fire in fx.fires:
			var point: Vector2 = fire["at"]
			if point.distance_squared_to(player.position)<900.0*900.0 and light_intersects_view(point,LIGHT_TEXTURE,1.45):
				nearby.append(fire)
		nearby.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return player.position.distance_squared_to(a["at"])<player.position.distance_squared_to(b["at"]))
		for fire in nearby:
			sources.append({"at":fire["at"],"energy":fx.fire_energy(float(fire["time"]),float(fire["age"])),"scale":1.45,"color":Color("#ffc179")})
			if sources.size()>=limit:
				break
	for i in range(blast_lights.size()):
		var effect: PointLight2D = blast_lights[i]
		effect.visible = i<sources.size()
		if not effect.visible:
			effect.energy = 0.0
			continue
		var source: Dictionary = sources[i]
		effect.position = source["at"]
		effect.energy = source["energy"]
		effect.texture_scale = source["scale"]
		effect.color = source["color"]

func _update_environment_lighting(delta: float,inside: bool) -> void:
	var outside := Color(0.81,0.84,0.80) if mission_mode!="operation" else Color(0.77,0.80,0.81)
	if mission_mode=="operation" and sector==2:
		outside = Color(0.70,0.73,0.80)
	var interior_tint := Color(0.51,0.55,0.58)
	var tint := Color("#d9e3e4")
	if level.chapter_layout:
		outside = [Color("#c3c2b0"),Color("#abb9c0"),Color("#c3b9a5"),Color("#b0c4c0")][campaign_stage]
		interior_tint = [Color("#777b71"),Color("#687880"),Color("#81776a"),Color("#6c827d")][campaign_stage]
		tint = [Color("#e0bd86"),Color("#b5d0e2"),Color("#f1c28c"),Color("#a7d7cb")][campaign_stage]
	elif level.open_campaign and campaign_stage>=5:
		outside = Color("#b0c1c7") if campaign_stage==5 else Color("#c6bba5")
		interior_tint = Color("#697a83") if campaign_stage==5 else Color("#827769")
		tint = Color("#b4d8e2") if campaign_stage==5 else Color("#e6c18d")
	# Exterior canvas tint no longer changes with the observer's room.
	# Local roof coverage shades each world fragment independently.
	var exterior_ambient: Color = environment_system.ambient_for(outside,interior_tint,false,weather.target_intensity)
	var interior_ambient: Color = environment_system.ambient_for(outside,interior_tint,true,weather.target_intensity)
	if is_instance_valid(spatial_ambient):
		spatial_ambient.set_ambient(exterior_ambient,interior_ambient)
		spatial_ambient.update_fixed_lighting(environment_system,tint,exterior_ambient,fixed_lighting_map and not fixed_lighting_reference and not spatial_ambient_reference and perf_scenario!="sem_luzes_dinamicas")
	var target_ambient := exterior_ambient.lerp(interior_ambient,0.38) if spatial_ambient_reference and inside else exterior_ambient
	var ambient_next := ambient_light.color.lerp(target_ambient,1.0-exp(-maxf(delta,0.0)*2.0))
	if delta>=1.0 or ambient_next.is_equal_approx(target_ambient):
		ambient_next = target_ambient
	if ambient_next!=ambient_light.color:
		ambient_light.color = ambient_next
	var target_energy: float = environment_system.lamp_energy(inside)
	var next_energy := lerpf(lamp.energy,target_energy,minf(1.0,delta*3.0))
	if absf(target_energy-next_energy)<0.001:
		next_energy = target_energy
	if lamp.energy!=next_energy:
		lamp.energy = next_energy
	var scale_value := 1.72 if environment_system.period==EnvironmentSystem.NIGHT else 1.42
	if lamp.texture_scale!=scale_value:
		lamp.texture_scale = scale_value
	var angle := lerp_angle(lamp.rotation,player.facing.angle(),minf(1.0,delta*13.0))
	if absf(angle_difference(angle,player.facing.angle()))<0.002:
		angle = player.facing.angle()
	if absf(angle_difference(lamp.rotation,angle))>0.0001:
		lamp.rotation = angle
	var shadow_on := shadow_quality_enabled and runtime_visual_tier>=2
	if lamp.shadow_enabled!=shadow_on:
		lamp.shadow_enabled = shadow_on
	if lamp.height!=0.35:
		lamp.height = 0.35
	lighting_refresh_left = maxf(0.0,lighting_refresh_left-delta)
	if lighting_refresh_left<=0.0:
		lighting_refresh_left = 0.15 if runtime_visual_tier>=2 else 0.30
		level.refresh_shadow_occluders(player.position,false,runtime_visual_tier if shadow_quality_enabled else 0)
		level.set_ambient_shadow(environment_system.projected_shadow(),environment_system.projected_shadow_alpha())
		var ranked: Array[Dictionary] = environment_system.nearest_fixtures(player.position,inside,int(Graphics.LIGHT_COUNT[runtime_visual_tier]),selected_fixtures)
		selected_fixtures = EnvironmentSystem.stable_slots(ranked,selected_fixtures)
		fixture_visibility.clear()
		for item in selected_fixtures:
			var at: Vector2 = item["at"]
			var room: Rect2 = item["room"]
			var same_room := inside and room.has_point(player.position)
			var blocked := false
			# Fixed rectangular-room light textures have spatial edge coverage.
			# Retain the legacy observer ray only for unsupported footprints
			# and the diagnostic reference.
			var spatial_room: bool = not room_light_reference and environment_system.room_light_textures.has(item["id"])
			if str(item["kind"])=="room" and not spatial_room and not same_room and at.distance_squared_to(player.position)>64.0:
				fixture_visibility_rays += 1
				blocked = not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position,at,1)).is_empty()
			fixture_visibility[item["id"]] = 0.24 if blocked else 1.0
	light_clock = fposmod(light_clock+delta,120.0)
	var pool: Array[PointLight2D] = fixture_light_pool
	local_shadow_index = -1
	for i in range(pool.size()):
		var fixture: PointLight2D = pool[i]
		var has_target := i<selected_fixtures.size()
		var cast_shadow := i==0 and shadow_quality_enabled and runtime_visual_tier==3
		if not has_target:
			# On tier reduction or leaving a source's range, fade the actual
			# anchor before hiding it. No target position is available.
			var faded := move_toward(fixture.energy,0.0,maxf(delta,0.0)*6.0)
			if fixture.energy!=faded:
				fixture.energy = faded
			var fading_visible := fixture.energy>0.005 and light_intersects_view(fixture.position,NEUTRAL_LIGHT,fixture.texture_scale)
			if fixture.visible!=fading_visible:
				fixture.visible = fading_visible
			var fading_shadow := fading_visible and cast_shadow and fixture.enabled
			if fixture.shadow_enabled!=fading_shadow:
				fixture.shadow_enabled = fading_shadow
			if fixture.shadow_enabled:
				local_shadow_index = 0
			continue
		var item: Dictionary = selected_fixtures[i]
		var new_position: Vector2 = item["at"]
		if fixture.position!=new_position:
			# Evaluate visibility against the OLD anchor until its energy
			# reaches zero; the next candidate may be outside the viewport.
			if fixture.energy>0.005 and delta<0.25:
				fixture.energy = move_toward(fixture.energy,0.0,maxf(delta,0.0)*6.0)
				fixture.visible = fixture.energy>0.005 and light_intersects_view(fixture.position,NEUTRAL_LIGHT,fixture.texture_scale)
				fixture.shadow_enabled = fixture.visible and cast_shadow and fixture.enabled
				if fixture.shadow_enabled:
					local_shadow_index = 0
				continue
			fixture.position = new_position
			fixture.energy = 0.0
		var baked: bool = spatial_ambient.fixed_active and spatial_ambient.fixed_ids.has(item["id"])
		var fixture_enabled := not baked and perf_scenario!="sem_luzes_dinamicas"
		if fixture.enabled!=fixture_enabled:
			fixture.enabled = fixture_enabled
		cast_shadow = cast_shadow and fixture.enabled
		var reach := 1.85 if str(item["kind"])=="room" else 2.35
		var visible_now := light_intersects_view(fixture.position,NEUTRAL_LIGHT,reach)
		if fixture.visible!=visible_now:
			fixture.visible = visible_now
		cast_shadow = fixture.visible and cast_shadow
		if fixture.shadow_enabled!=cast_shadow:
			fixture.shadow_enabled = cast_shadow
		if not fixture.visible:
			continue
		# Preserve the dynamic shadow caster and original normal/specular
		# lighting. The baked texture only shapes the fixed light footprint.
		var wanted_texture: Texture2D = environment_system.fixture_texture(item,room_light_reference)
		if wanted_texture!=null and fixture.texture!=wanted_texture:
			fixture.texture = wanted_texture
		var wanted_color: Color = environment_system.fixture_color(item,tint)
		if fixture.color!=wanted_color:
			fixture.color = wanted_color
		var wanted_scale := 1.85 if str(item["kind"])=="room" else 2.35
		if fixture.texture_scale!=wanted_scale:
			fixture.texture_scale = wanted_scale
		var wanted_height := 0.65 if str(item["kind"])=="room" else 0.42
		if fixture.height!=wanted_height:
			fixture.height = wanted_height
		var energy: float = environment_system.fixture_energy(item,light_clock)
		if not cast_shadow:
			energy *= float(fixture_visibility.get(item["id"],1.0))
		var wanted_energy := lerpf(fixture.energy,energy,minf(1.0,maxf(delta,0.0)*7.0))
		if absf(wanted_energy-energy)<0.002:
			wanted_energy = energy
		if absf(fixture.energy-wanted_energy)>0.001:
			fixture.energy = wanted_energy
		# Keep two shadow maps maximum: player's lamp plus nearest fixture.
		if cast_shadow:
			local_shadow_index = 0
func _collect() -> void:
	for i in range(permanent_drops.size()-1,-1,-1):
		if player.position.distance_to(permanent_drops[i]["at"])<42.0:
			var reward: Dictionary = permanent_drops.pop_at(i)
			recovered_weapons.append({"weapon":reward["weapon"],"tier":reward["tier"]})
			run_rare_count += 1
			boss_cache_count += 1
			player.grant_run_weapon(int(reward["weapon"]),int(reward["tier"]))
			gear_notice = "CAIXA RARA · EXTRAIA PARA GUARDAR "+str(Weapons.DATA[int(reward["weapon"])]["name"])
			gear_notice_left = 5.0
			sound.play_at("cash",player.position,-8)
			queue_redraw()
	for i in range(box_drops.size()-1,-1,-1):
		if collected_boxes.size()<Loot.MAX_SESSION and player.position.distance_to(box_drops[i]["at"])<42.0:
			var grade := int(box_drops[i]["grade"])
			collected_boxes.append(grade)
			box_drops.remove_at(i)
			gear_notice = "CAIXA "+Loot.GRADES[grade].to_upper()+" · EXTRAIA PARA ABRIR"
			gear_notice_left = 4.0
			sound.play_at("cash",player.position,-8)
			queue_redraw()
	for i in range(drops.size()-1,-1,-1):
		if player.position.distance_to(drops[i]["at"])<42.0:
			cash += int(drops[i]["amount"])
			sound.play_at("cash_pickup",player.position,-10)
			drops.remove_at(i)
			queue_redraw()
func _collect_cache() -> void:
	var item: Dictionary = level.cache_at(player.position)
	if item.is_empty():
		return
	var slot: String = item["kind"]
	if not recovered.has(slot):
		recovered.append(slot)
	player.set_equipment(slot,true)
	gear_notice = str(Profile.LABELS[slot])+" · extraia para guardar"
	gear_notice_left = 4.0
	sound.play_at("cash",player.position,-8)
func _collect_weapon_cache() -> void:
	var item: Dictionary = level.weapon_cache_at(player.position)
	if item.is_empty():
		return
	var index: int = item["weapon"]
	run_cache_count += 1
	if is_instance_valid(field_objectives):
		var run_tier := int(item.get("tier",0))
		var permanent := bool(item.get("permanent",false))
		player.grant_run_weapon(index,run_tier)
		if permanent:
			run_rare_count += 1
			recovered_weapons.append({"weapon":index,"tier":maxi(1,run_tier)})
		gear_notice = str(Weapons.DATA[index]["name"])+" · "+Weapons.TIERS[run_tier]+(" · RARA: EXTRAIA PARA GUARDAR" if permanent else " · SOMENTE NESTA MISSÃO")
		gear_notice_left = 5.0
		sound.play_at("cash",player.position,-8)
		return
	var tier: int = Weapons.roll_tier(rng,int(item["sector"]))
	recovered_weapons.append({"weapon":index,"tier":tier})
	player.set_rarity(index,tier)
	gear_notice = str(Weapons.DATA[index]["name"])+" · "+Weapons.TIERS[tier]+" · extraia para guardar"
	gear_notice_left = 5.0
	sound.play_at("cash",player.position,-8)
func _draw() -> void:
	if knife_flash>0.0 and is_instance_valid(player):
		draw_arc(player.position,RunRules.KNIFE_REACH*0.82,knife_angle-0.95,knife_angle+0.95,24,Color(0.84,0.91,0.90,knife_flash/0.16),4.0,true)
	for item in permanent_drops:
		var at: Vector2 = item["at"]
		draw_circle(at,27.0,Color(0.95,0.73,0.25,0.18))
		draw_texture_rect(BOX_ART,Rect2(at-Vector2(23,14),Vector2(46,28)),false,Color("#e9bd64"))
		draw_arc(at,30,0,TAU,32,Color("#e9bd64"),3.0,true)
	for item in box_drops:
		var at: Vector2 = item["at"]
		var tint: Color = Loot.COLORS[int(item["grade"])]
		draw_circle(at,21.0,Color(tint,0.16))
		var crate: Texture2D = ModernAtlas.crate_art(int(item["grade"]),BOX_ART)
		var extent := crate.get_size()*minf(38.0/crate.get_width(),25.0/crate.get_height())
		draw_texture_rect(crate,Rect2(at-extent*0.5,extent),false,Color.WHITE if crate!=BOX_ART else tint)
		draw_arc(at,23.0,0.0,TAU,24,Color(tint,0.8),1.5,true)
	for item in drops:
		var at: Vector2 = item["at"]
		draw_circle(at+Vector2(2,3),13.0,Color(0.02,0.04,0.02,0.55))
		draw_texture_rect(CASH_BUNDLE_ART,Rect2(at-Vector2(17,11),Vector2(34,22)),false)
		draw_arc(at,15.0,0.0,TAU,20,Color(0.59,0.78,0.42,0.55),1.2,true)
func _ability() -> void:
	if state!="active" or not player.activate_ability():
		return
	gear_notice = str(Classes.DATA[player.class_id]["ability"]).to_upper()+" · ATIVADO"
	gear_notice_left = 2.0
	fx.emit(player.position,Vector2.ZERO,10,Classes.DATA[player.class_id]["color"],55.0,0.35)
	_update_hud()

func _secondary_ability(slot: String) -> bool:
	if state!="active" or not player.can_activate_secondary(slot):
		return false
	var spec: Dictionary = Abilities.spec(player.class_id,slot)
	var rank: int = int(player.secondary_ranks[slot])
	var effect: String = str(spec["effect"])
	var exposed: Array = []
	var radius: float = 0.0
	if effect in ["slow","shock"]:
		radius = Abilities.radius(player.class_id,slot,rank)
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.dead and player.position.distance_squared_to(enemy.position)<=radius*radius and _weapon_link_clear(player.position,enemy.position):
				exposed.append(enemy)
		if exposed.is_empty():
			gear_notice = "HABILIDADE · SEM ALVO EXPOSTO"
			gear_notice_left = 1.5
			_update_hud()
			return false
	if not player.activate_secondary(slot,not exposed.is_empty()):
		return false
	var tint: Color = Classes.DATA[player.class_id]["color"]
	if effect in ["slow","shock"]:
		for enemy in exposed:
			if not is_instance_valid(enemy) or enemy.dead:
				continue
			if effect=="slow":
				enemy.apply_element("frost",mini(3,1+ceili(float(rank)/2.0)))
				fx.emit(enemy.position,Vector2.ZERO,4,Color("#8bdcff"),70.0,0.24)
			else:
				var direction: Vector2 = player.position.direction_to(enemy.position)
				_damage(enemy,Abilities.shock_damage(rank),direction*210.0)
		if tactical_gear.pulses.size()>=6:
			tactical_gear.pulses.pop_front()
		tactical_gear.pulses.append({"at":player.position,"radius":radius,"color":tint,"life":0.48})
		tactical_gear.queue_redraw()
	gear_notice = str(spec["name"]).to_upper()+" · ATIVADO"
	gear_notice_left = 2.0
	fx.emit(player.position,Vector2.ZERO,10,tint,55.0,0.35)
	_update_hud()
	return true

func _reload() -> void:
	if state=="active" and player.reload():
		_update_hud()
		sound.play_at(str(player.weapon_spec()["reload_sound"]),player.position,-9)
func _switch() -> void:
	if state=="active" and player.available_weapons.count(true)>1:
		player.switch_weapon()
		_update_hud()
func _set_action_input(enabled: bool) -> void:
	for button in hud_actions:
		button.set("touch_enabled",enabled)
		button.call("reset_touch")
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func toggle_pause() -> void:
	if state=="active":
		state = "paused"
		controls.reset()
		controls.enabled = false
		_set_action_input(false)
		feedback_layer.active = false
		feedback_layer.queue_redraw()
		sound.set_paused(true)
		result_text.text = "PAUSADO"
		action.text = "CONTINUAR"
		decline_revive.visible = mission_mode=="endless"
		overlay.show()
	elif state=="paused":
		state = "active"
		controls.enabled = true
		_set_action_input(true)
		feedback_layer.active = true
		feedback_layer.damage_left = 0.0
		decline_revive.hide()
		sound.set_paused(false)
		overlay.hide()
func _offer_revive() -> void:
	player.mark_downed()
	if not challenge_id.is_empty() or revive_used or int(Profile.read(profile_path)["tokens"])<=0:
		finish(false)
		return
	state = "revive_offer"
	controls.reset()
	controls.enabled = false
	_set_action_input(false)
	feedback_layer.active = false
	feedback_layer.queue_redraw()
	sound.set_paused(true)
	result_text.text = "SOLDADO ABATIDO\nUsar 1 token para reviver?"
	action.text = "REVIVER"
	decline_revive.show()
	overlay.show()
func _revive() -> void:
	if state!="revive_offer" or not challenge_id.is_empty():
		return
	if Profile.spend_revive(profile_path)!=OK:
		finish(false)
		return
	revive_used = true
	player.health = 65.0
	player.restore_after_revive()
	player.hit_guard = 2.5
	player.grenades = maxi(player.grenades,1)
	projectiles.shots.clear()
	state = "active"
	controls.enabled = true
	_set_action_input(true)
	feedback_layer.active = true
	feedback_layer.damage_left = 0.0
	decline_revive.hide()
	overlay.hide()
	sound.set_paused(false)
	_update_hud()
func finish(won: bool) -> void:
	if state=="finished":
		return
	if player.health<=0.0:
		player.mark_downed()
	state = "finished"
	tactical_gear.clear()
	player_projectiles.clear()
	pending_grenade_blasts.clear()
	decline_revive.hide()
	controls.reset()
	controls.enabled = false
	_set_action_input(false)
	feedback_layer.active = false
	feedback_layer.queue_redraw()
	sound.set_paused(true)
	if not challenge_id.is_empty():
		_finish_challenge(won)
		return
	var previous := Profile.read(profile_path)
	var first_clear: bool = won and Campaign.unlocked(previous,campaign_stage) and int(previous.get("campaign_stars_"+str(campaign_stage),0))==0
	var saved: bool = Profile.record(won,kills,cash,profile_path,recovered,recovered_weapons,earned_tokens,director.completed if mission_mode=="endless" else 0,boss_defeated,survival_bosses,campaign_stage,elapsed,player.health,collected_boxes,player.mastery_usage,difficulty_id,int(field_contracts.completed_count) if is_instance_valid(field_contracts) else 0)==OK
	result_text.text = ("EXTRAÇÃO CONCLUÍDA" if won else "MISSÃO FALHOU")+"\n%d ABATES   •   $ %d" % [kills,cash]+("" if saved else "\nFalha ao salvar")
	if saved:
		var mastery_reward := Masteries.bank(previous,player.mastery_usage)
		var gained := 0.0
		for track in Masteries.TRACKS:
			gained += Masteries.clean_points(player.mastery_usage.get(track,0.0),Masteries.MAX_RUN_POINTS)
		if gained>0.0:
			result_text.text += "\nMAESTRIAS · +%d PTS" % roundi(gained)
		if mastery_reward>0:
			result_text.text += "\nNOVOS NÍVEIS DE MAESTRIA · +%d PEÇAS" % mastery_reward
	if saved:
		var key_delta := Loot.keys(Profile.read(profile_path))-Loot.keys(previous)
		if key_delta>0:
			result_text.text += "\nCHAVES DE RECUPERAÇÃO · +%d" % key_delta
	if is_instance_valid(field_contracts) and field_contracts.completed_count>0:
		result_text.text += "\nCONTRATOS OPCIONAIS · %d/%d" % [field_contracts.completed_count,field_contracts.entries.size()]
	if not collected_boxes.is_empty():
		result_text.text += "\n%d CAIXA(S) %s" % [collected_boxes.size(),"GUARDADA(S) · ABRA NO MENU" if won and saved else "NÃO GUARDADA(S)"]
	if not recovered.is_empty():
		result_text.text += "\n%d EQUIPAMENTO(S) %s" % [recovered.size(),"RECUPERADO(S)" if won else "PERDIDO(S)"]
	if not recovered_weapons.is_empty():
		result_text.text += "\n%d ARMA(S) %s" % [recovered_weapons.size(),"EXTRAÍDA(S)" if won else "PERDIDA(S)"]
	if won and Campaign.valid(campaign_stage):
		result_text.text += "\nCAPÍTULO %02d · %d/3 ESTRELAS" % [campaign_stage+1,Campaign.stars(campaign_stage,elapsed,player.health)]
		if first_clear and saved:
			var reward: Dictionary = Campaign.STAGES[campaign_stage]
			result_text.text += "\nPRIMEIRA CONCLUSÃO · +$%d · +%d XP · +%d PEÇAS" % [reward["cash"],reward["xp"],reward["parts"]]
	if won and boss_defeated>0:
		result_text.text += "\nBÔNUS CARCEREIRO: +$150 · +150 XP · +5 PEÇAS"
	if mission_mode=="endless":
		result_text.text = "SOBREVIVÊNCIA ENCERRADA\n%d ONDAS · %d ABATES · %d TOKENS" % [director.completed,kills,earned_tokens]+("" if saved else "\nFalha ao salvar")
		var wave_parts := Balance.wave_parts(director.completed)
		if wave_parts>0:
			result_text.text += "\nONDAS CONCLUÍDAS · +%d PEÇAS" % wave_parts
		var banked := mini(survival_bosses,director.boss_reward())
		if banked>0:
			result_text.text += "\n%d ARAUTO(S) · +%d PEÇAS · +%d XP" % [banked,3*banked,100*banked]
	var bonus_eligible: bool = won or (mission_mode=="endless" and director.completed>0)
	var extra_cash := Difficulty.bonus(difficulty_id,cash,bonus_eligible)
	var extra_xp := Difficulty.bonus(difficulty_id,kills*5+(100 if won else 0),bonus_eligible)
	result_text.text += "\nDIFICULDADE · "+Difficulty.title(difficulty_id).to_upper()
	if saved and (extra_cash>0 or extra_xp>0):
		result_text.text += "\nBÔNUS · +$%d · +%d XP" % [extra_cash,extra_xp]
	action.text = "JOGAR NOVAMENTE"
	result_text.add_theme_color_override("font_color",Color("#efc17e") if won else Color("#ffaaa3"))
	UI.primary(action)
	overlay.show()
func _finish_challenge(won: bool) -> void:
	var success: bool = won and Challenges.cleared(challenge_id,director.completed,elapsed,player.health)
	var old := Profile.read(profile_path)
	var save_error: Error = Profile.record_daily(daily_day,difficulty_id,director.completed,elapsed,player.health,success,profile_path) if daily_day>=0 else Profile.record_challenge(challenge_id,difficulty_id,director.completed,elapsed,player.health,success,profile_path)
	var saved := save_error==OK
	var title: String = str(Challenges.value(challenge_id,"name","Desafio")).to_upper()
	result_text.text = title+"\n"+("DESAFIO CONCLUÍDO" if success else "DESAFIO ENCERRADO")+"\n%d / %d ONDAS · %d:%02d" % [director.completed,int(Challenges.value(challenge_id,"waves",0)),floori(elapsed/60.0),int(elapsed)%60]
	result_text.text += "\n"+Difficulty.title(difficulty_id).to_upper()
	if daily_day>=0:
		result_text.text += "\nDIÁRIO · "+Daily.day_label(daily_day)
	if saved:
		var current := Profile.read(profile_path)
		result_text.text += "\n+$%d · +%d XP · +%d PEÇAS" % [int(current["cash"])-int(old["cash"]),int(current["xp"])-int(old["xp"]),int(current["parts"])-int(old["parts"])]
		if success:
			var best_key := "challenge_daily_time_"+difficulty_id if daily_day>=0 else Challenges.record_key(challenge_id,difficulty_id,"time")
			var best := float(current[best_key])
			if best>0.0 and (daily_day<0 or int(current["challenge_daily_claimed_day"])==daily_day):
				result_text.text += "\nRECORDE · %d:%02d" % [floori(best/60.0),int(best)%60]
	else:
		result_text.text += "\nFalha ao salvar"
	action.text = "JOGAR NOVAMENTE"
	result_text.add_theme_color_override("font_color",Color("#efc17e") if success else Color("#ffaaa3"))
	UI.primary(action)
	overlay.show()
func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	feedback_layer = Feedback.new()
	feedback_layer.player = player
	feedback_layer.camera = camera
	canvas.add_child(feedback_layer)
	player.damaged.connect(feedback_layer.notify_damage)
	if mission_mode=="endless":
		player.damaged.connect(director.track_damage)
	controls = Controls.new()
	canvas.add_child(controls)
	# Reference-driven compact HUD. Real live values only.
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#24272c")
	bar_bg.set_corner_radius_all(4)
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("#b33b42")
	health_fill.set_corner_radius_all(4)
	var top := PanelContainer.new()
	player_panel = top
	canvas.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(12,202)
	top.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var col := VBoxContainer.new()
	top.add_child(col)
	col.add_theme_constant_override("separation",2)
	health_label = _hud_icon_label(col,ModernAtlas.modern_or("hud_health",HEALTH_ICON),"",16,Color("#eeeeea"))
	health_bar = ProgressBar.new()
	health_bar.max_value = 100
	health_bar.show_percentage = false
	health_bar.custom_minimum_size = Vector2(174,5)
	health_bar.add_theme_stylebox_override("fill",health_fill)
	health_bar.add_theme_stylebox_override("background",bar_bg)
	col.add_child(health_bar)
	energy_label = _hud_label(col,"ENERGIA",12,Color("#9fdce9"))
	energy_bar = ProgressBar.new()
	energy_bar.max_value = Abilities.MAX_ENERGY
	energy_bar.show_percentage = false
	energy_bar.custom_minimum_size = Vector2(174,4)
	var energy_fill := StyleBoxFlat.new()
	energy_fill.bg_color = Color("#58b8cf")
	energy_fill.set_corner_radius_all(3)
	energy_bar.add_theme_stylebox_override("fill",energy_fill)
	energy_bar.add_theme_stylebox_override("background",bar_bg)
	col.add_child(energy_bar)
	hud_vest = _hud_icon_label(col,ModernAtlas.modern_or("hud_shield",VEST_ICON),"",14,Color("#a6dafa"))
	gear_label = _hud_label(col,"",12,Color("#a6c5dc"))
	hud_time = _hud_label(col,"00:00",22,Color.WHITE)
	stats = _hud_label(col,"",13,Color("#c1c1be"))
	objective_panel = PanelContainer.new()
	objective_panel.add_theme_stylebox_override("panel",UI.frame(Color(0.04,0.05,0.06,0.72),Color(0.52,0.42,0.31,0.8),5.0))
	canvas.add_child(objective_panel)
	objective_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	objective_panel.offset_left = -260
	objective_panel.offset_right = 260
	objective_panel.offset_top = 12
	objective = Label.new()
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size",16)
	objective.add_theme_color_override("font_color",UI.GOLD)
	objective_panel.add_child(objective)
	tactical_map = TacticalMap.new()
	tactical_map.level = level
	tactical_map.player = player
	tactical_map.mission = self
	tactical_map.mission_mode = mission_mode
	tactical_map.vip = vip
	tactical_map.devices = devices
	tactical_map.operation = operation
	tactical_map.field_objectives = field_objectives
	canvas.add_child(tactical_map)
	tactical_map.position = Vector2(12,12)
	tactical_map.size = Vector2(184,184)
	var resources := VBoxContainer.new()
	canvas.add_child(resources)
	resources.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	resources.offset_left = -265
	resources.offset_right = -75
	resources.offset_top = 12
	var resource_frame := PanelContainer.new()
	resource_frame.add_theme_stylebox_override("panel",UI.skin("panel",8.0))
	resources.add_child(resource_frame)
	var resource_col := VBoxContainer.new()
	resource_col.add_theme_constant_override("separation",2)
	resource_frame.add_child(resource_col)
	hud_cash = _hud_icon_label(resource_col,ModernAtlas.modern_or("currency_credit",CASH_ICON),"",21,Color("#e6e6df"))
	hud_boxes = _hud_icon_label(resource_col,ModernAtlas.modern_or("crate_basic",CRATE_ICON),"",13,Color("#5cdbef"))
	hud_cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_boxes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ignore_hud_input(resources)
	_hud_action(canvas,"pause","Menu",Vector2(-64,12),Vector2(52,52),Control.PRESET_TOP_RIGHT,toggle_pause)
	boss_panel = VBoxContainer.new()
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -230
	boss_panel.offset_right = 230
	boss_panel.offset_top = 62
	boss_title = _hud_label(boss_panel,"",18,Color("#ffad92"))
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_health = ProgressBar.new()
	boss_health.custom_minimum_size = Vector2(460,10)
	boss_health.show_percentage = false
	boss_health.add_theme_stylebox_override("background",bar_bg.duplicate())
	boss_health.add_theme_stylebox_override("fill",health_fill.duplicate())
	boss_panel.add_child(boss_health)
	boss_panel.hide()
	weapon_panel = PanelContainer.new()
	weapon_panel.add_theme_stylebox_override("panel",UI.skin("panel",8.0))
	canvas.add_child(weapon_panel)
	weapon_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	weapon_panel.offset_left = -116
	weapon_panel.offset_right = 116
	weapon_panel.offset_top = -116
	weapon_panel.offset_bottom = -22
	hud_slots = HUDSlots.new()
	canvas.add_child(hud_slots)
	hud_slots.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hud_slots.offset_left = -100
	hud_slots.offset_right = 100
	hud_slots.offset_top = -19
	hud_slots.offset_bottom = -3
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation",0)
	weapon_panel.add_child(right)
	weapon_label = _hud_label(right,"",14,UI.GOLD)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_icon = TextureRect.new()
	weapon_icon.custom_minimum_size = Vector2(180,33)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(weapon_icon)
	ammo_text = _hud_label(right,"",22,Color("#f5e9c6"))
	ammo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reload_bar = ProgressBar.new()
	reload_bar.max_value = 1.0
	reload_bar.show_percentage = false
	reload_bar.custom_minimum_size.y = 5.0
	reload_bar.add_theme_stylebox_override("background",bar_bg)
	reload_bar.add_theme_stylebox_override("fill",health_fill.duplicate())
	right.add_child(reload_bar)
	# The two arrows and the ammo/reload button flank the bottom weapon slot.
	var actions := HBoxContainer.new()
	action_bar = actions
	canvas.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	actions.offset_left = -174
	actions.offset_right = 174
	actions.offset_top = -61
	actions.offset_bottom = -9
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	previous_weapon_button = _hud_action(canvas,"previous","Arma anterior",Vector2(-180,-68),Vector2(58,58),Control.PRESET_CENTER_BOTTOM,_previous_weapon)
	next_weapon_button = _hud_action(canvas,"next","Próxima arma",Vector2(122,-68),Vector2(58,58),Control.PRESET_CENTER_BOTTOM,_switch)
	reload_button = _hud_action(canvas,"reload","Recarregar",Vector2(-90,-294),Vector2(72,72),Control.PRESET_BOTTOM_RIGHT,_reload)
	grenade_button = _hud_action(canvas,"grenade","Granada",Vector2(-302,-205),Vector2(76,76),Control.PRESET_BOTTOM_RIGHT,grenade)
	interact_button = _hud_action(canvas,"action","Interagir",Vector2(20,-294),Vector2(72,72),Control.PRESET_BOTTOM_LEFT,interact)
	ability_button = _hud_action(canvas,"ability","Habilidade",Vector2(244,-205),Vector2(76,76),Control.PRESET_BOTTOM_LEFT,_ability)
	secondary_buttons["tactical"] = _hud_action(canvas,"class_tactical","Habilidade tática",Vector2(244,-287),Vector2(76,76),Control.PRESET_BOTTOM_LEFT,_secondary_ability.bind("tactical"))
	secondary_buttons["support"] = _hud_action(canvas,"class_support","Habilidade de suporte",Vector2(332,-287),Vector2(76,76),Control.PRESET_BOTTOM_LEFT,_secondary_ability.bind("support"))
	if is_instance_valid(field_objectives):
		knife_button = _hud_action(canvas,"knife","Faca",Vector2(145,-287),Vector2(76,76),Control.PRESET_BOTTOM_LEFT,melee)
	ammo_buy_button = _hud_action(canvas,"buy_ammo","Comprar munição",Vector2(209,-92),Vector2(72,72),Control.PRESET_CENTER_BOTTOM,buy_ammo)
	grenade_buy_button = _hud_action(canvas,"buy_grenade","Comprar granada",Vector2(-202,-294),Vector2(72,72),Control.PRESET_BOTTOM_RIGHT,buy_grenade)
	ammo_buy_label = _hud_supply_label(canvas,Vector2(175,-119))
	grenade_buy_label = _hud_supply_label(canvas,Vector2(-236,-320),Control.PRESET_BOTTOM_RIGHT)
	premium_buy_button = _hud_action(canvas,"buy_premium","Reforço de dano",Vector2(-281,-92),Vector2(72,72),Control.PRESET_CENTER_BOTTOM,buy_premium)
	premium_buy_label = _hud_supply_label(canvas,Vector2(-315,-119))
	crate_summary_button = _hud_action(canvas,"crates","Caixas da missão",Vector2(-65,83),Vector2(52,52),Control.PRESET_TOP_RIGHT,show_crate_summary)
	grenade_select_button = _hud_action(canvas,"grenade_type","Alternar granada",Vector2(-65,145),Vector2(52,52),Control.PRESET_TOP_RIGHT,cycle_grenade_type)
	turret_button = _hud_action(canvas,"turret","Comprar e instalar torre",Vector2(-65,207),Vector2(52,52),Control.PRESET_TOP_RIGHT,buy_deploy_turret)
	gear_panel = PanelContainer.new()
	canvas.add_child(gear_panel)
	gear_panel.add_theme_stylebox_override("panel",UI.frame(Color(0.04,0.055,0.06,0.88),Color("#779084"),8.0))
	gear_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	gear_panel.offset_left = -255
	gear_panel.offset_right = 255
	gear_panel.offset_top = -190
	gear_panel.offset_bottom = -150
	var notice := Label.new()
	notice.name = "Notice"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_font_size_override("font_size",16)
	gear_panel.add_child(notice)
	gear_panel.hide()
	for panel in [player_panel,objective_panel,weapon_panel,boss_panel,gear_panel]:
		_ignore_hud_input(panel)
	overlay = ColorRect.new()
	overlay.color = Color(0.03,0.04,0.035,0.93)
	canvas.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 400
	list.add_theme_constant_override("separation",18)
	center.add_child(list)
	result_text = Label.new()
	result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_text.add_theme_font_size_override("font_size",30)
	list.add_child(result_text)
	action = _button(list,"CONTINUAR",func():
		if state=="paused":
			toggle_pause()
		elif state=="revive_offer":
			_revive()
		else:
			preload("res://systems/scene_loader.gd").go(get_tree(),scene_file_path))
	if Graphics.diagnostic_enabled(profile_path) or OS.get_cmdline_user_args().has("--perf-overlay"):
		_button(list,"DIAGNÓSTICO DE DESEMPENHO",_perf_dialog)
	decline_revive = _button(list,"ENCERRAR PARTIDA",func(): finish(false))
	decline_revive.hide()
	_button(list,"MAPA DA CAMPANHA" if Campaign.valid(campaign_stage) else "MENU",func():
		if state=="revive_offer" or (state=="paused" and mission_mode=="endless"):
			finish(false)
		get_tree().change_scene_to_file("res://scenes/campaign.tscn" if Campaign.valid(campaign_stage) else ("res://scenes/challenges.tscn" if not challenge_id.is_empty() else "res://scenes/menu.tscn")))
	overlay.hide()
func _hud_frame(texture: Texture2D,margin: int) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = texture
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		skin.set_texture_margin(side,16.0)
		skin.set_content_margin(side,float(margin))
	return skin

func _hud_supply_label(parent: Node,offset: Vector2,preset: int=Control.PRESET_CENTER_BOTTOM) -> Label:
	var label := Label.new()
	parent.add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.offset_left = offset.x
	label.offset_right = offset.x+140
	label.offset_top = offset.y
	label.offset_bottom = offset.y+26
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",14)
	label.add_theme_color_override("font_color",Color("#b9e9ff"))
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	label.add_theme_constant_override("outline_size",5)
	return label

func _hud_icon_label(parent: Control,icon: Texture2D,value: String,points: int,tint: Color) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	parent.add_child(row)
	var art := TextureRect.new()
	art.texture = icon
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(22,22)
	art.modulate = tint
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var label := _hud_label(row,value,points,tint)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func ammo_offer() -> Dictionary:
	var index: int = player.weapon
	var cap := int(Weapons.DATA[index]["reserve"])*2
	var count := clampi(cap-player.reserves[index],0,int(player.weapon_spec()["capacity"])*2)
	var unit_price := 2 if int(Weapons.DATA[index]["family"])==2 or index>=5 else 1
	return {"count":count,"price":count*unit_price}

func buy_ammo() -> bool:
	if state!="active":
		return false
	var offer := ammo_offer()
	if int(offer["count"])<=0 or cash<int(offer["price"]):
		return false
	cash -= int(offer["price"])
	player.reserves[player.weapon] += int(offer["count"])
	sound.play_at("cash",player.position,-10)
	_update_hud()
	return true

func premium_offer() -> Dictionary:
	var capacity := int(player.weapon_spec()["capacity"])
	var count := clampi(capacity*4-int(premium_rounds.get(player.weapon,0)),0,capacity*2)
	var base := 2 if int(Weapons.DATA[player.weapon]["family"])==2 or player.weapon>=5 else 1
	return {"count":count,"price":count*base*3}

func buy_premium() -> bool:
	if state!="active":
		return false
	var offer := premium_offer()
	if int(offer["count"])<=0 or cash<int(offer["price"]):
		return false
	cash -= int(offer["price"])
	premium_rounds[player.weapon] = int(premium_rounds.get(player.weapon,0))+int(offer["count"])
	sound.play_at("cash",player.position,-10)
	_update_hud()
	return true

func show_crate_summary() -> void:
	if state!="active":
		return
	gear_notice = "CAIXAS %d · RARAS %d · EQUIPAMENTOS EXTRAÍVEIS %d" % [run_cache_count+collected_boxes.size()+boss_cache_count,run_rare_count,recovered_weapons.size()+recovered.size()]
	gear_notice_left = 4.0
	_update_hud()

func buy_grenade() -> bool:
	if state!="active" or cash<GRENADE_PRICE or player.grenades>=player.grenade_capacity():
		return false
	cash -= GRENADE_PRICE
	player.grenades += 1
	sound.play_at("cash",player.position,-10)
	_update_hud()
	return true

func _hud_label(parent: Control,value: String,points: int,tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.95))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _hud_action(parent: Node,symbol: String,hint: String,offset: Vector2,extent: Vector2,preset: int,callback: Callable) -> Button:
	var button = TouchAction.new()
	button.text = ""
	button.symbol = symbol
	button.tooltip_text = hint
	parent.add_child(button)
	button.set_anchors_and_offsets_preset(preset)
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x+extent.x
	button.offset_bottom = offset.y+extent.y
	button.pressed.connect(callback)
	hud_actions.append(button)
	return button

func _previous_weapon() -> void:
	if state!="active" or player.available_weapons.count(true)<2:
		return
	player.switch_weapon(-1)
	_update_hud()

func _ignore_hud_input(node: Node) -> void:
	if node is BaseButton:
		return
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_hud_input(child)

func _button(parent: Control,value: String,callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(120,50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",18)
	for entry in [["normal",Color("#181c22"),Color("#656a72")],["hover",Color("#283039"),Color("#7fa7c1")],["pressed",Color("#4c2429"),Color("#c75a5d")],["disabled",Color("#17191b"),Color("#393d43")]]:
		var style := StyleBoxFlat.new()
		style.bg_color = entry[1]
		style.border_color = entry[2]
		style.set_border_width_all(1)
		style.border_width_bottom = 3
		style.set_corner_radius_all(3)
		button.add_theme_stylebox_override(entry[0],style)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
func _update_hud() -> void:
	boss_panel.visible = is_instance_valid(active_boss) and not active_boss.dead
	if boss_panel.visible:
		boss_title.text = "%s%s · FASE %d/3" % ["SUBCHEFE · " if encounter_boss_role=="subchief" else "CHEFE FINAL · " if encounter_boss_role=="final" else "",active_boss.display_name(),active_boss.phase]
		boss_health.max_value = active_boss.max_health
		boss_health.value = active_boss.health
	stats.text = "SUBÚRBIO · %d/3   |   $%d   |   %d ABATES" % [sector+1,cash,kills]
	if mission_mode=="operation":
		stats.text = "%s  %d/3  |  $%d  |  %d ABATES" % [["RESIDENCIAL","DEPÓSITO","QUARENTENA"][sector],sector+1,cash,kills]
	if Campaign.valid(campaign_stage):
		stats.text = "CAP %02d · SETOR %d/3 · $%d · %d ABATES" % [campaign_stage+1,sector+1,cash,kills]
	health_label.text = "%d / 100" % ceili(player.health)
	health_bar.modulate = Color("#e78779") if player.health<=25.0 else Color.WHITE
	health_bar.value = player.health
	energy_bar.value = player.ability_energy
	energy_label.text = "ENERGIA %d / %d" % [floori(player.ability_energy),int(Abilities.MAX_ENERGY)]
	objective.text = ("SIGA UMA PASSAGEM LIBERADA" if sector<2 else "ALCANCE A EXTRAÇÃO") if sector_clear else "Elimine infectados  %d / %d" % [sector_kills,QUOTAS[sector]]
	if mission_mode=="endless":
		stats.text = "SOBREVIVÊNCIA · ONDA %d · %d TOKENS" % [director.wave,earned_tokens]
		objective.text = "Próxima onda em %.1fs" % director.rest if director.rest>0.0 else "Elimine infectados %d / %d" % [sector_kills,_quota()]
		if director.is_boss_wave() and director.rest<=0.0:
			objective.text = "ONDA DE CHEFE · %d / %d" % [sector_kills,_quota()]
	elif mission_mode=="rescue":
		if not vip.released:
			objective.text = "Localize e libere o VIP" if sector==2 else objective.text
		else:
			objective.text = "Proteja o VIP · Vida %d%%" % ceili(vip.health)
	if mission_mode=="operation":
		objective.text = operation.instruction(sector)
	var device_instruction: String = devices.instruction(sector,sector_clear,sector_kills,QUOTAS[sector])
	if not device_instruction.is_empty():
		objective.text = device_instruction
	if is_instance_valid(field_objectives):
		stats.text = "CAP %02d · %d/3 OBJETIVOS · $%d · %d ABATES" % [campaign_stage+1,field_objectives.completed(),cash,kills]
		objective.text = field_objectives.instruction(player.position,sector_kills)
		if is_instance_valid(field_contracts) and field_objectives.active<0 and not field_objectives.can_extract():
			if field_contracts.active>=0:
				objective.text += "\nCONTRATO OPCIONAL · %ds" % ceili(field_contracts.remaining)
			elif field_contracts.nearest(player.position)>=0:
				objective.text += "\nCONTRATO PRÓXIMO · INTERAJA"
		if field_objectives.can_extract() and is_instance_valid(vip):
			objective.text = "LIBERE O SOBREVIVENTE" if not vip.released else "ESCOLTE O VIP · VIDA %d%%" % ceili(vip.health)
	hud_cash.text = "$ %d" % cash
	hud_boxes.text = "CAIXAS %d · RARAS %d" % [run_cache_count+collected_boxes.size()+boss_cache_count,run_rare_count] if is_instance_valid(field_objectives) else "CAIXAS %d" % [run_cache_count+collected_boxes.size()]
	hud_time.text = "%02d:%02d" % [floori(elapsed/60.0),int(elapsed)%60]
	if not is_instance_valid(field_objectives):
		stats.text = "%d ABATES · Nv.%d" % [kills,operator_level] if mission_mode!="endless" else "ONDA %d · %d TOKENS" % [director.wave,earned_tokens]
	if not challenge_id.is_empty():
		stats.text = "%s · %d/%d" % [str(Challenges.value(challenge_id,"name","")).to_upper(),mini(director.wave,int(Challenges.value(challenge_id,"waves",1))),int(Challenges.value(challenge_id,"waves",1))]
		if daily_day>=0:
			stats.text = "DIÁRIO · %d/%d ONDAS" % [mini(director.wave,int(Challenges.value(challenge_id,"waves",1))),int(Challenges.value(challenge_id,"waves",1))]
			objective.text += "\n"+str(Daily.value(daily_day,"name","")).to_upper()
		if is_instance_valid(special_encounter):
			objective.text += "\n"+special_encounter.instruction()
		var time_limit := float(Challenges.value(challenge_id,"seconds",0.0))
		if time_limit>0.0:
			var left := ceili(maxf(0.0,time_limit-elapsed))
			objective.text += "\nTEMPO RESTANTE · %d:%02d" % [floori(float(left)/60.0),left%60]
	if difficulty_id!="normal":
		stats.text += " · "+Difficulty.title(difficulty_id).to_upper()
		if mission_mode=="endless" and not director.modifier().is_empty():
			objective.text += "\nONDA ESPECIAL · "+str(Difficulty.MOD_DATA[director.modifier()]["name"]).to_upper()
	weapon_label.text = "%s +%d" % [Weapons.DATA[player.weapon]["name"],player.weapon_ranks[player.weapon]]
	var equipped_mod := str(player.weapon_spec().get("element",""))
	if equipped_mod in ["fire","frost"]:
		weapon_label.text += " · "+("FOGO" if equipped_mod=="fire" else "GELO")
	weapon_label.add_theme_color_override("font_color",Weapons.COLORS[player.weapon_tiers[player.weapon]])
	ammo_text.text = "%02d / %d" % [player.magazines[player.weapon],player.reserves[player.weapon]]
	hud_slots.call("sync",player.available_weapons,player.weapon)
	var single_weapon: bool = player.available_weapons.count(true)<2
	previous_weapon_button.disabled = single_weapon
	next_weapon_button.disabled = single_weapon
	if displayed_weapon!=player.weapon:
		displayed_weapon = player.weapon
		weapon_icon.texture = Weapons.preview_texture(player.weapon)
	ammo_text.add_theme_color_override("font_color",Color("#ff9884") if player.magazines[player.weapon]<=2 else UI.TEXT)
	var reloading: bool = player.reload_left>0.0
	reload_bar.visible = reloading
	reload_bar.value = clampf(1.0-player.reload_left/float(player.weapon_spec()["reload"]),0.0,1.0) if reloading else 0.0
	reload_button.tooltip_text = "Recarregando" if reloading else "Recarregar"
	reload_button.set("counter","..." if reloading else str(player.reserves[player.weapon]))
	reload_button.set("progress",reload_bar.value if reloading else 0.0)
	reload_button.queue_redraw()
	reload_button.disabled = reloading or player.reserves[player.weapon]<=0 or player.magazines[player.weapon]>=int(player.weapon_spec()["capacity"])
	var grenade_spec: Dictionary = TacticalGear.GRENADES[tactical_gear.grenade_id()]
	grenade_button.tooltip_text = "%s · %d cargas" % [grenade_spec["name"],player.grenades]
	grenade_select_button.set("counter",str(grenade_spec["short"]))
	grenade_select_button.tooltip_text = "Alternar granada · "+str(grenade_spec["name"])
	grenade_select_button.queue_redraw()
	turret_button.disabled = cash<TacticalGear.TURRET_PRICE or tactical_gear.turrets.size()>=TacticalGear.TURRET_CAP
	turret_button.tooltip_text = "Instalar torre · $%d · %d/%d ativas" % [TacticalGear.TURRET_PRICE,tactical_gear.turrets.size(),TacticalGear.TURRET_CAP]
	turret_button.set("counter","$%d" % TacticalGear.TURRET_PRICE)
	turret_button.queue_redraw()
	grenade_button.set("counter",str(player.grenades))
	grenade_button.disabled = player.grenades<=0
	grenade_button.queue_redraw()
	if is_instance_valid(knife_button):
		knife_button.disabled = knife_left>0.0
		knife_button.tooltip_text = "Faca (ilimitada)"
		knife_button.set("counter","∞")
		knife_button.set("progress",1.0-knife_left/RunRules.KNIFE_COOLDOWN if knife_left>0.0 else 0.0)
		knife_button.queue_redraw()
	hud_vest.text = "COLETE %d%%" % roundi(player.slot_protection("vest")*100.0) if player.equipment.get("vest",false) else "SEM COLETE"
	gear_label.text = "FÍS %d%% · EXP %d%% · QUÍ %d%%" % [roundi(player.damage_reduction()*100.0),roundi(player.damage_reduction("blast")*100.0),roundi(player.damage_reduction("chemical")*100.0)]
	var offer := ammo_offer()
	ammo_buy_button.disabled = int(offer["count"])<=0 or cash<int(offer["price"])
	ammo_buy_label.text = "MUNIÇÃO %d · $%d" % [offer["count"],offer["price"]] if int(offer["count"])>0 else "MUNIÇÃO CHEIA"
	grenade_buy_button.disabled = cash<GRENADE_PRICE or player.grenades>=player.grenade_capacity()
	grenade_buy_label.text = "GRANADA +1 · $%d" % GRENADE_PRICE if player.grenades<player.grenade_capacity() else "GRANADAS CHEIAS"
	ammo_buy_button.queue_redraw()
	grenade_buy_button.set("counter","%d/%d" % [player.grenades,player.grenade_capacity()])
	grenade_buy_button.queue_redraw()
	var premium_deal := premium_offer()
	var premium_count := int(premium_rounds.get(player.weapon,0))
	premium_buy_button.disabled = int(premium_deal["count"])<=0 or cash<int(premium_deal["price"])
	premium_buy_button.set("selected",premium_count>0)
	premium_buy_button.set("counter",str(premium_count))
	premium_buy_label.text = "DANO+ %d · $%d" % [premium_deal["count"],premium_deal["price"]] if int(premium_deal["count"])>0 else "DANO+ CHEIO"
	premium_buy_button.queue_redraw()
	crate_summary_button.set("counter",str(run_cache_count+collected_boxes.size()+boss_cache_count))
	crate_summary_button.queue_redraw()
	gear_panel.visible = gear_notice_left>0.0
	if gear_panel.visible:
		gear_panel.get_node("Notice").text = gear_notice
	ability_button.tooltip_text = "%.1fs ATIVO" % player.ability_left if player.ability_left>0.0 else ("%ds" % ceili(player.ability_cooldown) if player.ability_cooldown>0.0 else str(Classes.DATA[player.class_id]["ability"]).to_upper())
	ability_button.disabled = not player.can_activate_ability()
	ability_button.set("counter",str(ceili(player.ability_cooldown)) if player.ability_cooldown>0.0 else "")
	ability_button.set("progress",player.ability_energy/Abilities.MAX_ENERGY)
	ability_button.queue_redraw()
	for slot in Abilities.SLOTS:
		var button: Button = secondary_buttons[slot]
		var spec: Dictionary = Abilities.spec(player.class_id,slot)
		var rank: int = int(player.secondary_ranks[slot])
		var remaining: float = float(player.secondary_cooldowns[slot])
		button.disabled = not player.can_activate_secondary(slot)
		button.tooltip_text = "%s · %d energia%s" % [spec["name"],int(spec["cost"])," · TREINAMENTO NECESSÁRIO" if rank<=0 else ""]
		button.set("counter","—" if rank<=0 else (str(ceili(remaining)) if remaining>0.0 else str(spec["short"])))
		button.set("selected",float(player.secondary_left[slot])>0.0)
		button.set("progress",clampf(1.0-remaining/float(spec["cooldown"]),0.0,1.0) if rank>0 else 0.0)
		button.queue_redraw()
