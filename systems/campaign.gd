extends RefCounted
const STAGES := [
	{"name":"Rota de fuga","mode":"extraction","area":"Bairro abandonado","brief":"Localize três sinais em uma região aberta e encontre a extração.","time":420.0,"cash":80,"xp":100,"parts":2,"rain":0.0,"tint":Color("#b8b8a2")},
	{"name":"Rede em colapso","mode":"power","area":"Distrito de energia","brief":"Recupere a rede elétrica em qualquer ordem e contenha a infecção.","time":480.0,"cash":100,"xp":125,"parts":3,"rain":0.85,"tint":Color("#9baebb")},
	{"name":"Último sobrevivente","mode":"rescue","area":"Centro de evacuação","brief":"Investigue os sinais de busca, libere o sobrevivente e escolte-o até a saída.","time":540.0,"cash":120,"xp":150,"parts":3,"rain":0.15,"tint":Color("#b6ad91")},
	{"name":"Amostra zero","mode":"vaccine","area":"Complexo biomédico","brief":"Reúna os dados de pesquisa, recupere a amostra e retorne à entrada antes do prazo.","time":480.0,"cash":150,"xp":175,"parts":4,"rain":0.45,"tint":Color("#a6bdb8")},
	{"name":"Protocolo final","mode":"operation","area":"Estação de quarentena","brief":"Sobreviva às emboscadas e elimine o Carcereiro.","time":540.0,"cash":200,"xp":200,"parts":5,"rain":0.28,"tint":Color("#c4a9a0")},
	{"name":"Maré de contenção","mode":"containment","area":"Terminal portuário","brief":"Isole a carga contaminada, defenda as estações de controle e extraia pelo cais.","time":660.0,"cash":240,"xp":240,"parts":6,"rain":0.60,"tint":Color("#9ab6c7")},
	{"name":"Último embarque","mode":"dispatch","area":"Pátio ferroviário","brief":"Restabeleça a sinalização, prepare a saída e alcance o ponto de extração antes do prazo.","time":660.0,"cash":280,"xp":280,"parts":7,"rain":0.25,"tint":Color("#bfae8e")}
]
static func valid(index: int) -> bool:
	return index>=0 and index<STAGES.size()
static func is_open(index: int) -> bool:
	return valid(index) and STAGES[index]["mode"]!="operation"
static func max_stars() -> int:
	return STAGES.size()*3
static func unlocked(data: Dictionary,index: int) -> bool:
	return valid(index) and (index==0 or int(data.get("campaign_stars_"+str(index-1),0))>0)
static func stars(index: int,seconds: float,health: float) -> int:
	if not valid(index):
		return 0
	return 1+int(seconds>0.0 and seconds<=float(STAGES[index]["time"]))+int(health>=70.0)
static func scene_path(index: int) -> String:
	return "res://scenes/campaign_%d.tscn" % (index+1)
