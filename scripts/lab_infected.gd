extends CharacterBody2D
class_name LabInfected

signal attack_landed(amount: int)
signal defeated
const RADIUS := 15.0
const MAX_HEALTH := 72
const SPEED := 94.0
const ATTACK_RANGE := 48.0
const ATTACK_WINDUP := 0.36
const ATTACK_RECOVERY := 0.85
const DAMAGE := 12
var health := MAX_HEALTH
var family := "common"
var max_health := MAX_HEALTH
var move_speed := SPEED
var attack_damage := DAMAGE
var attack_windup := ATTACK_WINDUP
var attack_recovery := ATTACK_RECOVERY
var hit_stun := 0.17
var stagger_force := 125.0
var body_scale := 1.0
var body_tint := Color.WHITE
var attack_range := ATTACK_RANGE
var locomotion: Dictionary = EnemyProfiles.PROFILES["common"]
var moving := false
var behavior: Dictionary = EnemyProfiles.BEHAVIOR["common"]
var approach_side := 1.0
var direct_route_left := 0.0
var routed_to_flank := false
var route_revision := -1
var separation := Vector2.ZERO
var blocked_time := 0.0
var stuck_replans := 0
var attack_misses := 0

func configure_family(kind: String) -> void:
	assert(not is_inside_tree())
	assert(EnemyProfiles.PROFILES.has(kind),"Unregistered enemy family")
	family = kind
	behavior = EnemyProfiles.BEHAVIOR[kind]
	locomotion = EnemyProfiles.PROFILES.get(kind,EnemyProfiles.PROFILES["common"])
	match kind:
		"runner":
			max_health = 48
			move_speed = 158.0
			attack_damage = 8
			attack_windup = 0.28
			attack_recovery = 0.65
			body_scale = 0.91
			body_tint = Color(1.0,0.83,0.66)
		"brute":
			max_health = 144
			move_speed = 64.0
			attack_damage = 24
			attack_windup = 0.58
			attack_recovery = 1.30
			body_scale = 1.28
			body_tint = Color(0.76,0.85,0.91)
			hit_stun = 0.08
			stagger_force = 55.0
			attack_range = 54.0
		"limper":
			max_health = 62
			body_tint = Color(0.90,0.97,0.76)
		"dragger":
			max_health = 84
			attack_damage = 15
			body_tint = Color(0.85,0.89,0.72)
		"crawler":
			max_health = 45
			attack_damage = 9
			attack_range = 40.0
			body_tint = Color(0.90,0.83,0.76)
	move_speed = float(locomotion["speed"])
	health = max_health

var facing := Vector2.DOWN
var gait := 0.0
var windup := 0.0
var recovery := 0.0
var stun := 0.0
var knockback := Vector2.ZERO
var corpse_time := 0.0
var path := PackedVector2Array()
var waypoint := 0
var repath_left := 0.0
var shape_node: CollisionShape2D
const ART_PATH := "res://art/infected_generated/infected.json"
const FALL_DURATION := 0.40
const CORPSE_DURATION := 3.0
static var art_manifest: Dictionary = {}
static var atlas_rows: Array[Dictionary] = []
static var angles: Array[float] = []
var art: Sprite2D
var direction_index := 0
var animation_clip := "idle"
var animation_frame := 0
var idle_clock := 0.0
var displayed_atlas := ""
var visual_active := true
var visual_updates := 0
const EMERGE_DURATION := 0.72
var emerge_left := 0.0
var attack_heading := Vector2.DOWN
var drawn_health := -1
var drawn_windup := false
var drawn_heading := Vector2.ZERO
var drawn_alpha := -1.0

static func warm_art() -> void:
	if not atlas_rows.is_empty():
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH))
	assert(raw is Dictionary,"Missing generated infected manifest")
	art_manifest = raw
	assert(EnemyProfiles.validate_manifest(art_manifest),"Enemy art contract failed")
	for direction in art_manifest["directions"]:
		angles.append(float(direction["angle"]))
		# Keep only atlas paths at startup; the art CI validates every cell.
		atlas_rows.append(direction["clips"])

static func texture_for(index: int,clip: String) -> Texture2D:
	var size: Array = art_manifest["crop"]["size"]
	return EnemyAtlasCache.acquire(str(atlas_rows[index][clip]),Vector2i(int(size[0])*int(art_manifest["clips"][clip]),int(size[1])))

func nearest_direction(heading: Vector2) -> int:
	return ActorMotion.direction_index(heading,direction_index,angles)

func set_visual_active(active: bool) -> void:
	if visual_active==active:
		return
	visual_active = active
	visible = active
	if not active:
		art.texture = null
		displayed_atlas = ""
	else:
		art.visible = health>0 or corpse_time>0.0
		refresh_visual(0.0)
		queue_redraw()

func refresh_visual(delta: float) -> void:
	idle_clock = fposmod(idle_clock+delta,1.6)
	if not visual_active:
		return
	visual_updates += 1
	var phase := idle_clock/1.6
	animation_clip = "idle"
	if health<=0:
		animation_clip = "death"
		phase = clampf((CORPSE_DURATION-corpse_time)/FALL_DURATION,0.0,1.0)
		art.visible = corpse_time>0.0
		art.modulate.a = clampf(corpse_time/0.65,0.0,1.0)
	elif emerge_left>0.0:
		var progress := 1.0-emerge_left/EMERGE_DURATION
		animation_clip = "idle"
		art.position.y = 26.0*(1.0-progress)
		art.modulate.a = smoothstep(0.0,0.65,progress)
	elif stun>0.0:
		animation_clip = "hit"
		phase = 1.0-stun/hit_stun
	elif windup>0.0:
		animation_clip = "attack"
		phase = 1.0-windup/attack_windup
	elif recovery>attack_recovery-float(behavior["hold"]):
		animation_clip = "attack"
		phase = EnemyProfiles.recovery_phase(recovery,attack_recovery,float(behavior["hold"]))
	elif moving:
		animation_clip = str(locomotion["clip"])
		phase = gait
	if bool(locomotion["low"]) and animation_clip in ["idle","attack","hit","death"]:
		animation_clip = "crawl_"+animation_clip
	elif family=="brute" and animation_clip in ["idle","attack","hit","death"]:
		animation_clip = "brute_"+animation_clip
	direction_index = nearest_direction(facing)
	var count := int(art_manifest["clips"][animation_clip])
	animation_frame = clampi(floori(phase*count),0,count-1)
	var key := str(atlas_rows[direction_index][animation_clip])
	if displayed_atlas!=key:
		art.texture = texture_for(direction_index,animation_clip)
		art.hframes = count
		displayed_atlas = key
	if art.frame!=animation_frame:
		art.frame = animation_frame
	# Sprite animation remains full-rate. Only redraw procedural shadow, bar
	# and telegraph when their actual visual inputs change.
	var warning := windup>0.0 and health>0
	var opacity := art.modulate.a
	if drawn_health!=health or drawn_windup!=warning or (warning and drawn_heading!=facing) or not is_equal_approx(drawn_alpha,opacity):
		drawn_health = health
		drawn_windup = warning
		drawn_heading = facing
		drawn_alpha = opacity
		queue_redraw()


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 1|2|4|8|16
	var circle := CircleShape2D.new()
	circle.radius = RADIUS*body_scale
	shape_node = CollisionShape2D.new()
	shape_node.shape = circle
	add_child(shape_node)
	warm_art()
	art = Sprite2D.new()
	art.centered = false
	var crop: Array = art_manifest["crop"]["origin"]
	var anchor: Array = art_manifest["anchor"]
	art.offset = Vector2(float(crop[0])-float(anchor[0]),float(crop[1])-float(anchor[1]))
	art.scale = Vector2.ONE*float(art_manifest["scale"])*body_scale
	art.modulate = body_tint
	add_child(art)
	refresh_visual(0.0)

func take_hit(amount: int, direction: Vector2) -> bool:
	if health<=0 or amount<=0:
		return false
	health = maxi(0,health-amount)
	if emerge_left>0.0:
		emerge_left = 0.0
		art.position.y = 0.0
		art.modulate.a = 1.0
	if windup>0.0:
		recovery = maxf(recovery,attack_recovery*0.45)
	windup = 0.0
	stun = hit_stun
	knockback = direction.normalized()*stagger_force
	if health==0:
		velocity = Vector2.ZERO
		corpse_time = CORPSE_DURATION
		shape_node.set_deferred("disabled",true)
		defeated.emit()
	refresh_visual(0.0)
	return true

func can_attack(player: CharacterBody2D) -> bool:
	if global_position.distance_to(player.global_position)>attack_range:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position,player.global_position,1|4|8,[get_rid()])
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func pursuit_goal(player: CharacterBody2D) -> Vector2:
	if direct_route_left>0.0:
		return player.global_position
	return EnemyProfiles.pursuit_goal(family,global_position,player.global_position,player.get_real_velocity(),approach_side)

func _stop_motion(delta: float) -> void:
	velocity = ActorMotion.approach(velocity,Vector2.ZERO,delta,float(locomotion["accel"]),float(locomotion["brake"]),float(locomotion["reverse"]))

func advance(delta: float,player: CharacterBody2D,destination: Vector2) -> void:
	if health<=0:
		if corpse_time>0.0:
			corpse_time = maxf(0.0,corpse_time-delta)
			refresh_visual(delta)
		return
	if emerge_left>0.0:
		emerge_left = maxf(0.0,emerge_left-delta)
		velocity = Vector2.ZERO
		moving = false
		if emerge_left<=0.0:
			art.position.y = 0.0
			art.modulate.a = 1.0
		refresh_visual(delta)
		return
	recovery = maxf(0.0,recovery-delta)
	direct_route_left = maxf(0.0,direct_route_left-delta)
	var pursuing := false
	if stun>0.0:
		stun = maxf(0.0,stun-delta)
		velocity = knockback
		knockback = knockback.move_toward(Vector2.ZERO,delta*900.0)
	elif windup>0.0:
		velocity = ActorMotion.approach(velocity,Vector2.ZERO,delta,float(locomotion["accel"]),float(locomotion["brake"]),float(locomotion["reverse"]))
		facing = ActorMotion.turn(facing,attack_heading,delta,float(locomotion["turn"]))
		windup = maxf(0.0,windup-delta)
		if windup<=0.0:
			if can_attack(player) and EnemyProfiles.attack_contains(family,attack_heading,player.global_position-global_position):
				attack_landed.emit(attack_damage)
			else:
				attack_misses += 1
			recovery = attack_recovery
	elif recovery>attack_recovery-float(behavior["hold"]):
		_stop_motion(delta)
	elif can_attack(player):
		velocity = ActorMotion.approach(velocity,Vector2.ZERO,delta,float(locomotion["accel"]),float(locomotion["brake"]),float(locomotion["reverse"]))
		attack_heading = global_position.direction_to(player.global_position)
		facing = ActorMotion.turn(facing,attack_heading,delta,float(locomotion["turn"]))
		if recovery<=0.0 and velocity.length_squared()<81.0:
			windup = attack_windup
	else:
		var direction := global_position.direction_to(destination)
		if global_position.distance_to(destination)>24.0:
			direction = EnemyProfiles.separated_direction(direction,separation,family)
		pursuing = not direction.is_zero_approx()
		velocity = ActorMotion.approach(velocity,direction*move_speed,delta,float(locomotion["accel"]),float(locomotion["brake"]),float(locomotion["reverse"]))
	move_and_slide()
	var actual := get_real_velocity()
	var speed := actual.length()
	if pursuing and speed<move_speed*0.18:
		blocked_time += delta
		if blocked_time>=0.48:
			repath_left = 0.0
			approach_side = -approach_side
			direct_route_left = 0.65
			stuck_replans += 1
			blocked_time = 0.0
	else:
		blocked_time = maxf(0.0,blocked_time-delta*2.0)
	moving = speed>5.0 if moving else speed>9.0
	if stun<=0.0 and windup<=0.0 and recovery<=attack_recovery-float(behavior["hold"]) and moving:
		facing = ActorMotion.turn(facing,actual,delta,float(locomotion["turn"]))
		gait = ActorMotion.stride_phase(gait,speed,delta,float(locomotion["stride"])*body_scale)
	refresh_visual(delta)

func freeze_after_defeat(delta: float) -> void:
	emerge_left = 0.0
	art.position.y = 0.0
	art.modulate.a = 1.0
	velocity = Vector2.ZERO
	moving = false
	windup = 0.0
	recovery = 0.0
	stun = 0.0
	knockback = Vector2.ZERO
	refresh_visual(delta)

# Only contact shadow and gameplay indicators remain procedural.
func _draw() -> void:
	if health<=0 and corpse_time<=0.0:
		return
	var opacity := clampf(corpse_time/0.65,0.0,1.0) if health<=0 else 1.0
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.48))
	draw_circle(Vector2.ZERO,22.0*body_scale,Color(0.01,0.02,0.02,0.38*opacity))
	draw_set_transform(Vector2.ZERO)
	if health<=0:
		return
	var bar_y := -35.0 if bool(locomotion["low"]) else -88.0*body_scale
	draw_rect(Rect2(-19,bar_y,38,4),Color(0.07,0.10,0.09))
	draw_rect(Rect2(-19,bar_y,38.0*health/max_health,4),body_tint.lerp(Color(0.82,0.45,0.22),0.55))
	if windup>0.0:
		draw_arc(Vector2(0,-4),25.0,facing.angle()-0.65,facing.angle()+0.65,12,Color(0.93,0.57,0.25,0.85),2.0,true)
