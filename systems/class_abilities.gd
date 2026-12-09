extends RefCounted
# Original class abilities. Costs are shared; cooldowns are independent.
const MAX_ENERGY := 100.0
const REGEN := 4.0
const REGEN_DELAY := 1.5
const PRIMARY_COST := 30.0
const SLOTS := ["tactical","support"]
const DATA := {
	"assault":{
		"tactical":{"name":"Arranque tático","short":"VEL","description":"Aumenta a velocidade por alguns segundos. +3 pontos percentuais e +0,4 s por nível.","cost":25.0,"cooldown":18.0,"duration":4.0,"effect":"sprint","art":"skill_aim"},
		"support":{"name":"Foco de combate","short":"FOCO","description":"Reduz dispersão e melhora a cadência por alguns segundos. Efeito cresce com treinamento.","cost":40.0,"cooldown":32.0,"duration":6.0,"effect":"focus","art":"skill_ammo"}},
	"medic":{
		"tactical":{"name":"Tratamento contínuo","short":"CURA","description":"Recupera vida ao longo de 5 s. Cura por segundo aumenta a cada nível.","cost":30.0,"cooldown":22.0,"duration":5.0,"effect":"regen","art":"skill_heal"},
		"support":{"name":"Pulso de contenção","short":"PULSO","description":"Aplica lentidão criogênica a infectados próximos e expostos. Alcance aumenta a cada nível.","cost":35.0,"cooldown":28.0,"duration":0.0,"effect":"slow","art":"skill_blast"}},
	"heavy":{
		"tactical":{"name":"Onda de concussão","short":"ONDA","description":"Dano e impulso em inimigos próximos. Obstáculos bloqueiam a onda; dano aumenta com treinamento.","cost":35.0,"cooldown":25.0,"duration":0.0,"effect":"shock","art":"skill_blast"},
		"support":{"name":"Barreira cinética","short":"ESCUDO","description":"Reduz dano físico e explosivo restante, em troca de menor mobilidade por alguns segundos.","cost":40.0,"cooldown":32.0,"duration":5.0,"effect":"barrier","art":"skill_armor"}}
}
static func spec(class_id: String,slot: String) -> Dictionary:
	if not DATA.has(class_id):
		class_id = "assault"
	return DATA[class_id].get(slot,{})

static func duration(class_id: String,slot: String,rank: int) -> float:
	var base := float(spec(class_id,slot).get("duration",0.0))
	return base+0.4*clampi(rank,1,5) if base>0.0 and spec(class_id,slot).get("effect")!="regen" else base

static func radius(class_id: String,slot: String,rank: int) -> float:
	return (135.0+12.0*clampi(rank,1,5)) if spec(class_id,slot).get("effect")=="slow" else (110.0+10.0*clampi(rank,1,5))

static func shock_damage(rank: int) -> float:
	return 38.0+9.0*clampi(rank,1,5)

static func heal_rate(rank: int) -> float:
	return 3.0+float(clampi(rank,1,5))
