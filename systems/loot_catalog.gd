extends RefCounted
# Exclusive weighted roll per kill; unallocated probability yields no drop.
const ITEMS = {
	"scrap":{"label":"Sucata","short":"SUC","rarity":"Comum","chance":0.35,"color":Color(0.69,0.63,0.53),"min":1,"max":3},
	"iron":{"label":"Ferro","short":"FE","rarity":"Comum","chance":0.20,"color":Color(0.64,0.70,0.73),"min":1,"max":2},
	"steel":{"label":"Aço","short":"AÇO","rarity":"Incomum","chance":0.08,"color":Color(0.52,0.72,0.53),"min":1,"max":2},
	"copper":{"label":"Cobre","short":"CU","rarity":"Incomum","chance":0.05,"color":Color(0.80,0.48,0.27),"min":1,"max":2},
	"parts":{"label":"Componentes","short":"CMP","rarity":"Raro","chance":0.025,"color":Color(0.44,0.68,0.90),"min":1,"max":1},
	"military":{"label":"Peças militares","short":"MIL","rarity":"Épico","chance":0.005,"color":Color(0.76,0.53,0.91),"min":1,"max":1},
	"blueprint":{"label":"Fragmentos de projeto","short":"PRJ","rarity":"Lendário","chance":0.001,"color":Color(0.94,0.72,0.31),"min":1,"max":1}
}

static func empty() -> Dictionary:
	var bag: Dictionary = {}
	for key in ITEMS:
		bag[key] = 0
	return bag

static func roll(rng: RandomNumberGenerator, kind: String, stage: int) -> Dictionary:
	if kind == "boss":
		return {"id":"military","count":2}
	var bonus: float = (1.35 if kind == "brute" else 1.0)*(1.0+0.035*clampi(stage-1,0,4))
	var rare_bonus: float = 1.6 if kind == "brute" else 1.0
	var value: float = rng.randf()
	# Rare entries first; probabilities remain mutually exclusive.
	var keys: Array = ITEMS.keys()
	keys.reverse()
	for key in keys:
		var item: Dictionary = ITEMS[key]
		var chance: float = float(item["chance"])*bonus
		if key in ["parts","military","blueprint"]:
			chance *= rare_bonus
		value -= chance
		if value < 0.0:
			return {"id":key,"count":rng.randi_range(int(item["min"]),int(item["max"]))}
	return {}

static func retained(bag: Dictionary, won: bool) -> Dictionary:
	var result := empty()
	for key in ITEMS:
		var count: int = maxi(0,int(bag.get(key,0)))
		# Preserve scarce crafting components even on failure.
		result[key] = count if won or key in ["parts","military","blueprint"] else ceili(count*0.5)
	return result

static func total(bag: Dictionary) -> int:
	var amount := 0
	for key in ITEMS:
		amount += maxi(0,int(bag.get(key,0)))
	return amount
