extends Node2D
# Campaign 1–4: local encounters in an open network of installations.
# One active encounter at a time, but independent objectives can be chosen freely.
const TITLES := [
	["Rádio de emergência","Depósito de mantimentos","Sinal de evacuação"],
	["Controle da subestação","Gerador auxiliar","Relés de distribuição"],
	["Central de busca","Registro de pacientes","Abrigo do sobrevivente"],
	["Controle de descontaminação","Banco de dados","Amostra biológica"],
	[],
	["Inspeção da carga","Controle dos guindastes","Selagem do cais"],
	["Sinalização norte","Controle da via","Autorização de embarque"]
]
const ACTIONS := ["Ative o rádio","Proteja os mantimentos","Ative o sinal de evacuação"]
const QUOTAS := [[24,30,36],[28,34,40],[24,32,44],[28,36,48],[],[34,42,52],[36,44,56]]
const HOLD_SECONDS := {5:[8.0,10.0,14.0],6:[6.0,8.0,12.0]}
const HOLD_RADIUS := 110.0
const DISPATCH_WINDOW := 150.0
var hold_left := 0.0
const SAMPLE_WINDOW := 180.0
const Difficulty = preload("res://systems/difficulty.gd")
var difficulty_id := "normal"
var stage := 0
var sites: Array[Vector2] = []
var done: Array[bool] = [false,false,false]
var active := -1
var extraction := Vector2(3480,640)
var sample_left := SAMPLE_WINDOW
var failed := false

func configure(world,chapter: int) -> void:
	stage = clampi(chapter,0,TITLES.size()-1)
	if stage==4:
		stage = 3
	sample_left = DISPATCH_WINDOW if stage==6 else SAMPLE_WINDOW
	if not world.world_plan.is_empty():
		sites.assign(world.world_sites)
		extraction = world.world_exit
		queue_redraw()
		return
	# Preserve authored world landmarks and choose locations across upper/lower
	# installations. Site IDs are not geographical order.
	match stage:
		0:
			sites.assign([world.core_landmarks[3],world.annex_rooms[1].get_center(),world.core_landmarks[4]])
		1:
			sites.assign([world.annex_rooms[1].get_center(),world.core_landmarks[2],world.annex_rooms[10].get_center()])
			extraction = world.core_landmarks[5]
		2:
			sites.assign([world.core_landmarks[0],world.annex_rooms[6].get_center(),world.annex_rooms[10].get_center()])
		3:
			sites.assign([world.annex_rooms[2].get_center(),world.core_landmarks[3],world.annex_rooms[10].get_center()])
			extraction = Vector2(115,640)
	queue_redraw()

func completed() -> int:
	return int(done[0])+int(done[1])+int(done[2])

func available(index: int) -> bool:
	if index<0 or index>=sites.size() or done[index] or active>=0:
		return false
	# Rescue and vaccine have a final dependency; their first two tasks
	# can be completed in either order.
	return not (stage in [2,3,5,6] and index==2) or (done[0] and done[1])

func nearest_available(at: Vector2) -> int:
	var best := -1
	var distance := INF
	for i in range(sites.size()):
		if available(i):
			var next := at.distance_squared_to(sites[i])
			if next<distance:
				best = i
				distance = next
	return best

func begin(at: Vector2) -> bool:
	var index := nearest_available(at)
	if index<0 or at.distance_to(sites[index])>80.0:
		return false
	active = index
	hold_left = required_hold()
	queue_redraw()
	return true

func quota() -> int:
	return Difficulty.quota(difficulty_id,int(QUOTAS[stage][active])) if active>=0 else 0

func required_hold() -> float:
	if active<0 or not HOLD_SECONDS.has(stage):
		return 0.0
	return float(HOLD_SECONDS[stage][active])

func advance_hold(delta: float,at: Vector2,clear: bool) -> bool:
	var required := required_hold()
	if required<=0.0:
		return true
	if not clear or at.distance_squared_to(sites[active])>HOLD_RADIUS*HOLD_RADIUS:
		hold_left = required
		return false
	hold_left = maxf(0.0,hold_left-maxf(0.0,delta))
	return hold_left<=0.0

func complete() -> bool:
	if active<0 or hold_left>0.0:
		return false
	done[active] = true
	active = -1
	queue_redraw()
	return true

func advance(delta: float) -> void:
	if stage in [3,6] and done[2] and not failed:
		sample_left = maxf(0.0,sample_left-delta)
		failed = sample_left<=0.0

func can_extract() -> bool:
	return completed()==3 and not failed

func goal(at: Vector2) -> Vector2:
	if active>=0:
		return sites[active]
	if can_extract():
		return extraction
	var index := nearest_available(at)
	return sites[index] if index>=0 else Vector2.INF

func instruction(at: Vector2,kills: int) -> String:
	if active>=0:
		if required_hold()>0.0 and kills>=quota():
			return "CONFIRME: %s\nPermaneça perto do terminal · %ds" % [TITLES[stage][active],ceili(hold_left)]
		return "DEFENDA: %s\nElimine %d/%d infectados" % [TITLES[stage][active],kills,quota()]
	if can_extract():
		return ("AMOSTRA RECUPERADA · EXTRAIA EM %ds" % ceili(sample_left) if stage==3 else ("VIA LIBERADA · EXTRAIA EM %ds" % ceili(sample_left) if stage==6 else "OBJETIVOS CONCLUÍDOS · EXTRAIA"))
	var index := nearest_available(at)
	if index<0:
		return "LOCALIZE O OBJETIVO"
	var distance := ceili(at.distance_to(sites[index]))
	var action: String = str(ACTIONS[index]) if stage==0 else str(TITLES[stage][index])
	return ("%s · INTERAJA" % action) if distance<=80 else ("%s · SIGA O MARCADOR" % action)

func _draw() -> void:
	for i in range(sites.size()):
		var p := sites[i]
		var tint := Color("#91ca99") if done[i] else (Color("#e7b36d") if active==i else (Color("#86c9d5") if available(i) else Color("#6b7d7d")))
		draw_circle(p,32.0,Color(tint,0.12))
		draw_arc(p,31.0,0.0,TAU,36,tint,2.0,true)
		if stage==0:
			# Distinct original objective art; labels describe the actual action.
			var texture: Texture2D = preload("res://assets/art/objective_radio.svg") if i==0 else (preload("res://assets/art/objective_supplies.svg") if i==1 else preload("res://assets/art/objective_beacon.svg"))
			draw_texture_rect(texture,Rect2(p-Vector2(34,34),Vector2(68,68)),false)
		else:
			draw_rect(Rect2(p-Vector2(18,15),Vector2(36,30)),Color("#263b3e"))
			draw_rect(Rect2(p-Vector2(14,11),Vector2(28,14)),Color(tint,0.82))
			draw_line(p+Vector2(-12,9),p+Vector2(12,9),Color("#8b9e96"),3.0)
		var label: String = str(i+1)+" · "+str(TITLES[stage][i])+(" ✓" if done[i] else "")
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		draw_rect(Rect2(p+Vector2(-width*0.5-8,-59),Vector2(width+16,23)),Color(0.025,0.04,0.045,0.88))
		draw_string(font,p+Vector2(-width*0.5,-42),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
	var tint := Color("#91ca99") if can_extract() else Color("#7b8885")
	draw_arc(extraction,56.0,0.0,TAU,48,tint,3.0,true)
	draw_circle(extraction,54.0,Color(tint,0.09))
	draw_string(ThemeDB.fallback_font,extraction+Vector2(-43,-65),"EXTRAÇÃO",HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
