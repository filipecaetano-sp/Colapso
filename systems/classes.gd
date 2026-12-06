extends RefCounted
const IDS := ["assault","medic","heavy"]
const MAX_RANK := 5
const SKILLS := ["passive","active","mastery"]
const XP_PER_POINT := 100
const DATA := {
	"assault":{"name":"Assalto","ability":"Fogo rápido","passive":"Precisão letal","description":"Dispare mais rapidamente por 6 segundos.","mastery":"Mobilidade tática","mastery_description":"+3% velocidade por nível. Exige passiva 2.","passive_description":"+4% de dano por nível.","active_description":"+0,8 s de duração por nível.","color":Color("#d97d62"),"cooldown":26.0},
	"medic":{"name":"Médico","ability":"Kit médico","passive":"Treinamento de campo","description":"Recupere 30 pontos de vida imediatamente.","mastery":"Triagem avançada","mastery_description":"-5% recarga do kit médico por nível. Exige passiva 2.","passive_description":"-3% de tempo de recarga por nível.","active_description":"+5 pontos de cura por nível.","color":Color("#71b9ac"),"cooldown":30.0},
	"heavy":{"name":"Pesado","ability":"Fortificação","passive":"Blindagem","description":"Reduza o dano recebido em 45% por 7 segundos.","mastery":"Placas compostas","mastery_description":"+2 pontos percentuais de proteção por nível. Exige passiva 2.","passive_description":"+3 pontos percentuais de proteção por nível.","active_description":"+0,8 s de duração por nível.","color":Color("#83a9d5"),"cooldown":32.0}
}
static func valid(id: String) -> String:
	return id if id in IDS else "assault"
static func level(xp: int) -> int:
	return 1+floori(float(maxi(0,xp))/XP_PER_POINT)
static func rank(data: Dictionary,id: String,skill: String) -> int:
	return clampi(int(data.get("skill_"+valid(id)+"_"+skill,0)),0,MAX_RANK)
static func available(data: Dictionary) -> int:
	var spent := 0
	for id in IDS:
		for skill in SKILLS:
			spent += rank(data,id,skill)
	return maxi(0,level(int(data.get("xp",0)))-1-spent)

static func can_train(data: Dictionary,id: String,skill: String) -> bool:
	return id in IDS and skill in SKILLS and available(data)>0 and rank(data,id,skill)<MAX_RANK and (skill!="mastery" or rank(data,id,"passive")>=2)
