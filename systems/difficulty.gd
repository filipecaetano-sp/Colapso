extends RefCounted
# All values are tunable in one catalog. Normal is the legacy baseline.
const IDS := ["normal","hard","nightmare"]
const DATA := {
	"normal":{"name":"Normal","health":1.0,"damage":1.0,"quota":1.0,"interval":1.0,"reward":1.0},
	"hard":{"name":"Difícil","health":1.20,"damage":1.15,"quota":1.15,"interval":0.90,"reward":1.20},
	"nightmare":{"name":"Pesadelo","health":1.45,"damage":1.30,"quota":1.25,"interval":0.80,"reward":1.40}
}
const WAVE_MODS := ["armored","rush","frenzy"]
const MOD_DATA := {
	"":{"name":"","health":1.0,"damage":1.0,"interval":1.0},
	"armored":{"name":"Couraçados","health":1.15,"damage":1.0,"interval":1.0},
	"rush":{"name":"Investida","health":1.0,"damage":1.0,"interval":0.85},
	"frenzy":{"name":"Frenesi","health":1.0,"damage":1.12,"interval":1.0}
}
static func valid(value: Variant) -> String:
	var id := str(value)
	return id if DATA.has(id) else "normal"
static func spec(id: String) -> Dictionary:
	return DATA[valid(id)]
static func title(id: String) -> String:
	return str(spec(id)["name"])
static func scale(id: String,key: String) -> float:
	return float(spec(id).get(key,1.0))
static func quota(id: String,base: int,cap: int=180) -> int:
	return clampi(ceili(float(maxi(0,base))*scale(id,"quota")),0,cap)
static func bonus(id: String,base: int,eligible: bool) -> int:
	if not eligible:
		return 0
	# Integer arithmetic keeps exact 20/40% rewards at boundaries.
	var percent := 20 if valid(id)=="hard" else (40 if valid(id)=="nightmare" else 0)
	return floori(float(maxi(0,base))*float(percent)/100.0)
static func wave_modifier(id: String,wave: int) -> String:
	if valid(id)=="normal" or wave<6 or wave%3!=0 or wave%5==0:
		return ""
	return WAVE_MODS[posmod(floori(float(wave)/3.0)-2,WAVE_MODS.size())]
static func modifier_scale(id: String,wave: int,key: String) -> float:
	return float(MOD_DATA[wave_modifier(id,wave)].get(key,1.0))
static func description(id: String) -> String:
	var d: Dictionary = spec(id)
	return "Vida +%d%% · dano +%d%% · hordas abertas +%d%% · bônus de dinheiro/XP +%d%%" % [roundi((float(d["health"])-1.0)*100),roundi((float(d["damage"])-1.0)*100),roundi((float(d["quota"])-1.0)*100),roundi((float(d["reward"])-1.0)*100)]
