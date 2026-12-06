extends Node2D
const Weapons = preload("res://systems/weapons.gd")
const ARM = preload("res://assets/art/infected_arm.svg")
const MUZZLE = preload("res://assets/art/muzzle.svg")
const BOOT = preload("res://assets/art/boot.svg")
const BOOT_ARMOR = preload("res://assets/art/boot_armor.svg")
const HELMET = preload("res://assets/art/helmet_armor.svg")
const VEST = preload("res://assets/art/vest_armor.svg")
const SOLDIER = preload("res://assets/art/soldier.svg")
const WALKER = preload("res://assets/art/infected.svg")
const RUNNER = preload("res://assets/art/runner.svg")
const BRUTE = preload("res://assets/art/brute.svg")
const WARDEN = preload("res://assets/art/warden.svg")
const SPITTER = preload("res://assets/art/spitter.svg")
const CHARGER = preload("res://assets/art/charger.svg")
const REGENERATOR = preload("res://assets/art/regenerator.svg")
const FROSTGUARD = preload("res://assets/art/frostguard.svg")
const ACTORS = {"regenerator":REGENERATOR,"frostguard":FROSTGUARD,"soldier":SOLDIER,"walker":WALKER,"runner":RUNNER,"brute":BRUTE,"spitter":SPITTER,"charger":CHARGER,"shielded":CHARGER,"bloater":BRUTE}
const GUNS = [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]
var kind := "soldier"
var boss_skin := false
var herald_skin := false
var burning := false
var frozen := false
var facing := 0.0
var motion := Vector2.ZERO
var time := 0.0
var recoil := 0.0
var flash := 0.0
var weapon := 0
var weapon_tier := 0
var aim_angle := 0.0
var attack_length := 0.38
var hurt := 0.0
var attack := 0.0
var reload_pose := 0.0
var fall := 0.0
var dead := false
var death_direction := Vector2.ZERO
var death_travel := 0.0
var gait_angle := 0.0
var equipment: Dictionary = {}
static var raster_frames: Dictionary = {}
static var survivor_frames: Dictionary = {}
static var raster_checked := false
static var raster_users := 0
var animation_clock := 0.0
func _ready() -> void:
	raster_users += 1
	if not raster_checked:
		raster_checked = true
		for state in ["idle","walk","attack"]:
			var frames: Array[Texture2D] = []
			for i in range(8):
				var path := "res://assets/art/generated/zombie_%s_%02d.png" % [state,i]
				if ResourceLoader.exists(path):
					var tex = load(path)
					if tex is Texture2D:
						frames.append(tex)
			if frames.size()==8:
				raster_frames[state] = frames
		if raster_frames.size()!=3:
			raster_frames.clear()
	if raster_users==1:
		for gun in ["handgun","rifle","shotgun"]:
			for state in ["idle","move","shoot","reload"]:
				var count: int = 3 if state=="shoot" else (15 if state=="reload" else 8)
				_load_survivor_sequence("survivor_"+gun+"_"+state,count)
		for state in ["idle","walk","run","strafe_left","strafe_right"]:
			_load_survivor_sequence("survivor_feet_"+state,1 if state=="idle" else 8)
		if survivor_frames.size()!=17:
			survivor_frames.clear()
func _load_survivor_sequence(prefix: String,count: int) -> void:
	var frames: Array[Texture2D] = []
	for i in range(count):
		var path := "res://assets/art/generated/%s_%02d.png" % [prefix,i]
		if not ResourceLoader.exists(path):
			return
		var texture = load(path)
		if not texture is Texture2D:
			return
		frames.append(texture)
	survivor_frames[prefix] = frames
func update_art(delta: float,direction: Vector2,aim: Vector2) -> void:
	animation_clock += delta
	time += delta*maxf(0.0,direction.length())*(15.0 if kind=="runner" else (8.5 if kind=="brute" else 12.0))
	hurt = maxf(0.0,hurt-delta)
	attack = maxf(0.0,attack-delta)
	if dead:
		if fall<1.0:
			fall = minf(1.0,fall+delta*3.8)
			queue_redraw()
		return
	motion = direction
	if aim.length_squared()>0.01:
		aim_angle = aim.angle()
		facing = lerp_angle(facing,aim_angle,minf(1.0,delta*24.0))
	if direction.length_squared()>0.08:
		gait_angle = lerp_angle(gait_angle,direction.angle(),minf(1.0,delta*18.0))
	recoil = move_toward(recoil,0.0,delta*36.0)
	flash = maxf(0.0,flash-delta)
	queue_redraw()
func _draw() -> void:
	var scale_value := 1.65 if boss_skin else (1.28 if kind in ["brute","bloater"] else (1.15 if kind=="charger" else 1.0))
	var tint := Color(1.0,0.69,0.60) if hurt>0.0 else (Color(0.85,0.94,0.64) if kind=="bloater" else Color.WHITE)
	if dead:
		tint = Color(0.72,0.69,0.60,0.95)
	draw_set_transform(Vector2(3,5),0.0,Vector2.ONE*scale_value)
	draw_circle(Vector2.ZERO,23,Color(0,0,0,0.20))
	draw_circle(Vector2(2,2),18,Color(0,0,0,0.16))
	if attack>0.0 and not dead and kind in ["spitter","charger"]:
		var tint_warning := Color(0.75,0.86,0.34,0.65) if kind=="spitter" else Color(0.91,0.48,0.29,0.65)
		draw_arc(Vector2.ZERO,30.0,aim_angle-0.5,aim_angle+0.5,18,tint_warning,2.5,true)
	if not dead:
		if burning:
			draw_arc(Vector2.ZERO,28.0,0.0,TAU,28,Color(1.0,0.40,0.12,0.72),2.0,true)
			for i in range(4):
				var flame := Vector2.from_angle(animation_clock*2.0+i*PI/2.0)*25.0
				draw_circle(flame,2.8+sin(animation_clock*9.0+i),Color(1.0,0.63,0.25,0.8))
		if frozen:
			draw_arc(Vector2.ZERO,32.0,0.0,TAU,28,Color(0.48,0.86,1.0,0.80),2.0,true)
	var moving: bool = motion.length_squared()>0.1 and not dead
	if kind in ["walker","runner"] and dead and raster_frames.size()==3:
		# Keep the licensed body silhouette during death instead of swapping
		# to the unrelated provisional vector artwork.
		var corpse: Texture2D = raster_frames["idle"][0]
		var settled := 1.0-pow(1.0-fall,3.0)
		draw_set_transform(death_direction*death_travel*settled,facing+PI/2.0+fall*0.35,Vector2(1.0+fall*0.25,1.0-fall*0.22))
		draw_texture_rect(corpse,Rect2(-32,-32,64,64),false,tint.darkened(0.12+fall*0.20))
		draw_set_transform(Vector2.ZERO)
		return
	if kind in ["walker","runner"] and not dead and raster_frames.size()==3:
		var state := "attack" if attack>0.0 else ("walk" if moving else "idle")
		var frame := clampi(floori((1.0-attack/maxf(attack_length,0.01))*8.0),0,7) if state=="attack" else posmod(floori(animation_clock*(14.0 if kind=="runner" else (10.0 if moving else 5.0))),8)
		var sprite: Texture2D = raster_frames[state][frame]
		draw_set_transform(Vector2.ZERO,facing+PI/2.0,Vector2.ONE)
		draw_texture_rect(sprite,Rect2(-32,-32,64,64),false,tint if kind=="walker" else tint*Color(0.84,0.84,0.77))
		draw_set_transform(Vector2.ZERO)
		return
	if kind=="soldier" and survivor_frames.size()==17 and not dead:
		_draw_survivor(moving,tint)
		return
	var stride: float = sin(time)*(11.0 if kind=="runner" else (5.0 if kind=="brute" else 8.0)) if moving else 0.0
	var lift: float = cos(time)*2.5 if moving else 0.0
	var leg_angle: float = gait_angle if moving else facing
	for side in [-1,1]:
		draw_set_transform(Vector2.ZERO,leg_angle,Vector2.ONE*scale_value)
		draw_texture_rect(BOOT_ARMOR if kind=="soldier" and equipment.get("boots",false) else BOOT,Rect2(-28+stride*side,-6+float(side)*8.0+lift*side,34,12),false,tint)
	var lunge: float = sin(clampf(attack/maxf(attack_length,0.01),0.0,1.0)*PI)*7.0
	if kind!="soldier":
		for side in [-1,1]:
			var shoulder := Vector2(1.0,float(side)*14.0).rotated(facing)
			var swing := float(side)*(0.20+sin(time+float(side)*PI/2.0)*0.22) if moving else float(side)*0.25
			var extension := lunge*0.75
			draw_set_transform(shoulder,facing+swing*(1.0-clampf(lunge/7.0,0.0,1.0))+fall*0.65,Vector2.ONE*scale_value)
			draw_texture_rect(ARM,Rect2(-6,-5,28+extension,10),false,tint)
	draw_set_transform(Vector2.from_angle(facing)*lunge,facing+fall*0.65,Vector2(scale_value*(1.0+fall*0.35),scale_value*(1.0-fall*0.12)))
	var texture: Texture2D = WARDEN if boss_skin else ACTORS.get(kind,WALKER)
	draw_texture_rect(texture,Rect2(-26,-25,52,50),false,tint*Color(0.68,0.92,0.64) if herald_skin else tint)
	if kind=="shielded" and not dead:
		draw_rect(Rect2(18,-21,7,42),Color("#343f39"))
		draw_rect(Rect2(18,-21,7,42),Color("#899587"),false,1.5)
		draw_rect(Rect2(20,-11,5,22),Color("#6b776b"))
	if kind == "soldier":
		if equipment.get("vest",false):
			draw_texture_rect(VEST,Rect2(-20,-19,30,38),false,tint)
		if equipment.get("helmet",false):
			draw_texture_rect(HELMET,Rect2(0,-12,24,24),false,tint)
		var lower: float = sin(reload_pose*PI)
		draw_set_transform(Vector2.ZERO,aim_angle+lower*0.7,Vector2.ONE)
		var gun_length: float = float(Weapons.DATA[weapon]["muzzle"])+4.0
		draw_texture_rect(GUNS[int(Weapons.DATA[weapon]["family"])],Rect2(4-recoil-lower*7.0,-7,gun_length,14),false)
		if weapon_tier>0:
			draw_rect(Rect2(7-recoil-lower*7.0,-3,5,6),Weapons.COLORS[weapon_tier])
		if flash > 0.0:
			var muzzle := 4.0+gun_length-recoil
			draw_texture_rect(MUZZLE,Rect2(muzzle-5.0,-12.0,35.0 if weapon==2 else 25.0,24.0),false,Color(1,1,1,clampf(flash/0.06,0.0,1.0)))
	draw_set_transform(Vector2.ZERO)

static func foot_state(direction: Vector2,aim: float) -> String:
	if direction.length_squared()<=0.1:
		return "idle"
	var relative := direction.normalized().rotated(-aim)
	if absf(relative.y)>0.707:
		return "strafe_right" if relative.y>0.0 else "strafe_left"
	return "run" if relative.x>0.0 and direction.length()>0.8 else "walk"

func _draw_survivor(moving: bool,tint: Color) -> void:
	var foot_key := foot_state(motion if moving else Vector2.ZERO,aim_angle)
	var feet: Array = survivor_frames["survivor_feet_"+foot_key]
	var backwards := moving and motion.normalized().dot(Vector2.from_angle(aim_angle)) < -0.707
	var index_foot := posmod(floori(time*1.25)*(-1 if backwards else 1),feet.size())
	var foot: Texture2D = feet[index_foot]
	draw_set_transform(Vector2.ZERO,aim_angle,Vector2.ONE)
	draw_texture_rect(foot,Rect2(-23,-23,46,46),false,tint*Color(0.80,0.86,0.76) if equipment.get("boots",false) else tint)
	var gun: String = Weapons.DATA[weapon]["pose"]
	var state := "reload" if reload_pose>0.0 else ("shoot" if flash>0.0 else ("move" if moving else "idle"))
	var frames: Array = survivor_frames["survivor_"+gun+"_"+state]
	var index := posmod(floori(animation_clock*12.0),frames.size())
	if state=="reload":
		index = clampi(floori(reload_pose*frames.size()),0,frames.size()-1)
	elif state=="shoot":
		index = clampi(floori((1.0-flash/0.06)*frames.size()),0,frames.size()-1)
	var torso: Texture2D = frames[index]
	draw_set_transform(Vector2.ZERO,aim_angle,Vector2.ONE)
	draw_texture_rect(torso,Rect2(-38-recoil*0.45,-38,76,76),false,tint)
	# Keep recovered gear visible without replacing the artist's frame sequences.
	if equipment.get("vest",false):
		draw_texture_rect(VEST,Rect2(-19,-16,24,32),false,tint)
	if equipment.get("helmet",false):
		draw_texture_rect(HELMET,Rect2(-7,-10,20,20),false,tint)
	if equipment.get("boots",false):
		draw_rect(Rect2(-19,-3,6,6),Color("#809478"))
	if flash>0.0:
		draw_texture_rect(MUZZLE,Rect2(float(Weapons.DATA[weapon]["muzzle"])-4.0,-10,24,20),false,Color(1,1,1,clampf(flash/0.06,0.0,1.0)))
	draw_set_transform(Vector2.ZERO)
func _exit_tree() -> void:
	raster_users = maxi(0,raster_users-1)
	if raster_users==0:
		raster_frames.clear()
		survivor_frames.clear()
		raster_checked = false
