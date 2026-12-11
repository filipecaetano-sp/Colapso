extends RefCounted
class_name LabRunState

# In-memory run state. Persistent checkpoint storage is a later milestone.
var chapter_id := "quarantine"
var current_id := "reception"
var visited: Array[String] = ["reception"]
var health := 100
var arsenal: Dictionary = {}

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
