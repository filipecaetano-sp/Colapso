extends RefCounted
# Finite survival contracts. Standard endless remains the legacy baseline.
const IDS := ["rush","siege","attrition"]
const DATA := {
	"rush":{"name":"Operação Relâmpago","brief":"Conclua 3 ondas em até 4 minutos. Inimigos chegam mais rápido.","waves":3,"seconds":240.0,"interval":0.80,"heal":12.0,"ammo":3,"grenades":1,"cash":120,"xp":120,"parts":3},
	"siege":{"name":"Cerco Total","brief":"Conclua 5 ondas, incluindo o chefe, sem cura entre ondas.","waves":5,"seconds":0.0,"interval":1.0,"heal":0.0,"ammo":3,"grenades":1,"cash":180,"xp":180,"parts":5},
	"attrition":{"name":"Recursos Escassos","brief":"Conclua 4 ondas. Só uma recarga de reserva por onda e sem granadas extras.","waves":4,"seconds":0.0,"interval":1.0,"heal":6.0,"ammo":1,"grenades":0,"cash":150,"xp":150,"parts":4}
}
static func valid(id: String) -> String:
	return id if DATA.has(id) else ""
static func spec(id: String) -> Dictionary:
	return DATA.get(id,{})
static func value(id: String,key: String,fallback: Variant) -> Variant:
	return spec(id).get(key,fallback)
static func expired(id: String,seconds: float) -> bool:
	var limit := float(value(id,"seconds",0.0))
	return limit>0.0 and seconds>limit
static func cleared(id: String,waves: int,seconds: float,health: float) -> bool:
	return not valid(id).is_empty() and waves>=int(value(id,"waves",0)) and is_finite(seconds) and seconds>0.0 and health>0.0 and not expired(id,seconds)
static func record_key(id: String,difficulty: String,field: String) -> String:
	return "challenge_"+id+"_"+difficulty+"_"+field
