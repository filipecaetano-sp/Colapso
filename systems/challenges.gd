extends RefCounted
# Finite survival contracts. Standard endless remains the legacy baseline.
const IDS := ["rush","siege","attrition"]
const SPECIAL_IDS := ["hunt","perimeter","countdown"]
const DATA := {
	"rush":{"name":"Operação Relâmpago","brief":"Conclua 3 ondas em até 4 minutos. Inimigos chegam mais rápido.","waves":3,"seconds":240.0,"interval":0.80,"heal":12.0,"ammo":3,"grenades":1,"cash":120,"xp":120,"parts":3},
	"siege":{"name":"Cerco Total","brief":"Conclua 5 ondas, incluindo o chefe, sem cura entre ondas.","waves":5,"seconds":0.0,"interval":1.0,"heal":0.0,"ammo":3,"grenades":1,"cash":180,"xp":180,"parts":5},
	"attrition":{"name":"Recursos Escassos","brief":"Conclua 4 ondas. Só uma recarga de reserva por onda e sem granadas extras.","waves":4,"seconds":0.0,"interval":1.0,"heal":6.0,"ammo":1,"grenades":0,"cash":150,"xp":150,"parts":4},
	"hunt":{"name":"Caçada de elite","brief":"Seis ondas. Derrote Arauto, Sentinela e Carcereiro nas ondas 2, 4 e 6.","waves":6,"seconds":0.0,"interval":1.0,"heal":10.0,"ammo":3,"grenades":1,"cash":300,"xp":300,"parts":7,"boss_waves":{2:"herald",4:"sentinel",6:"warden"},"quota":0.80},
	"perimeter":{"name":"Perímetro crítico","brief":"Quatro ondas. Proteja o sinalizador por 15 segundos acumulados em cada onda e elimine a horda.","waves":4,"seconds":0.0,"interval":1.0,"heal":10.0,"ammo":3,"grenades":1,"cash":220,"xp":220,"parts":5,"hold":15.0},
	"countdown":{"name":"Protocolo de emergência","brief":"Quatro ondas. Cada onda deve ser eliminada em até 100 segundos de combate, sem contar intervalos.","waves":4,"seconds":0.0,"interval":0.85,"heal":8.0,"ammo":3,"grenades":1,"cash":240,"xp":240,"parts":6,"wave_seconds":100.0}
}
static func all_ids() -> Array:
	return IDS+SPECIAL_IDS
static func boss_kind(id: String,wave: int) -> String:
	var schedule: Dictionary = spec(id).get("boss_waves",{})
	return str(schedule.get(wave,""))
static func custom_boss_schedule(id: String) -> bool:
	return spec(id).has("boss_waves")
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
