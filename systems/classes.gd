extends RefCounted
const IDS := ["assault","medic","heavy"]
const MAX_RANK := 5
const Abilities = preload("res://systems/class_abilities.gd")
const SKILLS := ["passive","active","mastery","handling","logistics","resilience","specialist","tactical","support"]
const REQUIREMENTS := {"mastery":{"passive":2},"handling":{"passive":1},"logistics":{"active":1},"resilience":{"mastery":1},"specialist":{"active":3,"mastery":2},"tactical":{"active":1},"support":{"active":2,"mastery":1,"tactical":1}}
const SPECIALIZATIONS := {
	"assault":{
		"handling":["Controle de fogo","−4% dispersão por nível."],
		"logistics":["Suprimento tático","+8% munição recebida nas reposições por nível."],
		"resilience":["Sobrevivência","+1 ponto percentual de proteção por nível."],
		"specialist":["Veterano de assalto","−3% recarga de Fogo rápido por nível."]},
	"medic":{
		"handling":["Mãos firmes","−2% recarga de armas por nível."],
		"logistics":["Primeiros socorros","+2 de vida na recuperação entre setores/ondas por nível."],
		"resilience":["Proteção de campo","+1 ponto percentual de proteção por nível."],
		"specialist":["Medicina de emergência","−3% recarga do kit médico por nível, acumulável com Triagem."]},
	"heavy":{
		"handling":["Controle de recuo","−4% recuo e impulso por nível."],
		"logistics":["Demolição","Uma granada adicional nos níveis 2 e 4."],
		"resilience":["Blindagem de cerco","+1 ponto percentual de proteção por nível."],
		"specialist":["Fortaleza","Fortificação reduz mais 2 pontos percentuais do dano restante por nível."]}
}
static func skill_name(id: String,skill: String) -> String:
	if skill in Abilities.SLOTS:
		return str(Abilities.spec(valid(id),skill)["name"])
	if skill in ["passive","active","mastery"]:
		return str(DATA[valid(id)]["ability" if skill=="active" else skill])
	return str(SPECIALIZATIONS[valid(id)][skill][0])
static func skill_description(id: String,skill: String) -> String:
	if skill in Abilities.SLOTS:
		var spec: Dictionary = Abilities.spec(valid(id),skill)
		return "%s · %d energia · %ds recarga." % [spec["description"],int(spec["cost"]),int(spec["cooldown"])]
	if skill in ["passive","active","mastery"]:
		return str(DATA[valid(id)][skill+"_description"])
	return str(SPECIALIZATIONS[valid(id)][skill][1])
static func prerequisites(data: Dictionary,id: String,skill: String) -> bool:
	var required: Dictionary = REQUIREMENTS.get(skill,{})
	for key in required:
		if rank(data,id,str(key))<int(required[key]):
			return false
	return true
static func prerequisite_text(id: String,skill: String) -> String:
	var required: Dictionary = REQUIREMENTS.get(skill,{})
	var labels: PackedStringArray = []
	for key in required:
		labels.append(skill_name(id,str(key))+" "+str(required[key]))
	return "Exige: "+", ".join(labels) if not labels.is_empty() else "Sem pré-requisito"
static func spent_in_class(data: Dictionary,id: String) -> int:
	var total := 0
	for skill in SKILLS:
		total += rank(data,id,skill)
	return total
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
	return id in IDS and skill in SKILLS and available(data)>0 and rank(data,id,skill)<MAX_RANK and prerequisites(data,id,skill)
