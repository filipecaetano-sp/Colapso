extends "res://systems/enemy.gd"
# The Warden uses normal obstacle-aware pursuit, plus committed special attacks.
const TITLE := "CARCEREIRO"
const BASE_HEALTH := 950.0
const PULSE_RADIUS := 145.0
const RECOVERY := 0.65
var variant := "warden"
var max_health := BASE_HEALTH
var special_damage_scale := 1.0

func display_name() -> String:
	return "SENTINELA" if variant=="sentinel" else ("ARAUTO" if variant=="herald" else TITLE)

func pulse_radius() -> float:
	return 185.0 if variant=="sentinel" else (170.0 if variant=="herald" else PULSE_RADIUS)
var phase := 1
var special_timer := 2.5
var warning_left := 0.0
var warning_total := 0.0
var recovery_left := 0.0
var special := ""
var attack_index := 0
var locked_aim := Vector2.RIGHT
var anchor_point := Vector2.ZERO
var marked_point := Vector2.ZERO
const MARK_RADIUS := 95.0
const CROSS_RANGE := 340.0
const CROSS_HALF_WIDTH := 35.0
signal shockwave(at: Vector2)

func configure_actor_art() -> void:
	art.boss_skin = true
	art.herald_skin = variant=="herald"
	art.elite_directional_visual = true
	art.predator_visual = variant=="herald"
	if variant=="sentinel":
		art.self_modulate = Color(0.76,0.88,1.0)

func _ready() -> void:
	kind = "brute"
	super._ready()
	max_health = 1050.0 if variant=="sentinel" else (760.0 if variant=="herald" else BASE_HEALTH)
	health = max_health
	health_ceiling = max_health
	speed = 62.0
	damage = 24.0
	art.queue_redraw()
	for child in get_children():
		if child is CollisionShape2D and child.shape is CircleShape2D:
			child.shape.radius = 23.0

func phase_for_health() -> int:
	var ratio := health/maxf(max_health,1.0)
	return 3 if ratio<=0.33 else (2 if ratio<=0.66 else 1)

func begin_special(pattern: String) -> void:
	special = pattern
	anchor_point = global_position
	locked_aim = global_position.direction_to(target.global_position)
	if locked_aim.length_squared()<0.01:
		locked_aim = Vector2.RIGHT
	marked_point = target.global_position
	warning_total = 1.25 if pattern in ["marked","cross"] else (1.15 if pattern=="pulse" or pattern=="nova" else 0.85)
	warning_left = warning_total
	velocity = Vector2.ZERO
	windup = 0.0
	charge_left = 0.0
	art.begin_attack(warning_left,locked_aim,attack_index%2)
	queue_redraw()

func advance(delta: float) -> void:
	if dead or not is_instance_valid(target):
		return
	phase = phase_for_health()
	speed = [52.0,65.0,76.0][phase-1] if variant=="sentinel" else [62.0,74.0,88.0][phase-1]
	if warning_left>0.0:
		warning_left = maxf(0.0,warning_left-delta)
		velocity = Vector2.ZERO
		art.update_art(delta,Vector2.ZERO,locked_aim)
		if warning_left<=0.0:
			_resolve_special()
			recovery_left = RECOVERY
			special_timer = [4.5,3.8,3.0][phase-1]
		queue_redraw()
		return
	if recovery_left>0.0:
		recovery_left = maxf(0.0,recovery_left-delta)
		velocity = Vector2.ZERO
		art.update_art(delta,Vector2.ZERO,locked_aim)
		return
	special_timer = maxf(0.0,special_timer-delta)
	if special_timer<=0.0 and windup<=0.0 and stagger<=0.0 and _clear_attack():
		var distance := global_position.distance_to(target.global_position)
		if distance<380.0:
			attack_index += 1
			var pattern := "pulse" if distance<160.0 or (phase>=2 and attack_index%2==0) else "fan"
			if variant=="herald" and attack_index%2==1:
				pattern = "marked" if phase>=2 and attack_index%4==3 else "nova"
			elif variant=="sentinel":
				pattern = "cross" if phase>=2 or distance>=160.0 else "pulse"
			begin_special(pattern)
			return
	super.advance(delta)

static func cross_contact(diff: Vector2,heading: Vector2) -> bool:
	if heading.length_squared()<0.01:
		return false
	var local := diff.rotated(-heading.angle()).abs()
	return (local.x<=CROSS_RANGE and local.y<=CROSS_HALF_WIDTH) or (local.y<=CROSS_RANGE and local.x<=CROSS_HALF_WIDTH)

func _special_damage(amount: float) -> void:
	if target.has_method("take_typed_damage"):
		target.take_typed_damage(amount,"blast")
	else:
		target.take_damage(amount)

func _resolve_special() -> void:
	if special=="pulse":
		shockwave.emit(anchor_point)
		if target.global_position.distance_to(anchor_point)<=pulse_radius() and _clear_attack():
			_special_damage((28.0 if phase<3 else 35.0)*special_damage_scale)
	elif special=="cross":
		shockwave.emit(anchor_point)
		if cross_contact(target.global_position-anchor_point,locked_aim) and _clear_attack():
			_special_damage((26.0+float(phase)*3.0)*special_damage_scale)
	elif special=="marked":
		shockwave.emit(marked_point)
		if target.global_position.distance_to(marked_point)<=MARK_RADIUS and get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(marked_point,target.global_position,1)).is_empty():
			_special_damage((22.0 if phase<3 else 29.0)*special_damage_scale)
	elif special=="nova":
		var total := 6+phase*2
		for i in range(total):
			spit.emit(global_position,locked_aim.rotated(TAU*float(i)/float(total)),(10.0+phase*2.0)*special_damage_scale)
	elif special=="fan":
		var count := 3 if phase==1 else (5 if phase==2 else 7)
		for i in range(count):
			var angle := (float(i)-float(count-1)/2.0)*0.18
			spit.emit(global_position,locked_aim.rotated(angle),(12.0 if phase<3 else 15.0)*special_damage_scale)
	special = ""
	art.attack = 0.0
	art.finish_attack(0.22)

func hit(amount: float,force: Vector2=Vector2.ZERO) -> bool:
	if dead:
		return false
	# Special windups are committed. Ordinary hit feedback still plays,
	# but continuous SMG fire cannot permanently stun the boss.
	var killed := super.hit(maxf(0.0,amount),force*0.25)
	if not killed and warning_left>0.0:
		art.attack = warning_left
		art.attack_length = warning_total
	stagger = 0.0
	push = Vector2.ZERO
	if killed:
		warning_left = 0.0
		special = ""
		queue_redraw()
	else:
		phase = phase_for_health()
	return killed

func _draw() -> void:
	if dead or warning_left<=0.0:
		return
	var progress := 1.0-warning_left/maxf(warning_total,0.01)
	var tint := Color(0.97,0.28,0.19,0.7)
	if special=="pulse":
		draw_circle(Vector2.ZERO,pulse_radius(),Color(0.85,0.14,0.10,0.10+progress*0.16))
		draw_arc(Vector2.ZERO,pulse_radius(),0.0,TAU,64,tint,3.0,true)
		draw_arc(Vector2.ZERO,pulse_radius()*progress,0.0,TAU,48,tint,2.0,true)
	elif special=="cross":
		# Draw the exact committed four lanes; diagonal gaps are safe.
		for i in range(4):
			var axis := locked_aim.rotated(PI*0.5*float(i))
			var normal := axis.orthogonal()*CROSS_HALF_WIDTH
			draw_colored_polygon(PackedVector2Array([-normal,normal,axis*CROSS_RANGE+normal,axis*CROSS_RANGE-normal]),Color(0.85,0.18,0.12,0.10+progress*0.16))
			draw_line(-normal,axis*CROSS_RANGE-normal,tint,2.0,true)
			draw_line(normal,axis*CROSS_RANGE+normal,tint,2.0,true)
	elif special=="marked":
		var local_mark := to_local(marked_point)
		draw_circle(local_mark,MARK_RADIUS,Color(0.85,0.18,0.12,0.12+progress*0.18))
		draw_arc(local_mark,MARK_RADIUS,0.0,TAU,48,tint,3.0,true)
		draw_arc(local_mark,MARK_RADIUS*progress,0.0,TAU,48,tint,2.0,true)
	elif special=="nova":
		var total := 6+phase*2
		for i in range(total):
			var direction := locked_aim.rotated(TAU*float(i)/float(total))
			draw_line(Vector2.ZERO,direction*350.0,Color(0.74,0.85,0.32,0.6),2.0,true)
		draw_arc(Vector2.ZERO,58.0,0.0,TAU,32,Color(0.74,0.85,0.32,0.8),3.0,true)
	else:
		var angle := locked_aim.angle()
		draw_arc(Vector2.ZERO,350.0,angle-0.57,angle+0.57,30,tint,2.0,true)
		for side in [-1,1]:
			draw_line(Vector2.ZERO,Vector2.from_angle(angle+float(side)*0.57)*350.0,tint,2.0,true)
		draw_line(Vector2.ZERO,locked_aim*350.0,Color(1.0,0.65,0.3,0.5),2.0,true)
