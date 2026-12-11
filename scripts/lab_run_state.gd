extends RefCounted
class_name LabRunState

# Serializable run state; world nodes and transient combat effects stay local.
var chapter_id := "quarantine"
var current_id := "reception"
var visited: Array[String] = ["reception"]
var health := 100
var armor := 0
var arsenal: Dictionary = {}
var claimed_rewards: Array[String] = []

func can_visit(id: String) -> bool:
	return not visited.has(id) and LabRoomCatalog.next_rooms(current_id).has(id) and not LabRoomCatalog.definition(id).is_empty()

func capture(life: int,weapon: LabCombat,protection: int = 0) -> void:
	health = life
	armor = protection
	arsenal = weapon.snapshot_supply()

func commit_visit(id: String) -> bool:
	if not can_visit(id):
		return false
	current_id = id
	visited.append(id)
	return true

func claim_health_reward(life: int) -> int:
	if claimed_rewards.has(current_id) or life<=0:
		return life
	claimed_rewards.append(current_id)
	return mini(100,life+int(LabRoomCatalog.definition(current_id).get("health_reward",0)))

func serialize(status: String) -> Dictionary:
	return {"chapter_id":chapter_id,"current_id":current_id,"visited":visited.duplicate(),"health":health,"armor":armor,"arsenal":arsenal.duplicate(true),"claimed_rewards":claimed_rewards.duplicate(),"status":status}

func restore(data: Dictionary) -> bool:
	if not LabCheckpoint.valid_payload(data):
		return false
	chapter_id = str(data["chapter_id"])
	current_id = str(data["current_id"])
	visited.assign(data["visited"])
	health = int(data["health"])
	armor = int(data.get("armor",0))
	arsenal = data["arsenal"].duplicate(true)
	claimed_rewards.assign(data["claimed_rewards"])
	return true

func destination_payload(destination: String) -> Dictionary:
	if not can_visit(destination):
		return {}
	var data := serialize("idle")
	data["current_id"] = destination
	data["visited"].append(destination)
	return data
