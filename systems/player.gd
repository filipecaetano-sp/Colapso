extends CharacterBody2D
const Art = preload("res://systems/actor_art.gd")
const Weapons = preload("res://systems/weapons.gd")
const Profile = preload("res://systems/profile.gd")
const Classes = preload("res://systems/classes.gd")
var art
var class_id := "assault"
var passive_rank := 0
var active_rank := 0
var ability_cooldown := 0.0
var ability_left := 0.0
var health := 100.0
var speed := 230.0
var weapon := 0
var weapon_tiers: Array[int] = [0,0,0]
var weapon_ranks: Array[int] = [0,0,0]
var magazines: Array[int] = [12,30,6]
var reserves: Array[int] = [96,180,48]
var cooldown := 0.0
var reload_left := 0.0
var hit_guard := 0.0
var kick := Vector2.ZERO
var facing := Vector2.RIGHT
var step_timer := 0.0
var grenades := 3
var equipment: Dictionary = {"helmet":false,"vest":false,"boots":false}
func configure_class(data: Dictionary) -> void:
	class_id = Classes.valid(str(data.get("class_id","assault")))
	passive_rank = Classes.rank(data,class_id,"passive")
	active_rank = Classes.rank(data,class_id,"active")
	ability_left = 0.0
	ability_cooldown = 0.0

func activate_ability() -> bool:
	if health<=0.0 or ability_cooldown>0.0 or ability_left>0.0:
		return false
	match class_id:
		"medic":
			if health>=100.0:
				return false
			health = minf(100.0,health+30.0+active_rank*5.0)
		"heavy":
			ability_left = 7.0+active_rank*0.8
		_:
			ability_left = 6.0+active_rank*0.8
	ability_cooldown = float(Classes.DATA[class_id]["cooldown"])
	return true

func damage_reduction() -> float:
	var armor := Profile.protection(equipment)
	if class_id=="heavy":
		armor += 0.03*passive_rank
		if ability_left>0.0:
			armor = 1.0-(1.0-armor)*0.55
	return clampf(armor,0.0,0.85)

func configure_weaponry(data: Dictionary) -> void:
	for i in range(Weapons.DATA.size()):
		weapon_tiers[i] = clampi(int(data.get("weapon_tier_"+str(i),0)),0,4)
		weapon_ranks[i] = clampi(int(data.get("weapon_rank_"+str(i),0)),0,Weapons.MAX_UPGRADE)
	weapon = clampi(int(data.get("weapon_start",0)),0,Weapons.DATA.size()-1)
	art.weapon = weapon
	art.weapon_tier = weapon_tiers[weapon]
func weapon_spec(index: int=-1) -> Dictionary:
	var i := weapon if index<0 else clampi(index,0,Weapons.DATA.size()-1)
	var spec := Weapons.effective(i,weapon_tiers[i],weapon_ranks[i])
	if class_id=="assault":
		spec["damage"] *= 1.0+0.04*passive_rank
		if ability_left>0.0:
			spec["interval"] *= 0.70
	elif class_id=="medic":
		spec["reload"] *= 1.0-0.03*passive_rank
	return spec
func set_rarity(index: int,tier: int) -> void:
	if index<0 or index>=Weapons.DATA.size():
		return
	weapon_tiers[index] = maxi(weapon_tiers[index],clampi(tier,0,4))
	if index==weapon:
		art.weapon_tier = weapon_tiers[index]
func set_equipment(slot: String,enabled: bool) -> void:
	if slot not in Profile.SLOTS:
		return
	equipment[slot] = enabled
	if is_instance_valid(art):
		art.equipment = equipment.duplicate()
		art.queue_redraw()
func _ready() -> void:
	collision_layer = 2
	collision_mask = 1|4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 17.0
	shape.shape = circle
	add_child(shape)
	art = Art.new()
	add_child(art)
	art.equipment = equipment.duplicate()
func take_damage(amount: float) -> void:
	if hit_guard<=0.0:
		health = maxf(0.0,health-maxf(0.0,amount)*(1.0-damage_reduction()))
		hit_guard = 0.16
		art.hurt = 0.16
func reload() -> bool:
	var spec := weapon_spec()
	if reload_left>0.0 or magazines[weapon]>=int(spec["capacity"]) or reserves[weapon]<=0:
		return false
	reload_left = float(spec["reload"])
	return true
func switch_weapon() -> void:
	weapon = (weapon+1)%Weapons.DATA.size()
	reload_left = 0.0
	cooldown = maxf(cooldown,0.15)
	art.weapon = weapon
	art.weapon_tier = weapon_tiers[weapon]
func advance(delta: float,movement: Vector2,aim: Vector2) -> void:
	ability_cooldown = maxf(0.0,ability_cooldown-delta)
	ability_left = maxf(0.0,ability_left-delta)
	hit_guard = maxf(0.0,hit_guard-delta)
	cooldown = maxf(0.0,cooldown-delta)
	velocity = movement.limit_length()*speed*(1.06 if equipment["boots"] else 1.0)+kick
	kick = kick.move_toward(Vector2.ZERO,delta*520.0)
	move_and_slide()
	if aim.length_squared()>0.025:
		facing = aim.normalized()
	if reload_left>0.0:
		reload_left -= delta
		if reload_left<=0.0:
			var count: int = mini(int(weapon_spec()["capacity"])-magazines[weapon],reserves[weapon])
			magazines[weapon] += count
			reserves[weapon] -= count
			reload_left = 0.0
	art.reload_pose = clampf(1.0-reload_left/float(weapon_spec()["reload"]),0.0,1.0) if reload_left>0.0 else 0.0
	art.update_art(delta,velocity/maxf(speed,1.0),facing)
func consume_shot() -> bool:
	if cooldown>0.0 or reload_left>0.0 or magazines[weapon]<=0:
		return false
	magazines[weapon] -= 1
	cooldown = float(weapon_spec()["interval"])
	var spec := weapon_spec()
	art.recoil = float(spec["recoil"])
	art.flash = 0.06
	kick = -facing*float(spec["kick"])
	return true
