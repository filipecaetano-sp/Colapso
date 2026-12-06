extends CharacterBody2D
const ART = preload("res://assets/art/vip.svg")
var health := 100.0
var released := false
var path := PackedVector2Array()
var timer := 0.0
var level
var player
var facing := 0.0
func _ready() -> void:
	collision_layer = 8
	collision_mask = 1|4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CircleShape2D.new()
	shape.radius = 15.0
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
func take_damage(amount: float) -> void:
	if released:
		health = maxf(0.0,health-maxf(0.0,amount))
		queue_redraw()
func advance(delta: float) -> void:
	if not released or health<=0.0:
		return
	timer -= delta
	if timer<=0.0:
		path = level.path_between(position,player.position)
		timer = 0.3
	while path.size()>0 and position.distance_to(path[0])<23.0:
		path.remove_at(0)
	var dir: Vector2 = position.direction_to(player.position)
	if not path.is_empty():
		dir = position.direction_to(path[0])
	velocity = dir*175.0 if position.distance_to(player.position)>65.0 else Vector2.ZERO
	move_and_slide()
	if velocity.length()>1.0:
		facing = dir.angle()
	queue_redraw()
func _draw() -> void:
	draw_circle(Vector2(3,4),19,Color(0,0,0,0.24))
	draw_set_transform(Vector2.ZERO,facing)
	draw_texture_rect(ART,Rect2(-22,-20,44,40),false)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-21,-31,42,5),Color(0.13,0.16,0.13))
	draw_rect(Rect2(-21,-31,42*health/100.0,5),Color(0.61,0.83,0.48))
	if not released:
		draw_arc(Vector2.ZERO,29,0,TAU,32,Color(0.84,0.76,0.45,0.8),2.0,true)
