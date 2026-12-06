extends Node2D
const MAX_TRACES := 96
const MAX_STAINS := 180
var traces: Array[Dictionary] = []
var stains: Array[Dictionary] = []
var blasts: Array[Dictionary] = []
func trace(a: Vector2,b: Vector2) -> void:
	if traces.size()>=MAX_TRACES:
		traces.pop_front()
	traces.append({"a":a,"b":b,"time":0.075})
	queue_redraw()
func blood(at: Vector2,lethal: bool) -> void:
	for i in range(5 if lethal else 2):
		if stains.size()>=MAX_STAINS:
			stains.pop_front()
		stains.append({"at":at+Vector2.from_angle(randf()*TAU)*randf_range(3,22),"radius":randf_range(3,12 if lethal else 6)})
	queue_redraw()
func blast(at: Vector2) -> void:
	if blasts.size()>=12:
		blasts.pop_front()
	blasts.append({"at":at,"time":0.35})
	queue_redraw()
func advance(delta: float) -> void:
	for array in [traces,blasts]:
		for i in range(array.size()-1,-1,-1):
			array[i]["time"] -= delta
			if float(array[i]["time"])<=0:
				array.remove_at(i)
	queue_redraw()
func _draw() -> void:
	for s in stains:
		draw_circle(s["at"],s["radius"],Color(0.32,0.055,0.045,0.65))
	for t in traces:
		draw_line(t["a"],t["b"],Color(1,0.85,0.51,0.7),1.8,true)
	for b in blasts:
		var phase: float = 1.0-float(b["time"])/0.35
		draw_circle(b["at"],32+phase*120,Color(0.94,0.52,0.14,(1.0-phase)*0.27))
		draw_arc(b["at"],32+phase*120,0,TAU,48,Color(0.97,0.71,0.27,1.0-phase),3.0,true)
