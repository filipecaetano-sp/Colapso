extends CharacterBody2D
const Art = preload("res://systems/actor_art.gd")
const TYPES = {"walker":{"hp":54.0,"speed":76.0,"damage":8.0},"runner":{"hp":36.0,"speed":144.0,"damage":7.0},"brute":{"hp":190.0,"speed":52.0,"damage":20.0}}
var kind := "walker"
var health := 54.0
var speed := 76.0
var damage := 8.0
var target: CharacterBody2D
var level: Node2D
var art: Node2D
var path := PackedVector2Array()
var nav_timer := 0.0
var attack_timer := 0.0
var dead := false
func _ready() -> void:
	var spec: Dictionary = TYPES[kind]
	health = float(spec["hp"])
	speed = float(spec["speed"])
	damage = float(spec["damage"])
	collision_layer = 4
	collision_mask = 1|2|4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 19.0 if kind == "brute" else 15.0
	collider.shape = circle
	add_child(collider)
	art = Art.new()
	art.kind = kind
	add_child(art)
func advance(delta: float) -> void:
	if dead or not is_instance_valid(target):
		return
	attack_timer = maxf(0.0,attack_timer-delta)
	var diff: Vector2 = target.global_position-global_position
	nav_timer -= delta
	if nav_timer <= 0.0:
		path = level.path_between(global_position,target.global_position)
		nav_timer = randf_range(0.35,0.60)
	while path.size()>0 and global_position.distance_to(path[0])<25.0:
		path.remove_at(0)
	var direction: Vector2 = diff.normalized()
	if path.size()>0:
		direction = global_position.direction_to(path[0])
	velocity = direction*speed if diff.length()>33.0 else Vector2.ZERO
	move_and_slide()
	art.update_art(delta,velocity/maxf(speed,1.0),diff)
	if diff.length()<41.0 and attack_timer<=0.0:
		var cover := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position,target.global_position,1))
		if cover.is_empty():
			target.take_damage(damage)
			attack_timer = 0.85
func hit(amount: float) -> bool:
	if dead:
		return false
	health -= amount
	if health<=0.0:
		dead = true
		collision_layer = 0
		collision_mask = 0
		queue_free()
		return true
	return false
