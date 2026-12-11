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

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 1|2|4|8|16
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape_node = CollisionShape2D.new()
	shape_node.shape = circle
	add_child(shape_node)
	queue_redraw()

func take_hit(amount: int, direction: Vector2) -> bool:
	if health<=0 or amount<=0:
		return false
	health = maxi(0,health-amount)
	windup = 0.0
	stun = 0.17
	knockback = direction.normalized()*125.0
	if health==0:
		velocity = Vector2.ZERO
		corpse_time = 3.0
		shape_node.set_deferred("disabled",true)
	queue_redraw()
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
			queue_redraw()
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
	queue_redraw()

# Temporary original procedural actor: separate presentation from AI so the
# definitive Blender atlases can replace this draw routine without gameplay changes.
func _draw() -> void:
	if health<=0 and corpse_time<=0.0:
		return
	var tint := Color(0.73,0.77,0.65)
	var cloth := Color(0.22,0.30,0.27)
	var rim := Color(0.09,0.13,0.12)
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.48))
	draw_circle(Vector2.ZERO,21.0,Color(0.01,0.02,0.02,0.44))
	draw_set_transform(Vector2.ZERO)
	if health<=0:
		var fade := clampf(corpse_time,0.0,1.0)
		draw_line(Vector2(-15,3),Vector2(14,-7),Color(cloth.r,cloth.g,cloth.b,fade),15.0,true)
		draw_circle(Vector2(17,-8),7.0,Color(tint.r,tint.g,tint.b,fade))
		return
	var side := facing.orthogonal()
	var step := sin(gait*TAU)*7.0 if velocity.length_squared()>25.0 else 0.0
	for sign_value in [-1.0,1.0]:
		var s := float(sign_value)
		var foot := side*s*8.0+facing*step*s
		draw_line(Vector2(0,-17)+side*s*6.0,foot,rim,9.0,true)
		draw_circle(foot,5.0,rim)
	var torso := Vector2(0,-29)
	var reach := 18.0 if windup>0.0 else 10.0
	for sign_value in [-1.0,1.0]:
		var s := float(sign_value)
		var shoulder := torso+side*s*11.0
		var hand := shoulder+facing*reach+Vector2(0,8)
		draw_line(shoulder,hand,rim,9.0,true)
		draw_line(shoulder,hand,tint,5.5,true)
		draw_circle(hand,4.0,tint)
	draw_circle(torso,15.0,rim)
	draw_circle(torso,13.0,cloth if stun<=0.0 else Color(0.53,0.42,0.26))
	draw_circle(torso+Vector2(-3,-3),8.0,Color(0.29,0.37,0.32,0.7))
	var head := Vector2(0,-44)+facing*3.0
	draw_circle(head,9.0,rim)
	draw_circle(head,7.5,tint)
	draw_circle(head+facing*4.0,3.0,Color(0.41,0.46,0.35))
	draw_rect(Rect2(-19,-62,38,3),rim)
	draw_rect(Rect2(-19,-62,38.0*health/MAX_HEALTH,3),Color(0.76,0.47,0.30))
	if windup>0.0:
		draw_arc(Vector2(0,-4),25.0,facing.angle()-0.65,facing.angle()+0.65,12,Color(0.93,0.57,0.25,0.85),2.0,true)
