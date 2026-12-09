extends CharacterBody2D
class_name LabOperator

const MAX_SPEED := 170.0
const ACCELERATION := 1350.0
const DECELERATION := 1800.0
var art: Sprite2D
var shadow: Sprite2D
var frames: Array[Texture2D] = []
var directions: Array[float] = []
var facing := Vector2.DOWN
var frame_index := -1

func configure(spec: Dictionary) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 19.0
	shape.shape = circle
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var image := Image.create(96,48,false,Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(96):
			var d := Vector2((x-48.0)/48.0,(y-24.0)/24.0).length()
			image.set_pixel(x,y,Color(0.012,0.016,0.016,0.48*pow(maxf(0.0,1.0-d),1.5)))
	shadow = Sprite2D.new()
	shadow.texture = ImageTexture.create_from_image(image)
	shadow.scale = Vector2(0.7,0.7)
	add_child(shadow)
	art = Sprite2D.new()
	art.centered = false
	var anchor: Array = spec["anchor"]
	art.offset = -Vector2(float(anchor[0]),float(anchor[1]))
	art.scale = Vector2.ONE*float(spec["scale"])
	add_child(art)
	for entry in spec["directions"]:
		var frame := load(str(entry["path"])) as Texture2D
		assert(frame != null)
		frames.append(frame)
		directions.append(float(entry["angle"]))
	update_facing(Vector2.DOWN)

func update_facing(direction: Vector2) -> void:
	if direction.length_squared() < 0.01:
		return
	facing = direction.normalized()
	var best := 0
	var alignment := -2.0
	for i in range(directions.size()):
		var score := facing.dot(Vector2.from_angle(directions[i]))
		if score > alignment:
			best = i
			alignment = score
	if frame_index != best:
		frame_index = best
		art.texture = frames[best]

func advance(delta: float, movement: Vector2, aim: Vector2) -> void:
	var desired := movement.limit_length()*MAX_SPEED
	velocity = velocity.move_toward(desired,delta*(ACCELERATION if desired.length_squared()>0.01 else DECELERATION))
	move_and_slide()
	update_facing(aim if aim.length_squared()>0.025 else movement)
