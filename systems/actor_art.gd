extends Node2D
const Weapons = preload("res://systems/weapons.gd")
const ARM = preload("res://assets/art/infected_arm.svg")
const MUZZLE = preload("res://assets/art/muzzle.svg")
const BOOT = preload("res://assets/art/boot.svg")
const BOOT_ARMOR = preload("res://assets/art/boot_armor.svg")
const HELMET = preload("res://assets/art/helmet_armor.svg")
const VEST = preload("res://assets/art/vest_armor.svg")
const SOLDIER = preload("res://assets/art/soldier.svg")
const WARDEN = preload("res://assets/art/warden.svg")
const HERALD = preload("res://assets/art/herald.svg")
const CONTACT = preload("res://assets/art/contact_shadow.svg")
const SHOOT_DURATION := 0.12
# Original, user-approved generated artwork, isolated and arranged in 6x4 cells.
const CIVILIAN_ATLAS = preload("res://assets/art/infected01/civilian.png")
const CIVILIAN_CELL := 256
# Infectada hospitalar 02: user-supplied transparent PNG, packed into
# padded native RGBA cells by tools/prepare_runner02.py before import.
const RUNNER_ATLAS_PATH := "res://assets/art/infected02/infectada02_runner.png"
const PRIMORDIAL_PATH := "res://assets/art/primordial01/primordial.png"
const PREDATOR_PATH := "res://assets/art/predador02/predador.png"
var predator_atlas: Texture2D
var predator_visual := false
var elite_directional_visual := false
const PRIMORDIAL_CELL := 128
const PRIMORDIAL_COLUMNS := 22
const DIRECTIONAL_BOUNDS_PATH := "res://assets/art/directional_bounds.json"
static var directional_bounds_loaded := false
static var directional_bounds: Dictionary = {}
static var directional_full_reference := false

static func load_directional_bounds() -> void:
	if directional_bounds_loaded:
		return
	directional_bounds_loaded = true
	if not FileAccess.file_exists(DIRECTIONAL_BOUNDS_PATH):
		return
	var raw = JSON.parse_string(FileAccess.get_file_as_string(DIRECTIONAL_BOUNDS_PATH))
	if not raw is Dictionary or int(raw.get("schema",0))!=1 or int(raw.get("cell",0))!=128 or int(raw.get("guard",0))!=2:
		return
	var families = raw.get("families",{})
	if not families is Dictionary:
		return
	for family in ["predator","primordial"]:
		var entry = families.get(family,{})
		if not entry is Dictionary:
			continue
		var frames = entry.get("frames",[])
		if not frames is Array or frames.size()!=176:
			continue
		var regions: Array[Rect2] = []
		for item in frames:
			if not item is Array or item.size()!=4:
				break
			var rect := Rect2(float(item[0]),float(item[1]),float(item[2]),float(item[3]))
			if rect.size.x<=0.0 or rect.size.y<=0.0 or not Rect2(0,0,128,128).encloses(rect):
				break
			regions.append(rect)
		if regions.size()==176:
			directional_bounds[family] = regions

static func directional_frame_bounds(family: String,row: int,frame: int) -> Rect2:
	var regions: Array = directional_bounds.get(family,[])
	if regions.size()!=176:
		return Rect2(0,0,128,128)
	return regions[posmod(row,8)*22+clampi(frame,0,21)]

static func trimmed_destination(full: Rect2,bounds: Rect2) -> Rect2:
	# Keep the original texel-to-world mapping and center; rotation and
	# mirroring are applied by the existing transform, not by this rect.
	var ratio := full.size/128.0
	return Rect2(full.position+bounds.position*ratio,bounds.size*ratio)

func _draw_directional_region(texture: Texture2D,full: Rect2,source: Rect2,row: int,frame: int,tint: Color) -> void:
	var family := "predator" if uses_predator_atlas() else "primordial"
	var bounds := directional_frame_bounds(family,row,frame)
	if directional_full_reference or bounds==Rect2(0,0,128,128):
		draw_texture_rect_region(texture,full,source,tint,false,true)
		return
	draw_texture_rect_region(texture,trimmed_destination(full,bounds),Rect2(source.position+bounds.position,bounds.size),tint,false,true)

const PRIMORDIAL_DRAW_SIZE := 144.0
const PREDATOR_DRAW_SIZE := 120.0
# Presentation-only scale. Atlas pixels, actor transform, collision and
# attack geometry deliberately remain independent of sprite size.
const PRIMORDIAL_VISUAL_SCALE := 2.35
const PREDATOR_VISUAL_SCALE := 2.10
var primordial_atlas: Texture2D
var primordial_attack_variant := 0
var primordial_death_row := -1
var primordial_death_heading := 0.0
const PRIMORDIAL_FADE_START := 21.0
const PRIMORDIAL_FADE_END := 25.0
var primordial_attack_active := false
var primordial_direction_index := -1
var primordial_stagger_left := 0.0
var primordial_stagger_length := 0.0
var primordial_warning_heading := 0.0
var primordial_warning_range := 0.0
var primordial_warning_half_angle := 0.0
const RUNNER_CELL := 272
const RUNNER_DRAW_SIZE := 86.0
var runner_atlas: Texture2D
const CIVILIAN_DRAW_SIZE := 92.0
const CIVILIAN_FRAME_COUNT := 23
const CIVILIAN_COLUMNS := 6
const CIVILIAN_DECAY_TIMES := [3.5,8.0,14.0,20.0]
const CIVILIAN_CORPSE_START := 18
var corpse_age := 0.0

static func civilian_decay_stage(age: float) -> int:
	var stage := 0
	for threshold in CIVILIAN_DECAY_TIMES:
		if age>=float(threshold):
			stage += 1
	return stage

static func civilian_frame_region(index: int) -> Rect2:
	var i := clampi(index,0,CIVILIAN_FRAME_COUNT-1)
	return Rect2(Vector2(i%CIVILIAN_COLUMNS,floori(float(i)/float(CIVILIAN_COLUMNS)))*CIVILIAN_CELL,Vector2.ONE*CIVILIAN_CELL)

func uses_civilian_atlas() -> bool:
	return kind=="walker" and not boss_skin

func uses_runner_atlas() -> bool:
	return kind=="runner" and not boss_skin and runner_atlas!=null

func uses_primordial_atlas() -> bool:
	return kind=="brute" and not predator_visual and (not boss_skin or elite_directional_visual) and primordial_atlas!=null

func uses_predator_atlas() -> bool:
	return (kind=="predator" or predator_visual) and predator_atlas!=null

func uses_directional_atlas() -> bool:
	return uses_primordial_atlas() or uses_predator_atlas()

func directional_texture() -> Texture2D:
	return predator_atlas if kind=="predator" or predator_visual else primordial_atlas

static func primordial_direction(heading: float) -> int:
	# The eight authored rows are N, NE, E, SE, S, SW, W, NW.
	return posmod(roundi(heading/(PI/4.0))+2,8)

# Keep the current authored view until heading crosses its sector by
# another six degrees. This avoids flicker around diagonal boundaries.
static func primordial_stable_direction(heading: float,previous: int) -> int:
	if previous<0 or previous>=8:
		return primordial_direction(heading)
	var previous_heading := float(previous-2)*PI/4.0
	if absf(angle_difference(previous_heading,heading))<=PI/8.0+deg_to_rad(6.0):
		return previous
	return primordial_direction(heading)

# Select the animation at the actual attack event, not on the next
# visual tick. Retain the committed view throughout the strike.
func begin_attack(windup: float,aim: Vector2,variant: int=-1) -> void:
	attack = maxf(0.01,windup)
	attack_length = attack
	if uses_directional_atlas():
		primordial_attack_variant = clampi(variant,0,1) if variant>=0 else 1-primordial_attack_variant
		primordial_attack_active = true
		if aim.length_squared()>0.01:
			facing = aim.angle()
		primordial_direction_index = primordial_direction(facing)
	queue_redraw()

func set_primordial_warning(heading: Vector2,reach: float,arc_dot: float) -> void:
	primordial_warning_heading = heading.angle() if heading.length_squared()>0.01 else facing
	primordial_warning_range = maxf(0.0,reach)
	primordial_warning_half_angle = acos(clampf(arc_dot,-1.0,1.0))
	queue_redraw()

func primordial_warning_visible() -> bool:
	return kind in ["brute","predator"] and not boss_skin and not dead and attack>0.0 and primordial_warning_range>0.0

func _draw_primordial_warning() -> void:
	if not primordial_warning_visible():
		return
	var progress := 1.0-clampf(attack/maxf(attack_length,0.01),0.0,1.0)
	var half := primordial_warning_half_angle
	var reach := primordial_warning_range
	var start := primordial_warning_heading-half
	var finish := primordial_warning_heading+half
	var alpha := 0.17+0.36*progress
	var color := Color(0.88,0.57,0.34,alpha)
	# Exact unscaled world-space range. No particles, text or full-screen flash.
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2.ZERO,reach,start,finish,24,color,1.5,true)
	for angle in [start,finish]:
		draw_line(Vector2.from_angle(angle)*reach*0.76,Vector2.from_angle(angle)*reach,color,1.5,true)
	var inner := reach*(0.78+0.22*progress)
	draw_arc(Vector2.ZERO,inner,start,finish,24,Color(color.r,color.g,color.b,alpha*0.45),1.0,true)

static func primordial_corpse_opacity(age: float) -> float:
	return 1.0-smoothstep(PRIMORDIAL_FADE_START,PRIMORDIAL_FADE_END,age)

func begin_primordial_stagger(duration: float) -> void:
	if uses_directional_atlas():
		primordial_stagger_length = maxf(0.03,duration)
		primordial_stagger_left = primordial_stagger_length
		queue_redraw()

static func primordial_region(direction: int,frame: int) -> Rect2:
	return Rect2(Vector2(clampi(frame,0,21),posmod(direction,8))*PRIMORDIAL_CELL,Vector2.ONE*PRIMORDIAL_CELL)

func primordial_frame() -> int:
	if dead:
		return 19+mini(2,floori(clampf(fall,0.0,1.0)*3.0))
	if hurt>0.0:
		return 15 if hurt>0.06 else 16
	if attack>0.0 or strike_left>0.0:
		return 9+primordial_attack_variant*3+civilian_attack_frame(attack,attack_length,strike_left,strike_duration)-10
	if primordial_stagger_left>0.0:
		return 17 if primordial_stagger_left>primordial_stagger_length*0.5 else 18
	if impact_offset.length_squared()>4.0 and not moving_visual:
		return 17 if impact_offset.length_squared()>16.0 else 18
	if moving_visual:
		return (6 if (directional_running if directional_gait_initialized else move_blend>=0.92) else 3)+cycle_index(stride_phase,3)
	return posmod(floori(animation_clock*3.0),3)

func directional_visual_scale() -> float:
	return PREDATOR_VISUAL_SCALE if uses_predator_atlas() else PRIMORDIAL_VISUAL_SCALE

func directional_draw_size() -> float:
	var base_size := PREDATOR_DRAW_SIZE if uses_predator_atlas() else PRIMORDIAL_DRAW_SIZE
	return base_size*directional_visual_scale()*(1.25 if boss_skin else 1.0)

func directional_draw_rect() -> Rect2:
	var size_value := directional_draw_size()
	return Rect2(-Vector2.ONE*size_value*0.5,Vector2.ONE*size_value)

func directional_shadow_scale(base_scale: Vector2) -> Vector2:
	return base_scale*directional_visual_scale()

# Source poses are not guaranteed to match the printed direction labels.
# Primordial's SE row faces left; use the mirrored SW view instead.
func directional_source_row(row: int,_frame: int) -> int:
	return 5 if uses_primordial_atlas() and row==3 else row

func directional_source_mirrored(row: int,_frame: int) -> bool:
	return uses_primordial_atlas() and row==3

func directional_pose_angle(row: int,_frame: int,heading: float) -> float:
	if dead:
		return (death_rotation*0.35+corpse_turn)*death_progress(fall)
	var canonical := float(row-2)*PI/4.0
	# The diagonal poses are closer to lateral views than their labels.
	# A small projection correction is preferable to rotating the entire
	# standing sprite by 90 degrees. Preserve the authored upright pose.
	var correction := 0.0
	match row:
		1,5:
			correction = -deg_to_rad(12.0)
		3,7:
			correction = deg_to_rad(12.0)
	return correction+clampf(angle_difference(canonical,heading),-PI/8.0,PI/8.0)

func _draw_primordial(tint: Color) -> void:
	var frame := primordial_frame()
	# Lock the death row to avoid a perspective flip halfway through the fall.
	var heading := death_facing if dead else facing
	var direction_index := primordial_direction(heading) if primordial_direction_index<0 else primordial_direction_index
	if dead and primordial_death_row>=0:
		direction_index = primordial_death_row
	var source_row := directional_source_row(direction_index,frame)
	var region := primordial_region(source_row,frame)
	var center := civilian_body_offset()
	var angle := directional_pose_angle(direction_index,frame,heading)
	var gait_scale := Vector2.ONE
	if not dead and moving_visual and frame>=3 and frame<=8:
		var phase := stride_phase*TAU
		var strength := minf(move_blend,1.0)
		center += Vector2.from_angle(heading).orthogonal()*sin(phase)*1.25*strength
		center.y -= (0.5-0.5*cos(phase*2.0))*1.65*strength
		angle += sin(phase)*0.025*strength
		gait_scale = Vector2(1.0+sin(phase*2.0)*0.012*strength,1.0-sin(phase*2.0)*0.012*strength)
	var flip := directional_source_mirrored(direction_index,frame)
	var modulation := tint
	if dead:
		modulation.a *= primordial_corpse_opacity(corpse_age)
	draw_set_transform(center,angle,gait_scale*Vector2(-1.0,1.0) if flip else gait_scale)
	var rect := directional_draw_rect()
	_draw_directional_region(directional_texture(),rect,region,source_row,frame,modulation)
	draw_set_transform(Vector2.ZERO)

func uses_native_infected_atlas() -> bool:
	return uses_civilian_atlas() or uses_runner_atlas()

static func runner_frame_region(index: int) -> Rect2:
	var i := clampi(index,0,CIVILIAN_FRAME_COUNT-1)
	return Rect2(Vector2(i%CIVILIAN_COLUMNS,floori(float(i)/float(CIVILIAN_COLUMNS)))*RUNNER_CELL,Vector2.ONE*RUNNER_CELL)

func runner_frame() -> int:
	# Movement strength is relative to each actor's own speed; a normal
	# runner at 144 px/s is already running, not walking.
	if dead or hurt>0.0 or attack>0.0 or strike_left>0.0 or not moving_visual:
		return civilian_frame()
	return (6 if move_blend>=0.72 else 2)+cycle_index(stride_phase,4)

func native_infected_frame() -> int:
	return runner_frame() if uses_runner_atlas() else civilian_frame()

func civilian_frame() -> int:
	if dead:
		if fall<1.0:
			return 15+mini(2,floori(fall*3.0))
		return CIVILIAN_CORPSE_START+civilian_decay_stage(corpse_age)
	if hurt>0.0:
		return 13 if hurt>0.06 else 14
	if attack>0.0 or strike_left>0.0:
		return civilian_attack_frame(attack,attack_length,strike_left,strike_duration)
	if moving_visual:
		return (6 if move_blend>1.06 else 2)+cycle_index(stride_phase,4)
	return posmod(floori(animation_clock*2.0),2)

# Windup advances to the contact pose; recovery holds contact briefly before retracting.
static func civilian_attack_frame(windup: float,length: float,recovery: float,duration: float) -> int:
	if windup>0.0:
		var p := 1.0-clampf(windup/maxf(0.01,length),0.0,1.0)
		return 10+mini(2,floori(p*3.0))
	var remaining := clampf(recovery/maxf(0.01,duration),0.0,1.0)
	return 12 if remaining>0.5 else (11 if remaining>0.2 else 10)

func civilian_visual_heading(direction: Vector2,aim: Vector2) -> Vector2:
	# Pathfinding can move sideways relative to the target. Animate the actual
	# travel direction except during committed attacks and hit reactions.
	if (uses_native_infected_atlas() or uses_directional_atlas()) and attack<=0.0 and strike_left<=0.0 and hurt<=0.0 and direction.length_squared()>0.025:
		return direction
	return aim

func civilian_body_offset() -> Vector2:
	return death_direction*death_travel*death_progress(fall) if dead else impact_offset

static func civilian_frame_angle(frame: int,heading: float) -> float:
	# Frame 17 ends head-right, while the settled corpse frames face left.
	if frame==17:
		return heading
	if frame>=18:
		return heading-PI
	return heading-PI/2.0

# The runner sheet has diagonal gait and right-facing attack poses;
# compensate their authored directions without altering gameplay heading.
static func runner_frame_angle(frame: int,heading: float) -> float:
	if frame>=17:
		return civilian_frame_angle(frame,heading)
	if frame in [11,12]:
		return heading
	if frame in [2,3,4,5,6,7,8,9,15,16]:
		return heading-PI/4.0
	return heading-PI/2.0

func _draw_native_infected(tint: Color) -> void:
	var is_runner := uses_runner_atlas()
	var frame := native_infected_frame()
	var settled := death_progress(fall) if dead else 0.0
	var center := civilian_body_offset()
	var heading := death_facing+death_rotation*settled+corpse_turn if dead else facing
	var angle := runner_frame_angle(frame,heading) if is_runner else civilian_frame_angle(frame,heading)
	var sway := sin(stride_phase*TAU)*0.04 if moving_visual and not dead else 0.0
	var breathing := 1.0+sin(animation_clock*TAU*0.65)*0.008 if frame<2 else 1.0
	draw_set_transform(center,angle+sway,Vector2.ONE*breathing)
	var draw_size := RUNNER_DRAW_SIZE if is_runner else CIVILIAN_DRAW_SIZE
	var rect := Rect2(-Vector2.ONE*draw_size*0.5,Vector2.ONE*draw_size)
	var atlas: Texture2D = runner_atlas if is_runner else CIVILIAN_ATLAS
	var region := runner_frame_region(frame) if is_runner else civilian_frame_region(frame)
	draw_texture_rect_region(atlas,rect,region,tint,false,true)
	draw_set_transform(Vector2.ZERO)

# Visual-only locomotion profiles: cycles/s, stride, lift, turn rate, reach,
# torso sway, shoulder swing. Keep gameplay damage, speed and hitboxes intact.
const MOTION_PROFILES := {
	"soldier": [1.75,8.0,2.5,24.0,7.0,0.0,0.22],
	"walker": [1.30,7.0,2.8,13.0,7.0,0.065,0.34],
	"runner": [2.65,12.0,3.4,22.0,10.0,0.035,0.40],
	"predator": [2.25,11.0,3.2,20.0,9.0,0.035,0.40],
	"brute": [1.04,5.5,2.0,8.5,10.0,0.055,0.19],
	"spitter": [1.50,6.0,2.2,14.0,4.0,0.065,0.15],
	"charger": [1.95,10.0,2.6,12.0,12.0,0.042,0.23],
	"shielded": [1.15,5.0,1.5,9.0,6.0,0.025,0.10],
	"bloater": [0.96,4.5,2.5,8.0,5.0,0.095,0.24],
	"regenerator": [1.60,8.0,3.0,15.0,8.0,0.075,0.35],
	"frostguard": [1.08,5.0,1.7,9.5,8.0,0.025,0.13],
	"boss": [0.83,4.0,1.6,7.0,12.0,0.035,0.15]
}
const INFECTED_PALETTES := [Color(1,1,1),Color(0.79,0.86,0.77),Color(0.89,0.76,0.65),Color(0.74,0.80,0.91)]
var appearance_variant := -1
var visual_profile: Array = MOTION_PROFILES["soldier"]

static func motion_profile(actor_kind: String,is_boss: bool=false) -> Array:
	return MOTION_PROFILES["boss" if is_boss else actor_kind] if MOTION_PROFILES.has("boss" if is_boss else actor_kind) else MOTION_PROFILES["walker"]

static func attack_extension(windup: float,length: float,recovery: float,duration: float) -> float:
	if windup>0.0:
		var p := 1.0-clampf(windup/maxf(length,0.01),0.0,1.0)
		return p*p*(3.0-2.0*p)
	if recovery>0.0:
		var p := clampf(recovery/maxf(duration,0.01),0.0,1.0)
		return p*p*(3.0-2.0*p)
	return 0.0

const SPITTER = preload("res://assets/art/spitter.svg")
const CHARGER = preload("res://assets/art/charger.svg")
const REGENERATOR = preload("res://assets/art/regenerator.svg")
const FROSTGUARD = preload("res://assets/art/frostguard.svg")
const SHIELDED = preload("res://assets/art/shielded.svg")
const BLOATER = preload("res://assets/art/bloater.svg")
const CLASS_GEAR = {"assault":preload("res://assets/art/class_assault.svg"),"medic":preload("res://assets/art/class_medic.svg"),"heavy":preload("res://assets/art/class_heavy.svg")}
const ACTORS = {"regenerator":REGENERATOR,"frostguard":FROSTGUARD,"soldier":SOLDIER,"spitter":SPITTER,"charger":CHARGER,"shielded":SHIELDED,"bloater":BLOATER}
const GUNS = [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]
var kind := "soldier"
var class_id := "assault"
var armor_ranks: Dictionary = {}
var ability_glow := 0.0
var armor_overlay := true
static var gear_textures: Dictionary = {}
const GEAR_KEYS := ["class_assault","class_medic","class_heavy","vest","helmet","boots"]

func gear_texture(key: String,fallback: Texture2D) -> Texture2D:
	return gear_textures.get(key,fallback)

func configure_identity(id: String,ranks: Dictionary) -> void:
	class_id = id if CLASS_GEAR.has(id) else "assault"
	armor_ranks = ranks.duplicate()
	queue_redraw()

func identity_texture() -> Texture2D:
	return gear_texture("class_"+class_id,CLASS_GEAR[class_id])

func requires_custom_atlas() -> bool:
	return (not boss_skin and kind in ["walker","runner","brute","predator"]) or elite_directional_visual

func body_texture() -> Texture2D:
	if kind=="predator" or predator_visual:
		return predator_atlas
	if elite_directional_visual:
		return primordial_atlas
	if boss_skin:
		return HERALD if herald_skin else WARDEN
	match kind:
		"walker":
			return CIVILIAN_ATLAS
		"runner":
			return runner_atlas
		"brute":
			return primordial_atlas
	return ACTORS.get(kind,SOLDIER)

func _draw_operator_kit(tint: Color) -> void:
	if equipment.get("gloves",false):
		for side in [-1,1]:
			draw_rect(Rect2(11,float(side)*8.0-3.0,7,6),Color("#879b99")*tint)
	if equipment.get("pants",false):
		for side in [-1,1]:
			draw_rect(Rect2(-21,float(side)*7.0-4.0,10,8),Color("#566969")*tint)
	# Class is a gameplay identity, not an automatically equipped bulky mesh.
	# Keep the identity texture for inventory, not as an unconditional overlay.
	if equipment.get("vest",false):
		draw_texture_rect(VEST,Rect2(-16,-14,22,28),false,tint*Color(0.76,0.81,0.73))
		var rank := clampi(int(armor_ranks.get("vest",0)),0,5)
		for i in range(rank):
			draw_rect(Rect2(-17+float(i)*3.1,-15,2.2,3.0),Color("#b9b8a0")*tint)
	if equipment.get("helmet",false):
		draw_texture_rect(HELMET,Rect2(-7,-10,20,20),false,tint*Color(0.76,0.81,0.73))
		if int(armor_ranks.get("helmet",0))>0:
			draw_line(Vector2(-5,-8),Vector2(5,-8),Color("#b3c0bd")*tint,1.5,true)
var elite_marker := Color(0,0,0,0)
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
static var survivor_frames: Dictionary = {}
static var raster_users := 0
var animation_clock := 0.0
var stride_phase := 0.0
var directional_running := false
var directional_gait_initialized := false

static func gait_is_running(blend: float,was_running: bool) -> bool:
	return blend>=0.83 if was_running else blend>=0.97

static func gait_cycle_rate(base_rate: float,strength: float) -> float:
	return base_rate*clampf(strength,0.0,1.4)*1.24
var move_blend := 0.0
var moving_visual := false
var foot_pose := "idle"
var shot_pose_left := 0.0
var shot_pose_duration := SHOOT_DURATION
# Separate direction channels for future directional player art. The
# production raster rig retains its continuous, aim-relative foot poses.
var operator_aim_row := 2
var operator_move_row := 2
var operator_layered_hold := 0.0
const KNIFE_POSE_DURATION := 0.32
var knife_pose_left := 0.0
var knife_heading := 0.0

func begin_knife(heading: float) -> void:
	if kind!="soldier" or dead:
		return
	knife_heading = heading
	knife_pose_left = KNIFE_POSE_DURATION
	queue_redraw()

func knife_pose_active() -> bool:
	return kind=="soldier" and not dead and knife_pose_left>0.0

static func knife_sweep(progress: float) -> float:
	var t := clampf(progress,0.0,1.0)
	if t<0.20:
		return lerpf(0.0,-0.96,smoothstep(0.0,0.20,t))
	if t<0.64:
		return lerpf(-0.96,0.96,smoothstep(0.20,0.64,t))
	return lerpf(0.96,0.0,smoothstep(0.64,1.0,t))

# The approved rifle atlas has no knife pose. Use the existing independent
# feet and an original articulated arm/blade pose only for the short action.
func _draw_knife(tint: Color,moving: bool) -> void:
	var phase := clampf(1.0-knife_pose_left/KNIFE_POSE_DURATION,0.0,1.0)
	var sweep := knife_sweep(phase)
	if survivor_frames.size()==17:
		var feet: Array = survivor_frames["survivor_feet_"+operator_lower_key(moving)]
		var foot: Texture2D = feet[operator_lower_frame(moving,feet.size())]
		draw_set_transform(Vector2.ZERO,aim_angle,Vector2.ONE)
		draw_texture_rect(foot,Rect2(-23,-23,46,46),false,tint)
	else:
		draw_set_transform(Vector2.ZERO,gait_angle,Vector2.ONE)
		draw_texture_rect(BOOT,Rect2(-22,-12,28,9),false,tint)
		draw_texture_rect(BOOT,Rect2(-22,3,28,9),false,tint)
	var lean := sin(phase*PI)*3.0
	draw_set_transform(Vector2.from_angle(knife_heading)*lean,knife_heading,Vector2.ONE)
	draw_texture_rect(SOLDIER,Rect2(-26,-25,52,50),false,tint)
	_draw_operator_kit(tint)
	var shoulder := Vector2(2,12).rotated(knife_heading)
	var arm_angle := knife_heading+sweep
	var elbow := shoulder+Vector2.from_angle(arm_angle)*12.0
	var hand := elbow+Vector2.from_angle(arm_angle-0.12)*13.0
	draw_line(shoulder,elbow,Color("#212c25")*tint,10.0,true)
	draw_line(shoulder,elbow,Color("#67715b")*tint,7.0,true)
	draw_line(elbow,hand,Color("#38463b")*tint,8.0,true)
	draw_circle(hand,4.5,Color("#202a27")*tint)
	draw_set_transform(hand,arm_angle,Vector2.ONE)
	draw_rect(Rect2(-2,-2,8,4),Color("#393a32")*tint)
	draw_line(Vector2(5,-4),Vector2(5,4),Color("#7b817a")*tint,2.0,true)
	draw_colored_polygon(PackedVector2Array([Vector2(6,-3),Vector2(21,-2),Vector2(25,0),Vector2(6,3)]),Color("#aebbb9")*tint)
	draw_line(Vector2(7,-2),Vector2(21,-1),Color("#e0e7e4")*tint,1.0,true)
	draw_set_transform(Vector2.ZERO)
var render_culled := false

# Hide only the art CanvasItem. CharacterBody, damage, routing, state
# timers and animation phase continue at their original rate.
func set_render_culled(value: bool) -> void:
	if render_culled==value:
		return
	render_culled = value
	visible = not value
	if not value:
		queue_redraw()
const OPERATOR_LAYER_HOLD := 0.32
# First in-game use of the approved concept: carbine only. Other weapons
# still use the established layered rig. No baked muzzle-flash frames.
const OPERATOR_PATH := "res://assets/art/operator_runtime/operator.png"
const OPERATOR_CARBINE := 3
const OPERATOR_DRAW_SIZE := 112.0
# Median opaque x in a seven-pixel strip at 55% of each pose's occupied
# height, measured from the verified concept atlas. This is an approximate
# pelvis anchor, not a new rig; do not move the collision or gameplay muzzle.
const OPERATOR_ANCHOR_X := [
	[-1,1,-1,0,-1,-1,1,-2,-3,-2,-4,-13,-11,-11,-2,-3,-4,2,-1,-2,5,2],
	[-4,-3,-3,-4,-6,-4,-6,-6,-10,-13,-13,-15,-13,-12,-12,-5,-9,-7,-7,-6,-4,2],
	[-14,-14,-13,-12,-11,-10,-9,-12,-11,-13,-16,-18,-18,-20,-16,-13,-15,-12,-9,-8,-7,-1],
	[-10,-11,-8,-8,-5,-2,-5,-13,-8,-16,-17,-19,-16,-15,-13,-12,-12,-11,-7,-1,7,-1],
	[0,-1,1,0,0,2,1,4,2,0,-1,0,0,0,-1,-1,0,2,4,2,-4,8],
	[3,2,2,3,4,4,8,5,5,-1,-4,-9,-10,-11,-1,0,1,2,0,0,1,6],
	[9,9,9,10,8,6,5,3,5,12,14,7,6,10,8,7,11,9,7,2,0,2],
	[2,1,1,1,-1,-2,1,-1,-3,7,5,3,1,1,4,2,3,0,1,1,2,2]
]
var operator_death_row := 2
var operator_enabled := false
var operator_atlas: Texture2D
var strike_left := 0.0
var strike_duration := 0.12
var reload_active := false
var impact_offset := Vector2.ZERO
var death_rotation := 0.0
var corpse_turn := 0.0
var death_duration := 0.30
var death_facing := 0.0

static func cycle_index(phase: float,count: int,backward: bool=false) -> int:
	return posmod(floori(phase*float(maxi(1,count)))*(-1 if backward else 1),maxi(1,count))

static func death_progress(progress: float) -> float:
	return 1.0-pow(1.0-clampf(progress,0.0,1.0),3.0)

func begin_shot(interval: float=SHOOT_DURATION) -> void:
	shot_pose_duration = clampf(interval,0.03,SHOOT_DURATION)
	shot_pose_left = shot_pose_duration
	if kind=="soldier" and moving_visual:
		operator_layered_hold = OPERATOR_LAYER_HOLD
	queue_redraw()

func clear_weapon_animation() -> void:
	shot_pose_left = 0.0
	flash = 0.0
	recoil = 0.0
	knife_pose_left = 0.0
	operator_layered_hold = 0.0
	end_reload()
func begin_reload() -> void:
	reload_active = true
	reload_pose = 0.0
	if kind=="soldier" and moving_visual:
		operator_layered_hold = OPERATOR_LAYER_HOLD
	shot_pose_left = 0.0
	flash = 0.0
	recoil = 0.0
	queue_redraw()
func end_reload() -> void:
	reload_active = false
	reload_pose = 0.0
	queue_redraw()
func finish_attack(duration: float=0.12) -> void:
	strike_duration = maxf(0.03,duration)
	strike_left = strike_duration
	primordial_warning_range = 0.0
	queue_redraw()
func cancel_attack() -> void:
	attack = 0.0
	strike_left = 0.0
	primordial_attack_active = false
	primordial_warning_range = 0.0
	queue_redraw()
func react_to_hit(force: Vector2) -> void:
	impact_offset = (impact_offset+force*0.025).limit_length(6.0 if boss_skin else 10.0)
	queue_redraw()
func begin_operator_knockdown() -> void:
	if dead or kind!="soldier" or not operator_enabled:
		return
	clear_weapon_animation()
	begin_death(-Vector2.from_angle(aim_angle),8.0)
	death_facing = aim_angle
	operator_death_row = primordial_direction(death_facing)
	death_duration = 0.60
	queue_redraw()

func reset_operator_knockdown() -> void:
	dead = false
	fall = 0.0
	corpse_age = 0.0
	death_travel = 0.0
	corpse_turn = 0.0
	death_rotation = 0.0
	impact_offset = Vector2.ZERO
	hurt = 0.0
	move_blend = 0.0
	moving_visual = false
	foot_pose = "idle"
	motion = Vector2.ZERO
	stride_phase = 0.0
	operator_aim_row = primordial_direction(aim_angle)
	operator_move_row = operator_aim_row
	clear_weapon_animation()
	queue_redraw()

func begin_death(force: Vector2,travel: float) -> void:
	corpse_age = 0.0
	corpse_turn = 0.0
	dead = true
	fall = 0.0
	death_direction = force.normalized() if force.length_squared()>0.01 else Vector2.from_angle(facing)
	death_facing = facing
	primordial_death_row = primordial_direction(facing) if primordial_direction_index<0 else primordial_direction_index
	primordial_death_heading = float(primordial_death_row-2)*PI/4.0
	death_travel = clampf(travel,0.0,22.0)
	death_rotation = clampf(sin(death_direction.angle()-facing)*0.58,-0.58,0.58)
	death_duration = 0.32 if uses_runner_atlas() else (0.42 if uses_civilian_atlas() else (0.48 if boss_skin or kind in ["brute","bloater"] else (0.23 if kind=="runner" else 0.30)))
	impact_offset = Vector2.ZERO
	cancel_attack()
	end_reload()
	queue_redraw()
func _ready() -> void:
	visual_profile = motion_profile(kind,boss_skin)
	if kind=="soldier" and operator_enabled:
		if ResourceLoader.exists(OPERATOR_PATH):
			var operator_candidate := load(OPERATOR_PATH) as Texture2D
			if operator_candidate!=null and operator_candidate.get_size()==Vector2(2816,1024):
				operator_atlas = operator_candidate
		if operator_atlas==null and OS.get_environment("COLAPSO_REQUIRE_OPERATOR")=="1":
			push_error("Required operator runtime atlas unavailable")
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if kind=="runner" and not boss_skin and ResourceLoader.exists(RUNNER_ATLAS_PATH):
		var candidate := load(RUNNER_ATLAS_PATH) as Texture2D
		if candidate!=null and candidate.get_size()==Vector2(RUNNER_CELL*6,RUNNER_CELL*4):
			runner_atlas = candidate

	if kind=="brute" and (not boss_skin or elite_directional_visual) and not predator_visual and ResourceLoader.exists(PRIMORDIAL_PATH):
		var monster_texture := load(PRIMORDIAL_PATH) as Texture2D
		if monster_texture!=null and monster_texture.get_size()==Vector2(PRIMORDIAL_COLUMNS*PRIMORDIAL_CELL,8*PRIMORDIAL_CELL):
			primordial_atlas = monster_texture

	if (kind=="predator" or predator_visual) and ResourceLoader.exists(PREDATOR_PATH):
		var candidate_predator := load(PREDATOR_PATH) as Texture2D
		if candidate_predator!=null and candidate_predator.get_size()==Vector2(PRIMORDIAL_COLUMNS*PRIMORDIAL_CELL,8*PRIMORDIAL_CELL):
			predator_atlas = candidate_predator
	if uses_directional_atlas():
		load_directional_bounds()
	if requires_custom_atlas():
		if body_texture()==null:
			push_error("Required custom monster atlas unavailable: "+kind)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if appearance_variant<0:
		appearance_variant = posmod(get_instance_id(),INFECTED_PALETTES.size())
	if kind!="soldier":
		stride_phase = float(posmod(get_instance_id(),97))/97.0
		animation_clock = float(posmod(get_instance_id(),31))*0.071
	raster_users += 1
	if raster_users==1:
		for key in GEAR_KEYS:
			var gear_path := "res://assets/art/generated/gear_%s.png" % key
			if ResourceLoader.exists(gear_path):
				var texture = load(gear_path)
				if texture is Texture2D:
					gear_textures[key] = texture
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
	if dead:
		var previous_frame := native_infected_frame() if uses_native_infected_atlas() else -1
		corpse_age += delta
		if fall<1.0:
			fall = minf(1.0,fall+delta/maxf(death_duration,0.01))
			if not render_culled:
				queue_redraw()
		elif uses_native_infected_atlas() and previous_frame!=native_infected_frame():
			queue_redraw()
		elif uses_directional_atlas() and corpse_age>=PRIMORDIAL_FADE_START and corpse_age-delta<PRIMORDIAL_FADE_END:
			queue_redraw()
		return
	animation_clock = fposmod(animation_clock+delta,120.0)
	ability_glow = maxf(0.0,ability_glow-delta*1.5)
	var strength := clampf(direction.length(),0.0,1.4)
	move_blend = move_toward(move_blend,strength,delta*8.0)
	moving_visual = move_blend>0.18 if not moving_visual else move_blend>0.10
	time += delta*move_blend*(15.0 if kind=="runner" else (8.5 if kind=="brute" else 12.0))
	var cycle_rate := move_blend*float(visual_profile[0])
	if uses_directional_atlas():
		directional_running = gait_is_running(move_blend,directional_running)
		directional_gait_initialized = true
		cycle_rate = gait_cycle_rate(float(visual_profile[0]),move_blend)
	stride_phase = fposmod(stride_phase+delta*cycle_rate,1.0)
	if uses_directional_atlas():
		primordial_stagger_left = maxf(0.0,primordial_stagger_left-delta)
		var attacking_now := attack>0.0 or strike_left>0.0
		if attacking_now and not primordial_attack_active:
			primordial_attack_variant = 1-primordial_attack_variant
			if aim.length_squared()>0.01:
				facing = aim.angle()
			primordial_direction_index = primordial_direction(facing)
		primordial_attack_active = attacking_now
	hurt = maxf(0.0,hurt-delta)
	attack = maxf(0.0,attack-delta)
	strike_left = maxf(0.0,strike_left-delta)
	shot_pose_left = maxf(0.0,shot_pose_left-delta)
	knife_pose_left = maxf(0.0,knife_pose_left-delta)
	impact_offset = impact_offset.move_toward(Vector2.ZERO,delta*55.0)
	motion = direction
	if aim.length_squared()>0.01:
		aim_angle = aim.angle()
	if kind=="soldier":
		operator_aim_row = primordial_direction(aim_angle)
		if direction.length_squared()>0.025:
			operator_move_row = primordial_stable_direction(direction.angle(),operator_move_row)
		operator_layered_hold = maxf(0.0,operator_layered_hold-delta)
		if not moving_visual:
			operator_layered_hold = 0.0
		elif operator_needs_independent_gait(direction,aim_angle) or reload_active or shot_pose_left>0.0 or flash>0.0:
			operator_layered_hold = OPERATOR_LAYER_HOLD
	var visual_heading := civilian_visual_heading(direction,aim)
	if uses_directional_atlas():
		# Resolve commitment after timers have advanced; do not retain an
		# obsolete attack row for another frame after recovery.
		primordial_attack_active = attack>0.0 or strike_left>0.0
		if not primordial_attack_active:
			if direction.length_squared()>0.025:
				# Actual translation, not target bearing or a slowly lerped
				# angle. A sharp turn must change the row on this tick.
				facing = direction.angle()
				primordial_direction_index = primordial_direction(facing)
			else:
				moving_visual = false
				move_blend = 0.0
				if hurt<=0.0 and primordial_stagger_left<=0.0 and aim.length_squared()>0.01:
					facing = aim.angle()
					primordial_direction_index = primordial_direction(facing)
	else:
		if visual_heading.length_squared()>0.01:
			facing = lerp_angle(facing,visual_heading.angle(),minf(1.0,delta*float(visual_profile[3])))
	if direction.length_squared()>0.025:
		gait_angle = lerp_angle(gait_angle,direction.angle(),minf(1.0,delta*18.0))
	if not moving_visual:
		foot_pose = "idle"
	elif direction.length_squared()>0.025:
		foot_pose = foot_state(direction,aim_angle)
		if foot_pose=="idle":
			foot_pose = "walk"
	recoil = move_toward(recoil,0.0,delta*36.0)
	flash = maxf(0.0,flash-delta)
	if not render_culled:
		queue_redraw()
func _draw() -> void:
	var scale_value := 1.65 if boss_skin else (1.28 if kind in ["brute","bloater"] else (1.15 if kind=="charger" else 1.0))
	if kind!="soldier" and not uses_directional_atlas() and not uses_native_infected_atlas():
		scale_value *= 1.20
	var tint := Color(1.0,0.69,0.60) if hurt>0.0 else (Color(0.85,0.94,0.64) if kind=="bloater" else Color.WHITE)
	if dead:
		tint = Color(0.72,0.69,0.60,0.95)
	# Keep the approved artwork's native colors, except for hit/death feedback.
	var shadow_center := Vector2(3,5)
	var shadow_scale := Vector2.ONE*scale_value
	var shadow_alpha := 0.65
	if uses_native_infected_atlas() or uses_directional_atlas() or uses_operator_atlas():
		shadow_center += civilian_body_offset()
		if uses_directional_atlas():
			shadow_scale = directional_shadow_scale(shadow_scale)
		if uses_runner_atlas():
			shadow_scale *= Vector2(0.82,0.92)
		if dead:
			shadow_scale *= Vector2(1.0+0.28*death_progress(fall),1.0-0.32*death_progress(fall))
			shadow_alpha *= 1.0-0.08*float(civilian_decay_stage(corpse_age))
			if uses_directional_atlas():
				shadow_alpha *= primordial_corpse_opacity(corpse_age)
	draw_set_transform(shadow_center,death_facing if dead and kind=="soldier" else 0.0,shadow_scale)
	draw_texture_rect(CONTACT,Rect2(-31,-26,62,52),false,Color(1,1,1,shadow_alpha))
	# Status rings and warning markers must remain at the actor's normal origin.
	draw_set_transform(Vector2(3,5),0.0,Vector2.ONE*scale_value)
	if attack>0.0 and not dead and kind in ["spitter","charger"]:
		var tint_warning := Color(0.75,0.86,0.34,0.65) if kind=="spitter" else Color(0.91,0.48,0.29,0.65)
		draw_arc(Vector2.ZERO,30.0,aim_angle-0.5,aim_angle+0.5,18,tint_warning,2.5,true)
	if not dead:
		if kind=="soldier" and ability_glow>0.0:
			var color := Color("#9dbfd5") if class_id=="heavy" else (Color("#83d0ab") if class_id=="medic" else Color("#e5a175"))
			color.a = minf(0.68,ability_glow)
			draw_arc(Vector2.ZERO,28.0,0.0,TAU,32,color,2.0,true)
		if burning:
			draw_arc(Vector2.ZERO,28.0,0.0,TAU,28,Color(1.0,0.40,0.12,0.72),2.0,true)
			for i in range(4):
				var flame := Vector2.from_angle(animation_clock*2.0+i*PI/2.0)*25.0
				draw_circle(flame,2.8+sin(animation_clock*9.0+i),Color(1.0,0.63,0.25,0.8))
		if frozen:
			draw_arc(Vector2.ZERO,32.0,0.0,TAU,28,Color(0.48,0.86,1.0,0.80),2.0,true)
	_draw_primordial_warning()
	if not dead and elite_marker.a>0.0:
		draw_set_transform(Vector2.ZERO)
		var marker := Vector2(0,-52)
		draw_colored_polygon(PackedVector2Array([marker+Vector2(0,-7),marker+Vector2(7,0),marker+Vector2(0,7),marker+Vector2(-7,0)]),Color(0.05,0.07,0.08,0.94))
		draw_polyline(PackedVector2Array([marker+Vector2(0,-7),marker+Vector2(7,0),marker+Vector2(0,7),marker+Vector2(-7,0),marker+Vector2(0,-7)]),elite_marker,2.0,true)
	var moving: bool = moving_visual and not dead
	if uses_directional_atlas():
		_draw_primordial(tint)
		return
	if uses_native_infected_atlas():
		_draw_native_infected(tint if not dead else Color(0.89,0.84,0.79,0.98))
		return
	# Never fall through to the legacy vector rig for a replaced monster.
	# Missing textures are a build error; no silent old sprite substitution.
	if requires_custom_atlas():
		draw_set_transform(Vector2.ZERO)
		return
	if knife_pose_active():
		_draw_knife(tint,moving)
		return
	if operator_draws_full_body(moving):
		_draw_operator_carbine(moving,tint)
		return
	if kind=="soldier" and survivor_frames.size()==17 and not dead:
		_draw_survivor(moving,tint)
		return
	var stride: float = sin(stride_phase*TAU)*float(visual_profile[1])*minf(1.0,move_blend) if moving else 0.0
	var lift: float = cos(stride_phase*TAU)*float(visual_profile[2])*minf(1.0,move_blend) if moving else 0.0
	var leg_angle: float = gait_angle if moving else facing
	var settled := death_progress(fall) if dead else 0.0
	var body_offset := death_direction*death_travel*settled if dead else impact_offset
	var body_angle := death_facing+death_rotation*settled if dead else facing
	for side in [-1,1]:
		draw_set_transform(body_offset,body_angle if dead else leg_angle,Vector2.ONE*scale_value)
		draw_texture_rect(gear_texture("boots",BOOT_ARMOR) if kind=="soldier" and equipment.get("boots",false) else BOOT,Rect2(-28+stride*side,-6+float(side)*8.0+lift*side,34,12),false,tint)
	var extension_ratio := attack_extension(attack,attack_length,strike_left,strike_duration)
	var lunge := extension_ratio*float(visual_profile[4])
	var torso_sway := sin(stride_phase*TAU)*float(visual_profile[5])*minf(1.0,move_blend) if moving else 0.0
	if kind!="soldier":
		for side in [-1,1]:
			var shoulder := body_offset+Vector2(1.0,float(side)*14.0).rotated(body_angle)
			var swing := float(side)*(0.20+sin(stride_phase*TAU+float(side)*PI/2.0)*float(visual_profile[6])) if moving else float(side)*0.25
			var extension := lunge*0.75
			draw_set_transform(shoulder,body_angle+swing*(1.0-extension_ratio)+settled*float(side)*0.75,Vector2.ONE*scale_value)
			draw_texture_rect(ARM,Rect2(-6,-5,28+extension,10),false,tint)
	draw_set_transform(body_offset+Vector2.from_angle(body_angle)*lunge,body_angle+torso_sway,Vector2(scale_value*(1.0+settled*0.35),scale_value*(1.0-settled*0.12)))
	var texture: Texture2D = body_texture()
	draw_texture_rect(texture,Rect2(-26,-25,52,50),false,tint)
	if kind=="bloater" and not dead:
		var pulse := 0.28+0.12*sin(animation_clock*5.0)
		draw_circle(Vector2(-6,0),10,Color(0.68,0.65,0.26,pulse))
	if kind == "soldier":
		_draw_operator_kit(tint)
		var lower: float = sin(reload_pose*PI)
		draw_set_transform(Vector2.ZERO,aim_angle+lower*0.7,Vector2.ONE)
		var gun_length: float = float(Weapons.DATA[weapon]["muzzle"])+4.0
		var gun_texture: Texture2D = Weapons.preview_texture(weapon) if weapon>=6 else GUNS[int(Weapons.DATA[weapon]["family"])]
		draw_texture_rect(gun_texture,Rect2(4-recoil-lower*7.0,-7,gun_length,14),false)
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

func uses_operator_atlas() -> bool:
	return kind=="soldier" and operator_enabled and operator_atlas!=null and (dead or weapon==OPERATOR_CARBINE)

# The approved carbine atlas is a single coherent rig. Do not change
# body identity when strafing, shooting or reloading. Non-carbine weapons
# still require their own authored weapon/gait rig until replaced.
static func operator_needs_independent_gait(direction: Vector2,aim: float) -> bool:
	if direction.length_squared()<=0.025:
		return false
	return absf(direction.normalized().cross(Vector2.from_angle(aim)))>=0.65

func operator_draws_full_body(_moving: bool) -> bool:
	return uses_operator_atlas()

# The source diagonal firing poses for SE/SW point horizontally or
# toward the wrong side. Substitute the clean side pose and rotate its
# projection by the residual angle; never rotate the physical actor.
func operator_render_row(moving: bool) -> int:
	if dead:
		return operator_death_row
	var row := operator_aim_row
	if not moving or operator_upper_state(moving) in ["shoot","reload"]:
		if row==3:
			return 2
		if row==5:
			return 6
	return row

func operator_render_angle(row: int) -> float:
	return angle_difference(float(row-2)*PI/4.0,aim_angle)

func operator_render_column(moving: bool) -> int:
	if dead:
		return 19+mini(2,floori(clampf(fall,0.0,1.0)*3.0))
	var state := operator_upper_state(moving)
	if state=="reload":
		return 14+operator_upper_frame("reload",3)
	if hurt>0.0:
		return 17 if hurt>0.08 else 18
	if state=="shoot":
		# 11–13 contain inconsistent baked flashes; use clean aim poses
		# with real-time recoil and the game's correctly oriented flash.
		return 9+mini(1,operator_upper_frame("shoot",3))
	if moving:
		var reverse := motion.normalized().dot(Vector2.from_angle(aim_angle)) < -0.707
		var start := 6 if foot_pose=="run" else 3
		return start+cycle_index(stride_phase,3,reverse)
	return 9+posmod(floori(animation_clock*3.0),2)

func operator_pose_anchor(row: int,column: int) -> Vector2:
	return Vector2(float(OPERATOR_ANCHOR_X[clampi(row,0,7)][clampi(column,0,21)])*OPERATOR_DRAW_SIZE/128.0,0.0)

func operator_pose_angle(row: int,column: int) -> float:
	if not dead:
		return operator_render_angle(row)
	# Last prone frames face right in rows 0–4 and left in rows 5–7.
	# Lock the heading at knockdown rather than following subsequent input.
	if column==21:
		return angle_difference(0.0 if row<=4 else PI,death_facing)
	return angle_difference(float(row-2)*PI/4.0,death_facing)

func _draw_operator_carbine(moving: bool,tint: Color) -> void:
	var row := operator_render_row(moving)
	var column := operator_render_column(moving)
	var angle := operator_pose_angle(row,column)
	var center := civilian_body_offset() if dead else impact_offset-Vector2.from_angle(aim_angle)*recoil*0.35
	# Compensate horizontal silhouette drift from the rifle and gait.
	# Keep the prone frame centered after the body settles.
	if column<21:
		center -= operator_pose_anchor(row,column).rotated(angle)
	draw_set_transform(center,angle,Vector2.ONE)
	var region := primordial_region(row,column)
	var size_value := Vector2.ONE*OPERATOR_DRAW_SIZE
	draw_texture_rect_region(operator_atlas,Rect2(-size_value*0.5,size_value),region,tint,false,true)
	# Keep the flash at the same world-space muzzle as the gameplay trace.
	# Do not overlay the old rig's armor on the incompatible body geometry.
	if flash>0.0 and not reload_active and not dead:
		draw_set_transform(Vector2.ZERO,aim_angle,Vector2.ONE)
		draw_texture_rect(MUZZLE,Rect2(float(Weapons.DATA[weapon]["muzzle"])-4.0,-10,24,20),false,Color(1,1,1,clampf(flash/0.06,0.0,1.0)))
	draw_set_transform(Vector2.ZERO)

func operator_upper_state(moving: bool) -> String:
	if reload_active or reload_pose>0.0:
		return "reload"
	if shot_pose_left>0.0 or flash>0.0:
		return "shoot"
	return "move" if moving else "idle"

func operator_upper_frame(state: String,count: int) -> int:
	if state=="reload":
		return clampi(floori(clampf(reload_pose,0.0,1.0)*count),0,maxi(0,count-1))
	if state=="shoot":
		var progress := 1.0-clampf(shot_pose_left/maxf(0.01,shot_pose_duration),0.0,1.0)
		return clampi(floori(progress*count),0,maxi(0,count-1))
	if state=="move":
		return cycle_index(stride_phase,count)
	return posmod(floori(animation_clock*5.0),maxi(1,count))

func operator_lower_key(moving: bool) -> String:
	return foot_pose if moving else "idle"

func operator_lower_frame(moving: bool,count: int) -> int:
	var backwards := moving and motion.normalized().dot(Vector2.from_angle(aim_angle)) < -0.707
	return cycle_index(stride_phase,count,backwards)

func _draw_survivor(moving: bool,tint: Color) -> void:
	var foot_key := operator_lower_key(moving)
	var feet: Array = survivor_frames["survivor_feet_"+foot_key]
	var index_foot := operator_lower_frame(moving,feet.size())
	var foot: Texture2D = feet[index_foot]
	draw_set_transform(Vector2.ZERO,aim_angle,Vector2.ONE)
	draw_texture_rect(foot,Rect2(-23,-23,46,46),false,tint*Color(0.80,0.86,0.76) if equipment.get("boots",false) else tint)
	if equipment.get("boots",false) and int(armor_ranks.get("boots",0))>0:
		var step := sin(stride_phase*TAU)*5.0 if moving else 0.0
		for side in [-1,1]:
			draw_texture_rect(BOOT_ARMOR,Rect2(-19+step*float(side),float(side)*6.0-3.0,15,6),false,tint*Color(0.76,0.81,0.73))
	var gun: String = Weapons.DATA[weapon]["pose"]
	var state := operator_upper_state(moving)
	var frames: Array = survivor_frames["survivor_"+gun+"_"+state]
	var index := operator_upper_frame(state,frames.size())
	var torso: Texture2D = frames[index]
	draw_set_transform(impact_offset,aim_angle,Vector2.ONE)
	draw_texture_rect(torso,Rect2(-38-recoil*0.45,-38,76,76),false,tint)
	# Class harnesses and recovered armor share the animated torso transform.
	_draw_operator_kit(tint)
	if flash>0.0:
		draw_texture_rect(MUZZLE,Rect2(float(Weapons.DATA[weapon]["muzzle"])-4.0,-10,24,20),false,Color(1,1,1,clampf(flash/0.06,0.0,1.0)))
	draw_set_transform(Vector2.ZERO)
func _exit_tree() -> void:
	raster_users = maxi(0,raster_users-1)
	if raster_users==0:
		survivor_frames.clear()
		gear_textures.clear()
