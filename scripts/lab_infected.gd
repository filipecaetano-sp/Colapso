extends CharacterBody2D
class_name LabInfected

signal attack_landed(amount: int)
const RADIUS := 15.0
const MAX_HEALTH := 72
const SPEED := 94.0
const ATTACK_RANGE := 48.0
const ATTACK_WINDUP := 0.36
const ATTACK_RECOVERY := 0.85
const DAMAGE := 12
var health := MAX_HEALTH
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
var art: Sprite2D
var direction_index := 0
var animation_clip := "idle"
var animation_frame := 0
var idle_clock := 0.0

static func warm_art() -> void:
	if not atlas_rows.is_empty():
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH))
	assert(raw is Dictionary,"Missing generated infected manifest")
	art_manifest = raw
	assert(int(art_manifest["schema"])==1 and art_manifest["directions"].size()==16)
	var size: Array = art_manifest["crop"]["size"]
	for direction in art_manifest["directions"]:
		var row: Dictionary = {}
		for clip in direction["clips"]:
			var texture := load(str(direction["clips"][clip])) as Texture2D
			assert(texture!=null)
			assert(texture.get_width()==int(size[0])*int(art_manifest["clips"][clip]) and texture.get_height()==int(size[1]))
			row[clip] = texture
		atlas_rows.append(row)

func nearest_direction(heading: Vector2) -> int:
	var best := direction_index
	var error := INF
	for i in range(atlas_rows.size()):
		var angle: float = float(art_manifest["directions"][i]["angle"])
		var distance := absf(angle_difference(heading.angle(),angle))
		if distance<error:
			error = distance
			best = i
	return best

func refresh_visual(delta: float) -> void:
	idle_clock = fposmod(idle_clock+delta,1.6)
	var phase := idle_clock/1.6
	animation_clip = "idle"
	if health<=0:
		animation_clip = "death"
		phase = clampf((CORPSE_DURATION-corpse_time)/FALL_DURATION,0.0,1.0)
		art.visible = corpse_time>0.0
		art.modulate.a = clampf(corpse_time/0.65,0.0,1.0)
	elif stun>0.0:
		animation_clip = "hit"
		phase = 1.0-stun/0.17
	elif windup>0.0:
		animation_clip = "attack"
		phase = 1.0-windup/ATTACK_WINDUP
	elif recovery>ATTACK_RECOVERY-0.12:
		animation_clip = "attack"
		phase = 1.0
	elif velocity.length_squared()>25.0:
		animation_clip = "walk"
		phase = gait
	direction_index = nearest_direction(facing)
	var count := int(art_manifest["clips"][animation_clip])
	animation_frame = clampi(floori(phase*count),0,count-1)
	var texture: Texture2D = atlas_rows[direction_index][animation_clip]
	if art.texture!=texture:
		art.texture = texture
		art.hframes = count
	art.frame = animation_frame
	queue_redraw()


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 1|2|4|8|16
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape_node = CollisionShape2D.new()
	shape_node.shape = circle
	add_child(shape_node)
	warm_art()
	art = Sprite2D.new()
	art.centered = false
	var crop: Array = art_manifest["crop"]["origin"]
	var anchor: Array = art_manifest["anchor"]
	art.offset = Vector2(float(crop[0])-float(anchor[0]),float(crop[1])-float(anchor[1]))
	art.scale = Vector2.ONE*float(art_manifest["scale"])
	add_child(art)
	refresh_visual(0.0)

func take_hit(amount: int, direction: Vector2) -> bool:
	if health<=0 or amount<=0:
		return false
	health = maxi(0,health-amount)
	windup = 0.0
	stun = 0.17
	knockback = direction.normalized()*125.0
	if health==0:
		velocity = Vector2.ZERO
		corpse_time = CORPSE_DURATION
		shape_node.set_deferred("disabled",true)
	refresh_visual(0.0)
	return true

func can_attack(player: CharacterBody2D) -> bool:
	if global_position.distance_to(player.global_position)>ATTACK_RANGE:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position,player.global_position,1|4|8,[get_rid()])
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func advance(delta: float,player: CharacterBody2D,destination: Vector2) -> void:
	if health<=0:
		if corpse_time>0.0:
			corpse_time = maxf(0.0,corpse_time-delta)
			refresh_visual(delta)
		return
	recovery = maxf(0.0,recovery-delta)
	if stun>0.0:
		stun = maxf(0.0,stun-delta)
		velocity = knockback
		knockback = knockback.move_toward(Vector2.ZERO,delta*900.0)
	elif windup>0.0:
		velocity = Vector2.ZERO
		windup = maxf(0.0,windup-delta)
		if windup<=0.0:
			if can_attack(player):
				attack_landed.emit(DAMAGE)
			recovery = ATTACK_RECOVERY
	elif can_attack(player):
		velocity = Vector2.ZERO
		facing = global_position.direction_to(player.global_position)
		if recovery<=0.0:
			windup = ATTACK_WINDUP
	else:
		var direction := global_position.direction_to(destination)
		if not direction.is_zero_approx():
			facing = direction
		velocity = velocity.move_toward(direction*SPEED,delta*720.0)
	move_and_slide()
	gait = fposmod(gait+get_real_velocity().length()*delta/68.0,1.0)
	refresh_visual(delta)

# Only contact shadow and gameplay indicators remain procedural.
func _draw() -> void:
	if health<=0 and corpse_time<=0.0:
		return
	var opacity := clampf(corpse_time/0.65,0.0,1.0) if health<=0 else 1.0
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.48))
	draw_circle(Vector2.ZERO,22.0,Color(0.01,0.02,0.02,0.38*opacity))
	draw_set_transform(Vector2.ZERO)
	if health<=0:
		return
	draw_rect(Rect2(-19,-88,38,4),Color(0.07,0.10,0.09))
	draw_rect(Rect2(-19,-88,38.0*health/MAX_HEALTH,4),Color(0.76,0.47,0.30))
	if windup>0.0:
		draw_arc(Vector2(0,-4),25.0,facing.angle()-0.65,facing.angle()+0.65,12,Color(0.93,0.57,0.25,0.85),2.0,true)
