extends RefCounted
const ModernAtlas = preload("res://systems/ui_atlas.gd")
const DATA = [
	{"name":"Pistola","damage":26.0,"capacity":12,"interval":0.28,"reload":1.15,"range":650.0,"pellets":1,"spread":0.035,"reserve":96,"sound":"pistol","impact_force":155.0,"recoil":3.8,"kick":14.0,"muzzle":32.0,"trace_width":1.6,"pose":"handgun","preview":"pistol","reload_sound":"reload","family":0},
	{"name":"Submetralhadora","damage":15.0,"capacity":30,"interval":0.09,"reload":1.65,"range":540.0,"pellets":1,"spread":0.11,"reserve":180,"sound":"smg","impact_force":95.0,"recoil":2.6,"kick":9.0,"muzzle":38.0,"trace_width":1.3,"pose":"rifle","preview":"smg","reload_sound":"reload_smg","family":1},
	{"name":"Escopeta","damage":16.0,"capacity":6,"interval":0.72,"reload":2.0,"range":380.0,"pellets":7,"spread":0.24,"reserve":48,"sound":"shotgun","impact_force":85.0,"recoil":8.0,"kick":48.0,"muzzle":42.0,"trace_width":2.0,"pose":"shotgun","preview":"shotgun","reload_sound":"reload_shotgun","family":2},
	{"name":"Carabina","damage":27.0,"capacity":24,"interval":0.17,"reload":1.95,"range":760.0,"pellets":1,"spread":0.045,"reserve":144,"sound":"rifle_alt","impact_force":170.0,"recoil":4.8,"kick":18.0,"muzzle":43.0,"trace_width":1.7,"pose":"rifle","preview":"rifle","reload_sound":"reload_smg","family":1},
	{"name":"Revólver pesado","damage":72.0,"capacity":6,"interval":0.48,"reload":1.85,"range":590.0,"pellets":1,"spread":0.025,"reserve":48,"sound":"pistol","impact_force":240.0,"recoil":7.0,"kick":32.0,"muzzle":34.0,"trace_width":2.2,"pose":"handgun","preview":"revolver","reload_sound":"reload","family":0},
	{"name":"Rifle de precisão","damage":125.0,"capacity":5,"interval":0.78,"reload":2.2,"range":950.0,"pellets":1,"spread":0.012,"reserve":35,"sound":"rifle_alt","impact_force":260.0,"recoil":9.0,"kick":40.0,"muzzle":49.0,"trace_width":2.3,"pose":"rifle","preview":"sniper","reload_sound":"reload_smg","family":1,"penetration":2,"retention":0.65},
	{"name":"Metralhadora de apoio","damage":19.0,"capacity":64,"interval":0.11,"reload":3.2,"range":620.0,"pellets":1,"spread":0.095,"reserve":192,"sound":"smg","impact_force":125.0,"recoil":4.2,"kick":12.0,"muzzle":46.0,"trace_width":1.6,"pose":"rifle","preview":"lmg","reload_sound":"reload_smg","family":1},
	{"name":"Rifle de pulso","damage":144.0,"capacity":4,"interval":1.15,"reload":2.6,"range":870.0,"pellets":1,"spread":0.016,"reserve":24,"sound":"rifle_alt","impact_force":240.0,"recoil":8.0,"kick":35.0,"muzzle":53.0,"trace_width":3.0,"pose":"rifle","preview":"rail","reload_sound":"reload_smg","family":1,"penetration":3,"retention":0.70},
	{"name":"Pistola automática V-9","damage":17.0,"capacity":20,"interval":0.12,"reload":1.42,"range":460.0,"pellets":1,"spread":0.09,"reserve":140,"sound":"smg","impact_force":90.0,"recoil":3.2,"kick":10.0,"muzzle":33.0,"trace_width":1.4,"pose":"handgun","preview":"v9","reload_sound":"reload","family":0,"category":"Pistolas"},
	{"name":"Escopeta de combate Brecha","damage":13.0,"capacity":9,"interval":0.48,"reload":2.5,"range":340.0,"pellets":8,"spread":0.28,"reserve":54,"sound":"shotgun","impact_force":70.0,"recoil":7.2,"kick":37.0,"muzzle":43.0,"trace_width":1.8,"pose":"shotgun","preview":"breach","reload_sound":"reload_shotgun","family":2,"category":"Escopetas"},
	{"name":"Rifle de batalha M-42","damage":58.0,"capacity":15,"interval":0.36,"reload":2.1,"range":810.0,"pellets":1,"spread":0.022,"reserve":90,"sound":"rifle_alt","impact_force":200.0,"recoil":5.8,"kick":25.0,"muzzle":48.0,"trace_width":2.0,"pose":"rifle","preview":"m42","reload_sound":"reload_smg","family":1,"penetration":2,"retention":0.55,"category":"Rifles"},
	{"name":"Metralhadora Bastion","damage":25.0,"capacity":90,"interval":0.145,"reload":4.1,"range":690.0,"pellets":1,"spread":0.085,"reserve":270,"sound":"smg","impact_force":150.0,"recoil":5.2,"kick":17.0,"muzzle":49.0,"trace_width":1.9,"pose":"rifle","preview":"bastion","reload_sound":"reload_smg","family":1,"category":"Metralhadoras"},
	{"name":"Projetor Ígneo","damage":5.5,"capacity":60,"interval":0.14,"reload":3.0,"range":230.0,"pellets":5,"spread":0.26,"reserve":180,"sound":"smg","impact_force":18.0,"recoil":1.6,"kick":3.0,"muzzle":40.0,"trace_width":2.8,"pose":"rifle","preview":"igneo","reload_sound":"reload_smg","family":1,"category":"Elementais","mode":"cone","element":"fire","element_rank":2,"trace_tint":"#ff9a4d","no_casing":true},
	{"name":"Carabina Voltaica","damage":36.0,"capacity":18,"interval":0.31,"reload":2.45,"range":580.0,"pellets":1,"spread":0.035,"reserve":90,"sound":"rifle_alt","impact_force":95.0,"recoil":3.1,"kick":9.0,"muzzle":44.0,"trace_width":2.4,"pose":"rifle","preview":"volta","reload_sound":"reload_smg","family":1,"category":"Energia","mode":"chain","chain_count":2,"chain_range":125.0,"chain_retention":0.58,"trace_tint":"#85ddff","no_casing":true},
	{"name":"Lançador de impacto Atlas","damage":100.0,"capacity":4,"interval":1.1,"reload":3.1,"range":620.0,"pellets":1,"spread":0.025,"reserve":24,"sound":"shotgun","impact_force":155.0,"recoil":8.2,"kick":39.0,"muzzle":50.0,"trace_width":2.6,"pose":"rifle","preview":"atlas","reload_sound":"reload_shotgun","family":1,"category":"Lançadores","mode":"projectile","projectile_speed":460.0,"splash_radius":105.0,"trace_tint":"#ffca72"},
	{"name":"Dispersor Boreal","damage":9.0,"capacity":24,"interval":0.32,"reload":2.5,"range":320.0,"pellets":5,"spread":0.18,"reserve":120,"sound":"rifle_alt","impact_force":45.0,"recoil":3.2,"kick":8.0,"muzzle":42.0,"trace_width":2.1,"pose":"shotgun","preview":"boreal","reload_sound":"reload_shotgun","family":2,"category":"Elementais","mode":"cone","element":"frost","element_rank":2,"trace_tint":"#91e5f5","no_casing":true}
]
const ORIGINAL_PREVIEWS := {"lmg":preload("res://assets/art/preview_lmg.svg"),"rail":preload("res://assets/art/preview_rail.svg"),"v9":preload("res://assets/art/preview_v9.svg"),"breach":preload("res://assets/art/preview_breach.svg"),"m42":preload("res://assets/art/preview_m42.svg"),"bastion":preload("res://assets/art/preview_bastion.svg"),"igneo":preload("res://assets/art/preview_igneo.svg"),"volta":preload("res://assets/art/preview_volta.svg"),"atlas":preload("res://assets/art/preview_atlas.svg"),"boreal":preload("res://assets/art/preview_boreal.svg")}
const FALLBACK_PREVIEWS := [preload("res://assets/art/pistol.svg"),preload("res://assets/art/smg.svg"),preload("res://assets/art/shotgun.svg")]

static func preview_texture(index: int) -> Texture2D:
	var spec: Dictionary = DATA[clampi(index,0,DATA.size()-1)]
	var id := str(spec["preview"])
	var modern := ModernAtlas.modern("weapon_"+("pulse" if id=="rail" else id))
	if modern!=null:
		return modern
	if ORIGINAL_PREVIEWS.has(id):
		return ORIGINAL_PREVIEWS[id]
	var path := "res://assets/art/generated/preview_%s.png" % id
	if ResourceLoader.exists(path):
		var tex = load(path)
		if tex is Texture2D:
			return tex
	return FALLBACK_PREVIEWS[int(spec["family"])]

static func category(index: int) -> String:
	var base := ["Pistolas","Submetralhadoras","Escopetas","Rifles","Pistolas","Precisão","Metralhadoras","Energia"]
	return str(DATA[index].get("category",base[index] if index<base.size() else "Especial"))

static func mod_compatible(index: int,id: String) -> bool:
	if index<0 or index>=DATA.size():
		return false
	var innate := str(DATA[index].get("element",""))
	if id=="piercing":
		return DATA[index].get("mode","direct")=="direct" and int(DATA[index]["pellets"])==1
	return id not in ["fire","frost"] or innate.is_empty() or id==innate

static func role_text(spec: Dictionary) -> String:
	match str(spec.get("mode","direct")):
		"chain": return "ARCO ELÉTRICO · ATÉ %d ALVOS ADICIONAIS" % int(spec["chain_count"])
		"projectile": return "PROJÉTIL DE IMPACTO · EXPLOSÃO %d PX · BLOQUEADA POR COBERTURA" % int(spec["splash_radius"])
		"cone": return "DISPERSÃO ELEMENTAL · %s" % ("QUEIMADURA" if spec.get("element","")=="fire" else "LENTIDÃO")
	var limit := int(spec.get("penetration",1))
	if limit>1:
		return "PERFURA ATÉ %d ALVOS · %d%% DANO RETIDO" % [limit,roundi(float(spec.get("retention",1.0))*100.0)]
	if str(spec["preview"])=="lmg":
		return "FOGO SUSTENTADO · 64 MUNIÇÕES"
	return ""
const STARTER_COUNT := 3

static func unlocked(index: int,data: Dictionary) -> bool:
	if index<0 or index>=DATA.size():
		return false
	return index<STARTER_COUNT or int(data.get("weapon_tier_"+str(index),0))>0

const TIERS := ["Comum","Incomum","Raro","Épico","Lendário"]
const COLORS := [Color("#d0d3c5"),Color("#85c38c"),Color("#82b7ec"),Color("#c39ae9"),Color("#e7ba69")]
const MAX_UPGRADE := 5
const MOD_MAX := 3
const MOD_IDS := ["stability","loader","power","fire","frost","cycling","reach","piercing"]
const MOD_DATA := {
	"stability":{"name":"Estabilizador","description":"-10% dispersão e -8% recuo por nível"},
	"loader":{"name":"Recarga rápida","description":"-8% tempo de recarga por nível"},
	"power":{"name":"Módulo de impacto","description":"+5% dano e +4% recuo por nível"},
	"fire":{"name":"Munição incendiária","description":"Queima por 3s: 5/7/9 DPS. Não acumula intensidade."},
	"frost":{"name":"Munição criogênica","description":"Reduz velocidade em 12/18/24% por 2s. Resistências aplicáveis."},
	"cycling":{"name":"Ciclo acelerado","description":"-4% intervalo entre disparos por nível."},
	"reach":{"name":"Calibragem de alcance","description":"+6% de alcance por nível."},
	"piercing":{"name":"Penetração reforçada","description":"Retém mais dano após atravessar infectados; até 3 alvos. Não atravessa paredes."}
}
static func mod_rank(data: Dictionary,index: int,id: String) -> int:
	if id not in MOD_IDS:
		return 0
	return clampi(int(data.get("weapon_mod_"+str(index)+"_"+id,0)),0,MOD_MAX)
static func slot_limit(tier: int) -> int:
	return 1 if tier<2 else (2 if tier==2 else 3)
static func mod_selection(data: Dictionary,index: int) -> Array[String]:
	var result: Array[String] = []
	var old := str(data.get("weapon_mod_selected_"+str(index),""))
	var raw = data.get("weapon_mod_slots_"+str(index),[old])
	if not raw is Array:
		raw = [old]
	var limit := slot_limit(int(data.get("weapon_tier_"+str(index),0)))
	for value in raw:
		var id := str(value)
		if not mod_compatible(index,id) or mod_rank(data,index,id)<=0 or id in result or result.size()>=limit:
			continue
		if id in ["fire","frost"] and ("fire" in result or "frost" in result):
			continue
		result.append(id)
	return result
static func mod_choice(data: Dictionary,index: int) -> String:
	var selected := mod_selection(data,index)
	return selected[0] if not selected.is_empty() else ""
static func apply_loadout(spec: Dictionary,data: Dictionary,index: int) -> void:
	for id in mod_selection(data,index):
		apply_mod(spec,id,mod_rank(data,index,id))
static func mod_cost(rank: int) -> Dictionary:
	var next_rank := clampi(rank,0,MOD_MAX)+1
	return {"cash":95*next_rank,"parts":4*next_rank}
static func apply_mod(spec: Dictionary,id: String,rank: int) -> void:
	rank = clampi(rank,0,MOD_MAX)
	if rank<=0:
		return
	match id:
		"stability":
			spec["spread"] *= 1.0-0.10*rank
			spec["recoil"] *= 1.0-0.08*rank
			spec["kick"] *= 1.0-0.08*rank
		"loader":
			spec["reload"] *= 1.0-0.08*rank
		"power":
			spec["damage"] *= 1.0+0.05*rank
			spec["recoil"] *= 1.0+0.04*rank
			spec["kick"] *= 1.0+0.04*rank
		"cycling":
			spec["interval"] *= 1.0-0.04*rank
		"reach":
			spec["range"] *= 1.0+0.06*rank
		"piercing":
			if spec.get("mode","direct")=="direct" and int(spec["pellets"])==1:
				var original := int(spec.get("penetration",1))
				spec["penetration"] = mini(3,original+1+int(rank>=3))
				spec["retention"] = minf(0.85,float(spec.get("retention",0.42))+0.07*rank)
		"fire","frost":
			var innate := str(spec.get("element",""))
			if innate.is_empty() or innate==id:
				spec["element"] = id
				spec["element_rank"] = maxi(int(spec.get("element_rank",0)),rank)
static func effective(index: int,tier: int=0,rank: int=0) -> Dictionary:
	var spec: Dictionary = DATA[clampi(index,0,DATA.size()-1)].duplicate()
	tier = clampi(tier,0,TIERS.size()-1)
	rank = clampi(rank,0,MAX_UPGRADE)
	spec["damage"] *= 1.0+0.09*tier+0.06*rank
	spec["reload"] *= maxf(0.65,1.0-0.035*tier-0.04*rank)
	spec["interval"] *= maxf(0.75,1.0-0.015*tier-0.02*rank)
	spec["tier"] = tier
	spec["rank"] = rank
	return spec
# Theoretical ceiling for sustained direct damage, with auto-reload and
# the same 60 Hz cooldown quantization as the game. No cover or aim errors.
static func sustained_dps(spec: Dictionary,hit_fraction: float=1.0) -> float:
	var capacity := maxi(1,int(spec["capacity"]))
	var interval_ticks := maxi(1,ceili(float(spec["interval"])*60.0-0.00001))
	var reload_ticks := maxi(1,ceili(float(spec["reload"])*60.0-0.00001))
	var cycle := float((capacity-1)*interval_ticks+maxi(interval_ticks,1+reload_ticks))/60.0
	return float(spec["damage"])*int(spec["pellets"])*capacity*clampf(hit_fraction,0.0,1.0)/cycle

# Expected fraction of a uniform angular spread striking a stationary,
# centered circular target. This is a geometric estimate, not hit telemetry.
static func centered_hit_fraction(spec: Dictionary,distance: float,radius: float=18.0) -> float:
	if distance>float(spec["range"]):
		return 0.0
	if distance<=radius:
		return 1.0
	var half_angle := asin(clampf(radius/maxf(distance,0.01),0.0,1.0))
	return clampf(half_angle/maxf(float(spec["spread"]),0.0001),0.0,1.0)

static func upgrade_cost(rank: int) -> Dictionary:
	var next_rank := clampi(rank,0,MAX_UPGRADE)+1
	return {"cash":65*next_rank,"parts":2*next_rank}
static func roll_tier(rng: RandomNumberGenerator,sector: int) -> int:
	# Each recovered weapon has at least uncommon quality.
	var roll := rng.randf()
	var bonus := clampi(sector,0,2)*0.025
	if roll < 0.015+bonus*0.25:
		return 4
	if roll < 0.08+bonus:
		return 3
	if roll < 0.32+bonus:
		return 2
	return 1
