extends Control
var available: Array[int] = []
var current := -1
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func sync(weapons: Array,chosen: int) -> void:
	var next: Array[int] = []
	for i in range(weapons.size()):
		if weapons[i]:
			next.append(i)
	if next==available and current==chosen:
		return
	available = next
	current = chosen
	queue_redraw()
func _draw() -> void:
	var spacing := 16.0
	for i in range(available.size()):
		var center := Vector2(size.x*0.5+(float(i)-float(available.size()-1)*0.5)*spacing,size.y*0.5)
		var active := available[i]==current
		draw_circle(center,5.5,Color("#2b191c"),true,-1,true)
		draw_arc(center,5.0,0,TAU,24,Color("#ff6868") if active else Color("#a89898"),1.2,true)
		if active:
			draw_circle(center,3.1,Color("#fff0e3"),true,-1,true)
