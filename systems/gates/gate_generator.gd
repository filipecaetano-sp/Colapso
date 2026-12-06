extends RefCounted

# All values are provisional balance data, separate from the visual layout.
const CATALOG = [
	{"id":"damage", "category":0, "label":"DANO", "stat":"damage"},
	{"id":"rate", "category":0, "label":"CADÊNCIA", "stat":"rate"},
	{"id":"reload", "category":0, "label":"RECARGA", "stat":"reload"},
	{"id":"health", "category":0, "label":"CURA", "stat":"heal"},
	{"id":"shotgun", "category":1, "label":"ESCOPETA", "stat":"shotgun"},
	{"id":"smg", "category":1, "label":"SUBMETRALHADORA", "stat":"smg"},
	{"id":"pistol", "category":1, "label":"PISTOLA DUPLA", "stat":"dual"},
	{"id":"rifle", "category":1, "label":"FUZIL", "stat":"rifle", "min_phase":3},
	{"id":"precision", "category":1, "label":"RIFLE DE PRECISÃO", "stat":"precision", "min_phase":5},
	{"id":"risk_damage", "category":2, "label":"DANO / VIDA", "stat":"damage"},
	{"id":"risk_rate", "category":2, "label":"CADÊNCIA / VIDA", "stat":"rate"},
	{"id":"risk_reload", "category":2, "label":"RECARGA / VIDA", "stat":"reload"},
	{"id":"loss_damage", "category":3, "label":"DANO", "stat":"damage"},
	{"id":"loss_rate", "category":3, "label":"CADÊNCIA", "stat":"rate"},
	{"id":"loss_health", "category":3, "label":"VIDA", "stat":"health"},
	{"id":"loss_reload", "category":3, "label":"RECARGA", "stat":"reload"}
]
const MIN_WIDTH := 1.1
const GAP := 0.20
const MARGIN := 0.35
var rng := RandomNumberGenerator.new()

func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value

func profile(map_index: int, phase: int, difficulty: float = 0.0) -> Dictionary:
	var progress: float = clampf((float(clampi(map_index,1,40)-1) * 5.0 + float(clampi(phase,1,5)-1)) / 199.0 + difficulty * 0.15, 0.0, 1.0)
	return {
		"weights": [lerpf(65.0,35.0,progress), lerpf(20.0,15.0,progress), lerpf(10.0,25.0,progress), lerpf(5.0,25.0,progress)],
		"sizes": [lerpf(15.0,50.0,progress), lerpf(50.0,35.0,progress), lerpf(35.0,15.0,progress)],
		"bonus_max": roundi(lerpf(10.0,20.0,progress)),
		"penalty_max": roundi(lerpf(8.0,25.0,progress)),
		"rare_chance": lerpf(0.035,0.08,progress)
	}

func _weighted(weights: Array) -> int:
	var sum_weight: float = 0.0
	for weight in weights:
		sum_weight += float(weight)
	var ticket: float = rng.randf() * sum_weight
	for i in range(weights.size()):
		ticket -= float(weights[i])
		if ticket < 0.0:
			return i
	return weights.size()-1

func generate(map_index: int, phase: int, difficulty: float = 0.0, road_width: float = 9.0, player_width: float = 0.65) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var min_width: float = maxf(MIN_WIDTH, player_width + 0.35)
	var usable: float = road_width - 2.0 * MARGIN - 2.0 * GAP
	if usable < 3.0 * min_width:
		return result # Caller must provide a valid track segment, never impossible geometry.
	var p: Dictionary = profile(map_index, phase, difficulty)
	var used: Array[String] = []
	var safe := false
	for i in range(3):
		var weights: Array = p["weights"].duplicate()
		if i == 2 and not safe:
			weights[2] = 0.0
			weights[3] = 0.0
		var category: int = _weighted(weights)
		var candidates: Array[Dictionary] = []
		for item in CATALOG:
			if int(item["category"]) == category and not used.has(str(item["id"])) and (map_index > 1 or phase >= int(item.get("min_phase",1))):
				candidates.append(item)
		var gate: Dictionary = candidates[rng.randi_range(0,candidates.size()-1)].duplicate()
		used.append(str(gate["id"]))
		safe = safe or category <= 1
		var amount: int = rng.randi_range(5,int(p["bonus_max"]))
		if category == 0 and rng.randf() < float(p["rare_chance"]):
			amount += 5
		if category == 3:
			amount = -rng.randi_range(3,int(p["penalty_max"]))
		if category == 1:
			amount = 0
		if category == 2:
			amount += 5
		gate["amount"] = amount
		gate["cost"] = rng.randi_range(5,int(p["penalty_max"])) if category == 2 else 0
		result.append(gate)
	# Shuffle positions with the same seeded RNG (not global randomness).
	for i in range(2,0,-1):
		var j: int = rng.randi_range(0,i)
		var temp: Dictionary = result[i]
		result[i] = result[j]
		result[j] = temp
	# Sample each width class independently; reserve minimum clearance and fit the remainder.
	var extras: Array[float] = []
	var total_extra: float = 0.0
	for gate in result:
		var size_class: int = _weighted(p["sizes"])
		var factor: float = rng.randf_range(0.15,0.55) if size_class == 0 else (rng.randf_range(0.65,1.15) if size_class == 1 else rng.randf_range(1.35,2.0))
		extras.append(factor)
		total_extra += factor
	var free: float = usable - 3.0 * min_width
	var cursor: float = -road_width * 0.5 + MARGIN
	for i in range(3):
		var width: float = min_width + free * extras[i] / total_extra
		result[i]["width"] = width
		result[i]["x"] = cursor + width * 0.5
		cursor += width + GAP
	return result

static func select(gates: Array[Dictionary], player_x: float) -> int:
	for i in range(gates.size()):
		if absf(player_x - float(gates[i]["x"])) <= float(gates[i]["width"]) * 0.5:
			return i
	return -1
