extends RefCounted
# UTC calendar rotation, offline. Not a trusted competitive clock.
const Challenges = preload("res://systems/challenges.gd")
const MODIFIERS := ["armored","aggressive","reinforcements","short_rest"]
const MOD_DATA := {
	"armored":{"name":"Blindagem reforçada","brief":"Infectados com +15% de vida.","health":1.15},
	"aggressive":{"name":"Agressividade","brief":"Infectados com +15% de dano.","damage":1.15},
	"reinforcements":{"name":"Reforços","brief":"+15% de infectados por onda, respeitando o limite.","quota":1.15},
	"short_rest":{"name":"Sem fôlego","brief":"Apenas dois segundos entre ondas.","rest":2.0}
}
const REWARD := {"cash":100,"xp":100,"parts":2}
static func today() -> int:
	return maxi(0,floori(Time.get_unix_time_from_system()/86400.0))
static func contract(day: int) -> String:
	return Challenges.IDS[posmod(day,Challenges.IDS.size())] if day>=0 else ""
static func modifier(day: int) -> String:
	return MODIFIERS[posmod(floori(float(day)/float(Challenges.IDS.size())),MODIFIERS.size())] if day>=0 else ""
static func value(day: int,key: String,fallback: Variant) -> Variant:
	var spec: Dictionary = MOD_DATA.get(modifier(day),{})
	return spec.get(key,fallback)
static func day_label(day: int) -> String:
	return Time.get_date_string_from_unix_time(day*86400)
static func claimable(day: int,claimed_day: int) -> bool:
	return day>=0 and day>claimed_day
