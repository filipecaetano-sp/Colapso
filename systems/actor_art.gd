extends Node2D
const LEGS = preload("res://assets/art/legs.svg")
const SOLDIER = preload("res://assets/art/soldier.svg")
const WALKER = preload("res://assets/art/infected.svg")
const RUNNER = preload("res://assets/art/runner.svg")
const BRUTE = preload("res://assets/art/brute.svg")
const GUNS = [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]
var kind := "soldier"
var facing := 0.0
var motion := Vector2.ZERO
var time := 0.0
var recoil := 0.0
var flash := 0.0
var weapon := 0
func update_art(delta: float,direction: Vector2,aim: Vector2) -> void:
	time += delta*(10.0 if direction.length_squared()>0.1 else 2.0)
	motion = direction
	if aim.length_squared()>0.01:
		facing = aim.angle()
	recoil = move_toward(recoil,0.0,delta*36.0)
	flash = maxf(0.0,flash-delta)
	queue_redraw()
func _draw() -> void:
	var scale_value := 1.28 if kind == "brute" else 1.0
	draw_set_transform(Vector2(3,5),0.0,Vector2.ONE*scale_value)
	draw_circle(Vector2.ZERO,23,Color(0,0,0,0.22))
	draw_circle(Vector2(2,2),18,Color(0,0,0,0.18))
	var moving: bool = motion.length_squared()>0.1
	var stride: float = sin(time)*5.0 if moving else 0.0
	draw_set_transform(Vector2.ZERO,motion.angle() if moving else facing,Vector2.ONE*scale_value)
	draw_texture_rect(LEGS,Rect2(-22+stride,-15,44,30),false)
	draw_set_transform(Vector2.ZERO,facing,Vector2.ONE*scale_value)
	var texture: Texture2D = SOLDIER if kind == "soldier" else (BRUTE if kind == "brute" else (RUNNER if kind == "runner" else WALKER))
	draw_texture_rect(texture,Rect2(-26,-25,52,50),false)
	if kind == "soldier":
		draw_texture_rect(GUNS[weapon],Rect2(3-recoil,-7,43,14),false)
		if flash > 0.0:
			draw_colored_polygon(PackedVector2Array([Vector2(43,-4),Vector2(58,-9),Vector2(52,0),Vector2(61,6),Vector2(43,4)]),Color(1,0.81,0.37,0.85))
	draw_set_transform(Vector2.ZERO)
