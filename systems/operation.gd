extends Node2D
# Original mission script. Triggers are separate from ambient endless waves.
const BEACONS := [Vector2(470,640),Vector2(1660,800),Vector2(2910,640)]
const SIZES := [20,32,44]

static func kind_for_slot(sector: int,slot: int) -> String:
	if sector==2 and slot==SIZES[2]-1:
		return "warden"
	# Introduce distinct threats progressively; keep encounter counts and boss.
	if sector==0:
		return "runner" if slot%8==3 else ("brute" if slot%6==5 else "predator")
	if sector==1:
		return ["predator","predator","runner","spitter","brute","predator","charger","bloater"][posmod(slot,8)]
	return ["predator","runner","shielded","brute","spitter","regenerator","charger","frostguard","bloater","predator"][posmod(slot,10)]
var activated := [false,false,false]
var secured := [false,false,false]
var armed := [false,false,false]
func trigger(at: Vector2,sector: int) -> bool:
	if activated[sector] or at.distance_to(BEACONS[sector])>160.0:
		return false
	activated[sector] = true
	queue_redraw()
	return true
func arm(at: Vector2,sector: int) -> bool:
	if not secured[sector] or armed[sector] or at.distance_to(BEACONS[sector])>85.0:
		return false
	armed[sector] = true
	queue_redraw()
	return true
func instruction(sector: int) -> String:
	if armed[sector]:
		return "ALCANCE A EXTRAÇÃO" if sector==2 else "AVANCE PARA O PRÓXIMO SETOR"
	if secured[sector]:
		return "ATIVE O TERMINAL DE SEGURANÇA"
	if activated[sector]:
		return "EMBOSCADA · SOBREVIVA AO ATAQUE"
	return "INVESTIGUE O SINAL DE EMERGÊNCIA"
func _draw() -> void:
	for i in range(3):
		var p: Vector2 = BEACONS[i]
		var tint := Color("#79bf80") if armed[i] else (Color("#d2a856") if activated[i] else Color("#82b8bf"))
		draw_circle(p,24,Color(0.10,0.14,0.12,0.85))
		draw_arc(p,29,0,TAU,32,tint,2.0,true)
		draw_rect(Rect2(p-Vector2(11,13),Vector2(22,26)),Color("#424e45"))
		draw_rect(Rect2(p-Vector2(8,10),Vector2(16,9)),tint)
		for j in range(3):
			draw_circle(p+Vector2(-5+j*5,5),1.5,tint)
