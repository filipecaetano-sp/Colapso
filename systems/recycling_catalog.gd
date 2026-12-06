extends RefCounted
# One-way fictional recycling recipes. No dollars, rare projects or military parts are created.
const RECIPES = {
	"iron":{"stage":2,"cost":{"scrap":12},"output":3},
	"steel":{"stage":3,"cost":{"iron":8},"output":2},
	"copper":{"stage":3,"cost":{"iron":8},"output":2},
	"parts":{"stage":4,"cost":{"steel":12,"copper":6},"output":1}
}

static func can_exchange(career: Dictionary,id: String,batches: int = 1) -> bool:
	if not RECIPES.has(id) or batches < 1 or batches > 10:
		return false
	var recipe: Dictionary = RECIPES[id]
	if int(career.get("unlocked_stage",1)) < int(recipe["stage"]):
		return false
	for key in recipe["cost"]:
		if int(career.get("loot_"+key,0)) < int(recipe["cost"][key])*batches:
			return false
	return true
