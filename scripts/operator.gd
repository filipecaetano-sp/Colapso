extends CharacterBody2D
class_name LabOperator

# The production loader, runtime scale and preflight use the same revision.
const PRODUCTION_SKIN := "ranger_anatomical_v5"
const PRODUCTION_VISUAL := "military_v2"
const PRODUCTION_BOOT := "asymmetric_rounded_v1"
const PRODUCTION_SCALE := 1.24

static func production_manifest_error(spec: Variant) -> String:
	if not spec is Dictionary:
		return "Missing production operator manifest"
	if str(spec.get("visual_revision",""))!=PRODUCTION_VISUAL:
		return "Unexpected operator visual revision: "+str(spec.get("visual_revision","missing"))
	if str(spec.get("skin_revision",""))!=PRODUCTION_SKIN:
		return "Unexpected operator skin: "+str(spec.get("skin_revision","missing"))+"; expected "+PRODUCTION_SKIN
	if str(spec.get("boot_profile",""))!=PRODUCTION_BOOT:
		return "Unexpected operator boot profile: "+str(spec.get("boot_profile","missing"))
	return ""

const MAX_SPEED := 245.0
const RUN_SPEED := 365.0
const ACCELERATION := 1680.0
var stamina := SprintState.new()
const DECELERATION := 1800.0
const WALK_CYCLE_PIXELS := 92.0
const RUN_CYCLE_PIXELS := 149.0
const STRAFE_CYCLE_PIXELS := 78.0
var lower_clip := "idle"
var strafing := false
const DIRECTION_MARGIN := 0.006
const TURN_ACCELERATION := 2700.0
var backwards := false
var moving := false
var upper: Sprite2D
var lower: Sprite2D
var shadow: Sprite2D
var frames: Array[Dictionary] = []
var directions: Array[float] = []
var clips: Dictionary = {}
var facing := Vector2.DOWN
var gait_facing := Vector2.DOWN
var aim_index := 0
var gait_index := 0
var gait_phase := 0.0
var idle_clock := 0.0
var current_clip := "idle"
var frame_index := 0
var running := false
const FIRE_POSE_SECONDS := 0.12
var action_clip := ""
var action_elapsed := 0.0
var action_duration := 0.0
var upper_frame := 0
var upper_clip := "idle"
var muzzle_points: Array[Dictionary] = []
var sprite_scale := 1.0
var expanded_motion := false
var weapon_raise := 1.0
var visual_facing := Vector2.DOWN
var visual_gait := Vector2.DOWN
const ATLAS_CACHE_LIMIT := 64
var atlas_cache: Dictionary = {}
var atlas_order: Array[String] = []

# Keep only recently used production atlases in memory; compact fixtures retain
# their existing eager texture behavior. Each sprite holds its current texture.
func get_atlas(index: int,layer: String,clip: String) -> Texture2D:
	var source: Variant = frames[index][layer][clip]
	if source is Texture2D:
		return source
	var path := str(source)
	if atlas_cache.has(path):
		atlas_order.erase(path)
		atlas_order.append(path)
		return atlas_cache[path] as Texture2D
	var texture := load(path) as Texture2D
	assert(texture!=null,"Cannot load operator atlas "+path)
	atlas_cache[path] = texture
	atlas_order.append(path)
	while atlas_order.size()>ATLAS_CACHE_LIMIT:
		atlas_cache.erase(atlas_order.pop_front())
	return texture

func ready_to_fire() -> bool:
	return not expanded_motion or weapon_raise>=0.999

func configure(spec: Dictionary) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 19.0
	shape.shape = circle
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1|4|8|16
	var image := Image.create(96,48,false,Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(96):
			var d := Vector2((x-48.0)/48.0,(y-24.0)/24.0).length()
			image.set_pixel(x,y,Color(0.012,0.016,0.016,0.48*pow(maxf(0.0,1.0-d),1.5)))
	shadow = Sprite2D.new()
	shadow.texture = ImageTexture.create_from_image(image)
	shadow.scale = Vector2(0.7,0.7)
	add_child(shadow)
	var anchor: Array = spec["anchor"]
	var skin_revision := str(spec.get("skin_revision",""))
	sprite_scale = float(spec["scale"])*(PRODUCTION_SCALE if skin_revision==PRODUCTION_SKIN else (1.16 if skin_revision=="omega_assault_v4" else 1.0))
	for layer in ["lower","upper"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		var crop: Dictionary = spec["layer_crops"][layer]
		var crop_origin: Array = crop["origin"]
		sprite.offset = Vector2(float(crop_origin[0])-float(anchor[0]),float(crop_origin[1])-float(anchor[1]))
		sprite.scale = Vector2.ONE*sprite_scale
		add_child(sprite)
		if layer=="lower":
			lower = sprite
		else:
			upper = sprite
	clips = spec["clips"]
	expanded_motion = clips.has("raise") and clips.has("carry_idle") and clips.has("backpedal")
	weapon_raise = 0.0 if expanded_motion else 1.0
	for entry in spec["directions"]:
		var row: Dictionary = {"upper":{},"lower":{}}
		for layer in ["upper","lower"]:
			for clip in entry[layer]:
				var path := str(entry[layer][clip])
				if expanded_motion:
					assert(ResourceLoader.exists(path,"Texture2D"),"Missing operator atlas "+path)
					row[layer][clip] = path
				else:
					var texture := load(path) as Texture2D
					assert(texture != null)
					var cell: Array = spec["layer_crops"][layer]["size"]
					assert(texture.get_width()==int(cell[0])*int(clips[clip]) and texture.get_height()==int(cell[1]))
					row[layer][clip] = texture
		frames.append(row)
		muzzle_points.append(entry["muzzle"])
		directions.append(float(entry["angle"]))
	update_animation(0.0,Vector2.ZERO,Vector2.ZERO if expanded_motion else Vector2.DOWN)

func nearest_direction(direction: Vector2, previous: int) -> int:
	return ActorMotion.direction_index(direction,previous,directions)

func set_layer(sprite: Sprite2D,layer: String,index: int,clip: String,frame: int) -> void:
	var texture: Texture2D = get_atlas(index,layer,clip)
	if sprite.texture!=texture:
		sprite.texture = texture
		sprite.hframes = int(clips[clip])
	sprite.frame = frame

func update_animation(delta: float,actual_motion: Vector2,aim: Vector2) -> void:
	var speed := actual_motion.length()
	if aim.length_squared()>0.000625:
		facing = aim.normalized()
	elif speed>8.0:
		facing = actual_motion.normalized()
	if expanded_motion:
		var target_raise := 1.0 if aim.length_squared()>0.000625 or not action_clip.is_empty() else 0.0
		weapon_raise = move_toward(weapon_raise,target_raise,maxf(delta,0.0)/(0.18 if target_raise>weapon_raise else 0.30))
		visual_facing = ActorMotion.turn(visual_facing,facing,delta,22.0 if target_raise>0.5 else 14.0)
		aim_index = nearest_direction(visual_facing,aim_index)
	else:
		aim_index = nearest_direction(facing,aim_index)
	idle_clock = fposmod(idle_clock+delta,1.8)
	moving = speed>5.0 if moving else speed>9.0
	if moving:
		var travel := actual_motion.normalized()
		var alignment := travel.dot(facing)
		backwards = alignment < (-0.60 if backwards else -0.75)
		# A true lateral gait is selected around the perpendicular axis.
		# Hysteresis avoids flapping at the boundary to forward/backpedal.
		strafing = absf(alignment)<(0.52 if strafing else 0.38)
		if strafing:
			backwards = false
		gait_facing = facing if strafing else (-travel if backwards else travel)
		visual_gait = ActorMotion.turn(visual_gait,gait_facing,delta,18.0) if expanded_motion else gait_facing
		gait_index = aim_index if strafing else nearest_direction(visual_gait,gait_index)
		running = speed>198.0 if running else speed>215.0
		current_clip = "run" if running else "walk"
		lower_clip = ("strafe_right" if facing.cross(travel)>0.0 else "strafe_left") if strafing else ("backpedal" if expanded_motion and backwards else current_clip)
		var stride: float = STRAFE_CYCLE_PIXELS if strafing else (RUN_CYCLE_PIXELS if running else WALK_CYCLE_PIXELS)
		if expanded_motion and backwards:
			stride = 68.0
		gait_phase = ActorMotion.stride_phase(gait_phase,speed*(-1.0 if backwards and not expanded_motion else 1.0),delta,stride)
		frame_index = mini(int(clips[current_clip])-1,floori(gait_phase*int(clips[current_clip])))
	else:
		running = false
		backwards = false
		strafing = false
		gait_facing = facing
		visual_gait = visual_facing if expanded_motion else facing
		gait_index = aim_index
		current_clip = "idle"
		lower_clip = "idle"
		frame_index = mini(int(clips["idle"])-1,floori(idle_clock/1.8*int(clips["idle"])))
	var leg_frame: int = mini(int(clips[lower_clip])-1,floori(gait_phase*int(clips[lower_clip]))) if moving else frame_index
	set_layer(lower,"lower",gait_index,lower_clip,leg_frame)
	_refresh_upper()

# Military locomotion: sprint only when not tracking a target, controlled
# lateral and backward steps, slower movement while firing or reloading.
static func tactical_speed(movement: Vector2,aim: Vector2,action: String,sprint: bool = false) -> float:
	var strength := movement.limit_length().length()
	var cap := RUN_SPEED if sprint and aim.length_squared()<=0.000625 and action.is_empty() else MAX_SPEED
	if aim.length_squared()>0.000625:
		var alignment := movement.normalized().dot(aim.normalized())
		cap = lerpf(150.0,185.0,alignment+1.0) if alignment<0.0 else lerpf(185.0,218.0,alignment)
	if action=="reload":
		cap = minf(cap,158.0)
	elif action=="fire":
		cap = minf(cap,182.0)
	return cap*strength

func advance(delta: float,movement: Vector2,aim: Vector2,sprint_requested: bool = false) -> void:
	var input := movement.limit_length()
	var can_sprint := input.length()>0.65 and aim.length_squared()<=0.000625 and action_clip.is_empty()
	var sprinting := stamina.advance(delta,sprint_requested,can_sprint)
	var speed := tactical_speed(input,aim,action_clip,sprinting)
	var desired := input.normalized()*speed
	# Faster braking on a deliberate reversal; regular acceleration remains analog.
	velocity = ActorMotion.approach(velocity,desired,delta,ACCELERATION,DECELERATION,TURN_ACCELERATION)
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var contact := get_slide_collision(i)
		var rigid := contact.get_collider() as RigidBody2D
		if rigid!=null:
			var direction := -contact.get_normal()
			var contact_strength: float = maxf(0.0,desired.dot(direction))
			if contact_strength>1.0:
				rigid.apply_central_force(direction*contact_strength*36.0)
	update_animation(delta,get_real_velocity(),aim)

# Combat poses and lower-body gait use independent clocks and a shared anchor.
func _refresh_upper() -> void:
	upper_clip = current_clip if action_clip.is_empty() else action_clip
	upper_frame = frame_index
	if not action_clip.is_empty():
		var count: int = int(clips[action_clip])
		upper_frame = clampi(floori(action_elapsed/maxf(action_duration,0.001)*count),0,count-1)
	elif expanded_motion:
		if weapon_raise>0.001 and weapon_raise<0.999:
			upper_clip = "raise"
			upper_frame = roundi(weapon_raise*float(int(clips["raise"])-1))
		else:
			upper_clip = ("carry_"+current_clip) if weapon_raise<=0.001 else current_clip
			var phase := gait_phase if moving else idle_clock/1.8
			var count: int = int(clips[upper_clip])
			upper_frame = clampi(floori(phase*count),0,count-1)
	set_layer(upper,"upper",aim_index,upper_clip,upper_frame)

func begin_action(clip: String,duration: float) -> void:
	assert(clip=="fire" or clip=="reload")
	weapon_raise = 1.0
	action_clip = clip
	action_elapsed = 0.0
	action_duration = maxf(duration,0.001)
	_refresh_upper()

func advance_action(delta: float) -> void:
	if action_clip.is_empty():
		return
	action_elapsed += maxf(delta,0.0)
	if action_elapsed>=action_duration:
		action_clip = ""
		action_elapsed = 0.0
	_refresh_upper()

func kick_weapon(direction: Vector2) -> void:
	if direction.length_squared()>0.0001:
		facing = direction.normalized()
		visual_facing = facing
		aim_index = nearest_direction(facing,aim_index)
	begin_action("fire",FIRE_POSE_SECONDS)

func muzzle_global() -> Vector2:
	var point: Array = muzzle_points[aim_index][upper_clip][upper_frame]
	return global_position+Vector2(float(point[0]),float(point[1]))*sprite_scale
