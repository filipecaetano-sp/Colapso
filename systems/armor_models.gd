extends RefCounted
# Existing equipment keeps "standard": identical protection and handling.
const MODELS := ["standard","light","assault","siege","sealed","thermal"]
const DAMAGE_TYPES := ["physical","blast","chemical","thermal"]
const SPECIALIZATIONS := ["blast","chemical","thermal"]
const MAX_CALIBRATION := 3
const DATA := {
	"standard":{"name":"Padrão","physical":1.0,"blast":1.0,"chemical":1.0,"thermal":1.0,"mobility":0.0,"handling":0.0,"color":Color.WHITE},
	"light":{"name":"Batedor","physical":0.80,"blast":0.75,"chemical":0.85,"thermal":0.85,"mobility":0.018,"handling":0.010,"color":Color("#b8c7aa")},
	"assault":{"name":"Vanguarda","physical":1.20,"blast":1.05,"chemical":0.80,"thermal":0.90,"mobility":-0.012,"handling":0.0,"color":Color("#aebdce")},
	"siege":{"name":"Bastião","physical":1.10,"blast":1.45,"chemical":0.80,"thermal":0.90,"mobility":-0.032,"handling":-0.012,"color":Color("#c9b79c")},
	"sealed":{"name":"Hazmat","physical":0.85,"blast":0.85,"chemical":1.65,"thermal":1.10,"mobility":-0.016,"handling":-0.006,"color":Color("#ddd58d")},
	"thermal":{"name":"Isolante","physical":0.90,"blast":0.95,"chemical":1.0,"thermal":1.60,"mobility":-0.010,"handling":-0.004,"color":Color("#e0ae86")}
}
const LABELS := {"physical":"Física","blast":"Explosiva","chemical":"Química","thermal":"Térmica"}
const TRAITS := {"blast":"blast_resist","chemical":"chemical_resist","thermal":"thermal_resist"}
static func normalized_model(value: Variant) -> String:
	var id := str(value)
	return id if DATA.has(id) else "standard"

static func model(item: Dictionary) -> String:
	return normalized_model(item.get("model","standard"))

static func spec(item: Dictionary) -> Dictionary:
	return DATA[model(item)]

static func choose_model(id: int,box_grade: int) -> String:
	# Deterministic independent of the existing loot RNG stream.
	var count := mini(MODELS.size(),2+clampi(box_grade,0,7))
	return MODELS[posmod(id*7+box_grade*3,count)]

static func resistance(base: float,item: Dictionary,damage_type: String,bonus: float=0.0,calibration: int=0) -> float:
	var kind := damage_type if damage_type in DAMAGE_TYPES else "physical"
	var value := maxf(0.0,base)*float(spec(item)[kind])
	if item.get("trait","")=="protection":
		value *= 1.0+bonus
	elif kind!="physical" and item.get("trait","")==TRAITS.get(kind,""):
		value *= 1.0+2.0*bonus
	if kind in SPECIALIZATIONS:
		value *= 1.0+0.12*clampi(calibration,0,MAX_CALIBRATION)
	return value

static func calibration_key(slot: String,kind: String) -> String:
	return "armor_calibration_"+slot+"_"+kind

static func cost(rank: int) -> Dictionary:
	var next := clampi(rank,0,MAX_CALIBRATION)+1
	return {"cash":100*next,"parts":4*next}
