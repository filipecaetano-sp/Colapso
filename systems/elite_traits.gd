extends RefCounted
# Original tuning: one visible trait per elite, bounded population.
const MAX_ACTIVE := 5
const DATA := {
	"armored":{"name":"Blindagem","description":"Resiste a impactos diretos, mas não à queimadura.","hp":1.30,"speed":0.90,"damage":1.0,"direct":0.75,"fire":1.0,"frost":1.0,"stagger":1.35,"color":Color("#d7c6a2")},
	"frenzied":{"name":"Frenesi","description":"Mais veloz, porém com menos vida.","hp":0.90,"speed":1.22,"damage":1.10,"direct":1.0,"fire":1.0,"frost":1.0,"stagger":1.0,"color":Color("#ff8c68")},
	"thermal":{"name":"Termorresistente","description":"Queimaduras causam menos dano; frio continua eficaz.","hp":1.15,"speed":1.0,"damage":1.0,"direct":1.0,"fire":0.40,"frost":1.0,"stagger":1.0,"color":Color("#f6b45b")},
	"cryo":{"name":"Criogênico","description":"Resiste à lentidão, mas não ao fogo.","hp":1.15,"speed":1.0,"damage":1.0,"direct":1.0,"fire":1.0,"frost":0.45,"stagger":1.0,"color":Color("#83dfff")},
	"vital":{"name":"Vitalidade","description":"Recupera vida após alguns segundos sem sofrer dano.","hp":1.20,"speed":1.0,"damage":1.0,"direct":1.0,"fire":1.0,"frost":1.0,"stagger":1.0,"color":Color("#a1eb8a")}
}
const ORDER := ["armored","frenzied","thermal","cryo","vital"]

static func multiplier(id: String,key: String) -> float:
	return float(DATA[id].get(key,1.0)) if DATA.has(id) else 1.0

static func choose(kind: String,progress: int,slot: int,active: int) -> String:
	if progress<2 or active>=MAX_ACTIVE or kind in ["warden","herald","sentinel","bloater"]:
		return ""
	var interval := maxi(7,12-progress)
	if posmod(slot,interval)!=interval-1:
		return ""
	var index := posmod(floori(float(slot)/interval)+progress,ORDER.size())
	for offset in range(ORDER.size()):
		var id: String = ORDER[posmod(index+offset,ORDER.size())]
		if (kind=="shielded" and id=="armored") or (kind=="frostguard" and id=="cryo") or (kind=="regenerator" and id=="vital"):
			continue
		return id
	return ""

static func direct_damage(id: String,amount: float,periodic: bool) -> float:
	return maxf(0.0,amount)*(1.0 if periodic else multiplier(id,"direct"))
