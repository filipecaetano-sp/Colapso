extends RefCounted
# Monday 00:00 UTC, anchored to the first Monday after Unix epoch.
# Weekly progress is bounded and claims are isolated from existing rewards.
const ROTATIONS := [
	["kills","extract","waves"],
	["contracts","bosses","daily"],
	["hard_extract","challenges","kills"]
]
const TASKS := {
	"kills":{"title":"Limpeza de área","detail":"Abates em missões comuns e sobrevivência infinita","goal":250,"cash":100,"xp":100,"parts":2},
	"extract":{"title":"Retorno à base","detail":"Extrações bem-sucedidas","goal":3,"cash":120,"xp":120,"parts":3},
	"waves":{"title":"Linha de defesa","detail":"Ondas concluídas na sobrevivência infinita","goal":12,"cash":120,"xp":120,"parts":3},
	"contracts":{"title":"Apoio de campo","detail":"Contratos opcionais concluídos e extraídos","goal":4,"cash":110,"xp":110,"parts":3},
	"bosses":{"title":"Caçador de ameaças","detail":"Chefes de missões extraídas ou ondas concluídas","goal":2,"cash":150,"xp":150,"parts":4},
	"daily":{"title":"Operador constante","detail":"Dias distintos com desafio diário vencido","goal":3,"cash":120,"xp":120,"parts":3},
	"hard_extract":{"title":"Zona hostil","detail":"Extrações em Difícil ou Pesadelo","goal":2,"cash":140,"xp":140,"parts":4},
	"challenges":{"title":"Força de resposta","detail":"Desafios fixos concluídos, sem contar o diário","goal":3,"cash":120,"xp":120,"parts":3}
}
const MILESTONES := {
	"first_extract":{"title":"Primeiro retorno","metric":"wins","goal":1,"cash":75,"xp":75,"parts":1},
	"veteran":{"title":"Veterano","metric":"wins","goal":25,"cash":300,"xp":300,"parts":6},
	"slayer":{"title":"Exterminador","metric":"kills","goal":1000,"cash":350,"xp":350,"parts":7},
	"last_stand":{"title":"Última resistência","metric":"best_wave","goal":15,"cash":250,"xp":250,"parts":5},
	"boss_hunter":{"title":"Caçador de chefes","metric":"bosses","goal":10,"cash":300,"xp":300,"parts":6},
	"campaign":{"title":"Reconquista","metric":"campaign_clear","goal":7,"cash":350,"xp":350,"parts":7},
	"daily":{"title":"Disciplina diária","metric":"challenge_daily_days","goal":7,"cash":200,"xp":200,"parts":4},
	"weeklies":{"title":"Força de elite","metric":"event_weeks_completed","goal":4,"cash":350,"xp":350,"parts":7}
}
static func week(day: int) -> int:
	return maxi(0,floori(float(day-4)/7.0))
static func start_day(week_id: int) -> int:
	return maxi(0,week_id)*7+4
static func active(week_id: int) -> Array:
	return ROTATIONS[posmod(week_id,ROTATIONS.size())].duplicate()
static func progress_key(id: String) -> String:
	return "event_progress_"+id
static func claim_key(id: String) -> String:
	return "event_claim_"+id
static func milestone_key(id: String) -> String:
	return "event_milestone_"+id
static func sync(data: Dictionary,week_id: int) -> bool:
	var previous := int(data.get("event_week",-1))
	if week_id<0 or week_id<previous:
		return false
	if week_id>previous:
		data["event_week"] = week_id
		for id in TASKS:
			data[progress_key(id)] = 0
			data[claim_key(id)] = false
	return true
static func advance(data: Dictionary,week_id: int,increments: Dictionary) -> void:
	if not sync(data,week_id):
		return
	for id in active(week_id):
		var key := progress_key(id)
		data[key] = mini(int(TASKS[id]["goal"]),int(data.get(key,0))+clampi(int(increments.get(id,0)),0,int(TASKS[id]["goal"])))
static func eligible(data: Dictionary,week_id: int,id: String) -> bool:
	return week_id==int(data.get("event_week",-1)) and id in active(week_id) and int(data.get(progress_key(id),0))>=int(TASKS[id]["goal"]) and not bool(data.get(claim_key(id),false))
static func milestone_value(data: Dictionary,id: String) -> int:
	if not MILESTONES.has(id):
		return 0
	var metric := str(MILESTONES[id]["metric"])
	if metric=="bosses":
		return int(data.get("boss_kills",0))+int(data.get("survival_bosses",0))
	if metric=="campaign_clear":
		var count := 0
		for index in range(7):
			if int(data.get("campaign_stars_"+str(index),0))>0:
				count += 1
		return count
	return maxi(0,int(data.get(metric,0)))
static func milestone_eligible(data: Dictionary,id: String) -> bool:
	return MILESTONES.has(id) and not bool(data.get(milestone_key(id),false)) and milestone_value(data,id)>=int(MILESTONES[id]["goal"])
static func grant(data: Dictionary,spec: Dictionary) -> void:
	for currency in ["cash","xp","parts"]:
		data[currency] = int(data.get(currency,0))+int(spec[currency])
static func claim(data: Dictionary,week_id: int,id: String) -> bool:
	if not eligible(data,week_id,id):
		return false
	data[claim_key(id)] = true
	grant(data,TASKS[id])
	for task in active(week_id):
		if not bool(data.get(claim_key(task),false)):
			return true
	data["event_weeks_completed"] = int(data.get("event_weeks_completed",0))+1
	return true
static func claim_milestone(data: Dictionary,id: String) -> bool:
	if not milestone_eligible(data,id):
		return false
	data[milestone_key(id)] = true
	grant(data,MILESTONES[id])
	return true
