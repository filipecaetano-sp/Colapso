extends Node2D
const BOOT = preload("res://assets/art/boot.svg")
const BOOT_ARMOR = preload("res://assets/art/boot_armor.svg")
const HELMET = preload("res://assets/art/helmet_armor.svg")
const VEST = preload("res://assets/art/vest_armor.svg")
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
var hurt := 0.0
var attack := 0.0
var reload_pose := 0.0
var fall := 0.0
var dead := false
var gait_angle := 0.0
var equipment: Dictionary = {}
func update_art(delta: float,direction: Vector2,aim: Vector2) -> void:
	time += delta*maxf(0.0,direction.length())*(15.0 if kind=="runner" else (8.5 if kind=="brute" else 12.0))
	hurt = maxf(0.0,hurt-delta)
	attack = maxf(0.0,attack-delta)
	if dead:
		fall = minf(1.0,fall+delta*3.8)
		queue_redraw()
		return
	motion = direction
	if aim.length_squared()>0.01:
		facing = lerp_angle(facing,aim.angle(),minf(1.0,delta*24.0))
	if direction.length_squared()>0.08:
		gait_angle = lerp_angle(gait_angle,direction.angle(),minf(1.0,delta*18.0))
	recoil = move_toward(recoil,0.0,delta*36.0)
	flash = maxf(0.0,flash-delta)
	queue_redraw()
func _draw() -> void:
	var scale_value := 1.28 if kind == "brute" else 1.0
	var tint := Color(1.0,0.69,0.60) if hurt>0.0 else Color.WHITE
	if dead:
		tint = Color(0.72,0.69,0.60,0.95)
	draw_set_transform(Vector2(3,5),0.0,Vector2.ONE*scale_value)
	draw_circle(Vector2.ZERO,23,Color(0,0,0,0.20))
	draw_circle(Vector2(2,2),18,Color(0,0,0,0.16))
	var moving: bool = motion.length_squared()>0.1 and not dead
	var stride: float = sin(time)*(11.0 if kind=="runner" else (5.0 if kind=="brute" else 8.0)) if moving else 0.0
	var lift: float = cos(time)*2.5 if moving else 0.0
	var leg_angle: float = gait_angle if moving else facing
	for side in [-1,1]:
		draw_set_transform(Vector2.ZERO,leg_angle,Vector2.ONE*scale_value)
		draw_texture_rect(BOOT_ARMOR if kind=="soldier" and equipment.get("boots",false) else BOOT,Rect2(-28+stride*side,-6+float(side)*8.0+lift*side,34,12),false,tint)
	var lunge: float = sin(clampf(attack/0.38,0.0,1.0)*PI)*7.0
	draw_set_transform(Vector2.from_angle(facing)*lunge,facing+fall*0.65,Vector2(scale_value*(1.0+fall*0.35),scale_value*(1.0-fall*0.12)))
	var texture: Texture2D = SOLDIER if kind == "soldier" else (BRUTE if kind == "brute" else (RUNNER if kind == "runner" else WALKER))
	draw_texture_rect(texture,Rect2(-26,-25,52,50),false,tint)
	if kind == "soldier":
		if equipment.get("vest",false):
			draw_texture_rect(VEST,Rect2(-20,-19,30,38),false,tint)
		if equipment.get("helmet",false):
			draw_texture_rect(HELMET,Rect2(0,-12,24,24),false,tint)
		var lower: float = sin(reload_pose*PI)
		draw_set_transform(Vector2.ZERO,facing+lower*0.7,Vector2.ONE)
		var gun_length: float = [32.0,40.0,46.0][weapon]
		draw_texture_rect(GUNS[weapon],Rect2(4-recoil-lower*7.0,-7,gun_length,14),false)
		if flash > 0.0:
			var muzzle := 4.0+gun_length-recoil
			draw_colored_polygon(PackedVector2Array([Vector2(muzzle,-4),Vector2(muzzle+15,-9),Vector2(muzzle+9,0),Vector2(muzzle+18,6),Vector2(muzzle,4)]),Color(1,0.81,0.37,0.85))
	draw_set_transform(Vector2.ZERO)
