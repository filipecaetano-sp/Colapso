extends CharacterBody2D
class_name LabOperator

const MAX_SPEED := 170.0
const RUN_SPEED := 225.0
const ACCELERATION := 1350.0
const DECELERATION := 1800.0
const WALK_CYCLE_PIXELS := 92.0
const RUN_CYCLE_PIXELS := 149.0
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
var recoil := 0.0

func configure(spec: Dictionary) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 19.0
	shape.shape = circle
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1|4|8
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
	for layer in ["lower","upper"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.offset = -Vector2(float(anchor[0]),float(anchor[1]))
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
			for clip in clips:
				var texture := load(str(entry[layer][clip])) as Texture2D
				assert(texture != null)
				assert(texture.get_width()==int(spec["size"])*int(clips[clip]))
				row[layer][clip] = texture
		frames.append(row)
		directions.append(float(entry["angle"]))
	update_animation(0.0,Vector2.ZERO,Vector2.DOWN)

func nearest_direction(direction: Vector2, previous: int) -> int:
	if direction.length_squared()<0.01:
		return previous
	var normalized := direction.normalized()
	var best := previous
	var alignment := normalized.dot(Vector2.from_angle(directions[previous])) + 0.025
	for i in range(directions.size()):
		var score := normalized.dot(Vector2.from_angle(directions[i]))
		if score>alignment:
			best = i
			alignment = score
	return best

func set_layer(sprite: Sprite2D,layer: String,index: int,clip: String,frame: int) -> void:
	var texture: Texture2D = frames[index][layer][clip]
	if sprite.texture!=texture:
		sprite.texture = texture
		sprite.hframes = int(clips[clip])
	sprite.frame = frame

func update_animation(delta: float,actual_motion: Vector2,aim: Vector2) -> void:
	var speed := actual_motion.length()
	if aim.length_squared()>0.025:
		facing = aim.normalized()
	elif speed>8.0:
		facing = actual_motion.normalized()
	aim_index = nearest_direction(facing,aim_index)
	idle_clock = fposmod(idle_clock+delta,1.8)
	if speed>8.0:
		# Legs follow real displacement, while the upper body keeps the aim.
		# A backwards gait is rendered by reversing the cycle of the facing-aligned legs.
		var travel := actual_motion.normalized()
		var backwards := travel.dot(facing)<-0.70
		gait_facing = -travel if backwards else travel
		gait_index = nearest_direction(gait_facing,gait_index)
		current_clip = "run" if speed>190.0 else "walk"
		var stride := RUN_CYCLE_PIXELS if current_clip=="run" else WALK_CYCLE_PIXELS
		gait_phase = fposmod(gait_phase+speed*delta/stride,1.0)
		var phase := fposmod(1.0-gait_phase,1.0) if backwards else gait_phase
		frame_index = mini(int(clips[current_clip])-1,floori(phase*int(clips[current_clip])))
	else:
		gait_facing = facing
		gait_index = aim_index
		current_clip = "idle"
		frame_index = mini(int(clips["idle"])-1,floori(idle_clock/1.8*int(clips["idle"])))
	set_layer(lower,"lower",gait_index,current_clip,frame_index)
	set_layer(upper,"upper",aim_index,current_clip,frame_index)
	recoil = move_toward(recoil,0.0,delta*72.0)
	upper.position = -facing*recoil

func advance(delta: float,movement: Vector2,aim: Vector2) -> void:
	var input := movement.limit_length()
	var maximum := RUN_SPEED if input.length()>0.93 else MAX_SPEED
	var desired := input*maximum
	velocity = velocity.move_toward(desired,delta*(ACCELERATION if desired.length_squared()>0.01 else DECELERATION))
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var contact := get_slide_collision(i)
		var rigid := contact.get_collider() as RigidBody2D
		if rigid!=null:
			var direction := -contact.get_normal()
			var strength := maxf(0.0,desired.dot(direction))
			if strength>1.0:
				rigid.apply_central_force(direction*strength*36.0)
	update_animation(delta,get_real_velocity(),aim)

func kick_weapon() -> void:
	recoil = 4.6
	upper.position = -facing*recoil
