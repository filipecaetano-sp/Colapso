extends StaticBody2D
class_name LabTarget

const MAX_HEALTH := 96
var health := MAX_HEALTH
var restore_timer := 0.0
var art: Sprite2D
var solid: CollisionShape2D
var hits := 0
var destroyed := 0
var hit_flash_left := 0.0
const HIT_FLASH_SECONDS := 0.12

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	solid = CollisionShape2D.new()
	solid.shape = circle
	add_child(solid)
	art = Sprite2D.new()
	art.texture = preload("res://assets/training_target.svg")
	art.position = Vector2(0,-24)
	add_child(art)
	queue_redraw()

func take_hit(amount: int) -> bool:
	if health<=0:
		return false
	health = maxi(0,health-amount)
	hits += 1
	hit_flash_left = HIT_FLASH_SECONDS
	art.modulate = Color(1.0,0.72,0.43)
	if health==0:
		destroyed += 1
		restore_timer = 2.5
		solid.set_deferred("disabled",true)
		art.modulate = Color(0.45,0.49,0.47,0.38)
	queue_redraw()
	return true

func advance(delta: float,actor_position: Vector2) -> void:
	if health>0 and hit_flash_left>0.0:
		hit_flash_left = maxf(0.0,hit_flash_left-delta)
		art.modulate = Color.WHITE.lerp(Color(1.0,0.72,0.43),hit_flash_left/HIT_FLASH_SECONDS)
	if health<=0:
		restore_timer = maxf(0.0,restore_timer-delta)
		if restore_timer<=0.0 and global_position.distance_to(actor_position)>55.0:
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = solid.shape
			query.transform = solid.global_transform
			query.collision_mask = 1|2|4|8|16
			query.exclude = [get_rid()]
			if get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
				health = MAX_HEALTH
				hit_flash_left = 0.0
				art.modulate = Color.WHITE
				solid.set_deferred("disabled",false)
				queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-22,-65,44,4),Color(0.04,0.07,0.06,0.9))
	draw_rect(Rect2(-22,-65,44.0*health/MAX_HEALTH,4),Color(0.69,0.83,0.64))
