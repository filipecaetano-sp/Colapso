extends CharacterBody2D
class_name LabOperator

const MAX_SPEED := 170.0
const RUN_SPEED := 225.0
const ACCELERATION := 1350.0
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
	sprite_scale = float(spec["scale"])
	for layer in ["lower","upper"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		var crop: Dictionary = spec["layer_crops"][layer]
		var crop_origin: Array = crop["origin"]
		sprite.offset = Vector2(float(crop_origin[0])-float(anchor[0]),float(crop_origin[1])-float(anchor[1]))
		sprite.scale = Vector2.ONE*float(spec["scale"])
		add_child(sprite)
		if layer=="lower":
			lower = sprite
		else:
			upper = sprite
	clips = spec["clips"]
	for entry in spec["directions"]:
		var row: Dictionary = {"upper":{},"lower":{}}
		for layer in ["upper","lower"]:
			for clip in entry[layer]:
				var texture := load(str(entry[layer][clip])) as Texture2D
				assert(texture != null)
				var cell: Array = spec["layer_crops"][layer]["size"]
				assert(texture.get_width()==int(cell[0])*int(clips[clip]) and texture.get_height()==int(cell[1]))
				row[layer][clip] = texture
		frames.append(row)
		muzzle_points.append(entry["muzzle"])
		directions.append(float(entry["angle"]))
	update_animation(0.0,Vector2.ZERO,Vector2.DOWN)

func nearest_direction(direction: Vector2, previous: int) -> int:
	if direction.length_squared()<0.0001:
		return previous
	# Blender manifest has uniformly spaced screen angles in circular order (either handedness).
	# Constant-time lookup instead of scanning every direction each physics tick.
	var angle: float = direction.angle()
	var step: float = TAU/float(directions.size())
	var handedness: float = signf(angle_difference(directions[0],directions[1]))
	var candidate: int = posmod(roundi(fposmod((angle-directions[0])*handedness,TAU)/step),directions.size())
	var prior_error: float = absf(angle_difference(directions[previous],angle))
	var candidate_error: float = absf(angle_difference(directions[candidate],angle))
	return candidate if prior_error-candidate_error>DIRECTION_MARGIN else previous

func set_layer(sprite: Sprite2D,layer: String,index: int,clip: String,frame: int) -> void:
	var texture: Texture2D = frames[index][layer][clip]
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
		gait_index = aim_index if strafing else nearest_direction(gait_facing,gait_index)
		running = speed>181.0 if running else speed>195.0
		current_clip = "run" if running else "walk"
		lower_clip = ("strafe_right" if facing.cross(travel)>0.0 else "strafe_left") if strafing else current_clip
		var stride: float = STRAFE_CYCLE_PIXELS if strafing else (RUN_CYCLE_PIXELS if running else WALK_CYCLE_PIXELS)
		gait_phase = fposmod(gait_phase+speed*delta/stride*(-1.0 if backwards else 1.0),1.0)
		frame_index = mini(int(clips[current_clip])-1,floori(gait_phase*int(clips[current_clip])))
	else:
		running = false
		backwards = false
		strafing = false
		gait_facing = facing
		gait_index = aim_index
		current_clip = "idle"
		lower_clip = "idle"
		frame_index = mini(int(clips["idle"])-1,floori(idle_clock/1.8*int(clips["idle"])))
	var leg_frame: int = mini(int(clips[lower_clip])-1,floori(gait_phase*int(clips[lower_clip]))) if moving else frame_index
	set_layer(lower,"lower",gait_index,lower_clip,leg_frame)
	_refresh_upper()

func advance(delta: float,movement: Vector2,aim: Vector2) -> void:
	var input := movement.limit_length()
	var input_strength: float = input.length()
	var speed: float = lerpf(MAX_SPEED,RUN_SPEED,smoothstep(0.65,1.0,input_strength))*input_strength
	var desired := input.normalized()*speed
	# Faster braking on a deliberate reversal; regular acceleration remains analog.
	var rate: float = DECELERATION if desired.length_squared()<=0.01 else ACCELERATION
	if velocity.length_squared()>25.0 and desired.length_squared()>25.0 and velocity.normalized().dot(desired.normalized())<0.0:
		rate = TURN_ACCELERATION
	velocity = velocity.move_toward(desired,delta*rate)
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
	set_layer(upper,"upper",aim_index,upper_clip,upper_frame)

func begin_action(clip: String,duration: float) -> void:
	assert(clip=="fire" or clip=="reload")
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
		aim_index = nearest_direction(facing,aim_index)
	begin_action("fire",FIRE_POSE_SECONDS)

func muzzle_global() -> Vector2:
	var point: Array = muzzle_points[aim_index][upper_clip][upper_frame]
	return global_position+Vector2(float(point[0]),float(point[1]))*sprite_scale
