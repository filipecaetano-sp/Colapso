extends RefCounted
class_name LabRunState

# In-memory run state. Persistent checkpoint storage is a later milestone.
var chapter_id := "quarantine"
var current_id := "reception"
var visited: Array[String] = ["reception"]
var health := 100
var arsenal: Dictionary = {}
var claimed_rewards: Array[String] = []

func can_visit(id: String) -> bool:
	return not visited.has(id) and LabRoomCatalog.next_rooms(current_id).has(id) and not LabRoomCatalog.definition(id).is_empty()

func capture(life: int,weapon: LabCombat) -> void:
	health = life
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
