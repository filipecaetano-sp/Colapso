extends Node2D
const POWER_POINTS := [Vector2(590,800),Vector2(1790,800),Vector2(2990,800)]
const VACCINE_POINT := Vector2(2990,800)
var mode := "extraction"
var power: Array[bool] = [false,false,false]
var sample_taken := false
var time_left := 90.0
var failed := false
func target(sector: int) -> Vector2:
	if mode=="power" and not power[clampi(sector,0,2)]:
		return POWER_POINTS[clampi(sector,0,2)]
	if mode=="vaccine" and sector==2 and not sample_taken:
		return VACCINE_POINT
	return Vector2.INF
func interact(at: Vector2,sector: int) -> bool:
	var point := target(sector)
	if not point.is_finite() or at.distance_to(point)>78.0:
		return false
	if mode=="power":
		power[sector] = true
	elif mode=="vaccine":
		sample_taken = true
	queue_redraw()
	return true
func can_clear(sector: int) -> bool:
	if mode=="power":
		return power[clampi(sector,0,2)]
	return true
func can_extract() -> bool:
	return (mode!="vaccine" or sample_taken) and not failed
func advance(delta: float) -> void:
	if mode=="vaccine" and sample_taken and not failed:
		time_left = maxf(0.0,time_left-delta)
		failed = time_left<=0.0
func instruction(sector: int,cleared: bool,kills: int,quota: int) -> String:
	if mode=="power" and not power[sector]:
		return "Ative o gerador · %d/%d infectados" % [kills,quota]
	if mode=="vaccine":
		if sample_taken:
			return "VACINA · EXTRAIA EM %ds" % ceili(time_left)
		if sector==2:
			return "Recupere a vacina · %d/%d infectados" % [kills,quota]
	return ""
func _draw() -> void:
	if mode=="power":
		for i in range(3):
			var p: Vector2 = POWER_POINTS[i]
			draw_rect(Rect2(p-Vector2(26,19),Vector2(52,38)),Color("#2b352d"))
			draw_rect(Rect2(p-Vector2(26,19),Vector2(52,38)),Color("#a6a080"),false,2)
			for j in range(5):
				draw_line(p+Vector2(-20+j*8,-11),p+Vector2(-20+j*8,8),Color("#737b66"),3)
			draw_circle(p+Vector2(17,-12),4,Color("#88d38a") if power[i] else Color("#dc9d55"))
			if not power[i]:
				draw_arc(p,34,0,TAU,40,Color("#d3b665"),2,true)
	elif mode=="vaccine" and not sample_taken:
		draw_rect(Rect2(VACCINE_POINT-Vector2(21,15),Vector2(42,30)),Color("#31454b"))
		draw_rect(Rect2(VACCINE_POINT-Vector2(21,15),Vector2(42,30)),Color("#9dbcc5"),false,2)
		draw_line(VACCINE_POINT-Vector2(8,0),VACCINE_POINT+Vector2(8,0),Color("#e1e6da"),3)
		draw_line(VACCINE_POINT-Vector2(0,8),VACCINE_POINT+Vector2(0,8),Color("#e1e6da"),3)
		draw_arc(VACCINE_POINT,32,0,TAU,40,Color("#9bc9d2"),2,true)
