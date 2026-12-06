extends RefCounted
# Fictional in-game crafting economy. Only fully implemented weapons are offered.
const STARTER := "PISTOLA"
const RECIPES = {
	"PISTOLA":{"stage":1,"cash":0,"materials":{},"description":"Equilibrada e confiável."},
	"PISTOLA DUPLA":{"stage":2,"cash":600,"materials":{"scrap":240,"iron":105,"copper":22},"description":"Maior cadência e capacidade."},
	"ESCOPETA":{"stage":2,"cash":1000,"materials":{"scrap":375,"iron":180,"steel":38},"description":"Dano elevado e até três alvos próximos."},
	"SMG":{"stage":4,"cash":2400,"materials":{"scrap":1000,"iron":500,"steel":130,"parts":25},"description":"Disparos rápidos e recarga tática."},
	"FUZIL":{"stage":5,"cash":6000,"materials":{"scrap":2200,"iron":1100,"steel":380,"parts":90,"military":10},"description":"Bônus de dano contra brutamontes e chefes."},
	"RIFLE DE PRECISÃO":{"stage":5,"cash":9000,"materials":{"scrap":3200,"iron":1600,"steel":600,"copper":200,"parts":130,"military":20,"blueprint":2},"description":"Alcance longo e um segundo alvo alinhado."}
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
