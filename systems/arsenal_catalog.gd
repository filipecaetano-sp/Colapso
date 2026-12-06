extends RefCounted
# Fictional in-game crafting economy. Only fully implemented weapons are offered.
const STARTER := "PISTOLA"
const RECIPES = {
	"PISTOLA":{"stage":1,"cash":0,"materials":{},"description":"Equilibrada e confiável."},
	"PISTOLA DUPLA":{"stage":2,"cash":450,"materials":{"scrap":160,"iron":70,"copper":15},"description":"Maior cadência e capacidade."},
	"ESCOPETA":{"stage":2,"cash":750,"materials":{"scrap":250,"iron":120,"steel":25},"description":"Dano elevado e até três alvos próximos."},
	"SMG":{"stage":4,"cash":1500,"materials":{"scrap":600,"iron":300,"steel":80,"parts":15},"description":"Disparos rápidos e recarga tática."},
	"FUZIL":{"stage":5,"cash":3500,"materials":{"scrap":1200,"iron":600,"steel":200,"parts":50,"military":5},"description":"Bônus de dano contra brutamontes e chefes."},
	"RIFLE DE PRECISÃO":{"stage":5,"cash":5000,"materials":{"scrap":1600,"iron":800,"steel":300,"copper":100,"parts":65,"military":10,"blueprint":1},"description":"Alcance longo e um segundo alvo alinhado."}
}

static func ownership_key(kind: String) -> String:
	return "weapon_"+kind.to_lower().replace(" ","_").replace("ã","a")

static func owned(career: Dictionary, kind: String) -> bool:
	return RECIPES.has(kind) and (kind == STARTER or bool(career.get(ownership_key(kind),false)))

static func selected(career: Dictionary) -> String:
	var kind: String = str(career.get("selected_weapon",STARTER))
	return kind if owned(career,kind) else STARTER

static func can_craft(career: Dictionary,kind: String) -> bool:
	if not RECIPES.has(kind) or owned(career,kind):
		return false
	var recipe: Dictionary = RECIPES[kind]
	if int(career.get("unlocked_stage",1)) < int(recipe["stage"]) or int(career.get("cash",0)) < int(recipe["cash"]):
		return false
	for key in recipe["materials"]:
		if int(career.get("loot_"+key,0)) < int(recipe["materials"][key]):
			return false
	return true
