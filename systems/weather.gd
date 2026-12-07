extends Node2D
const COUNT := 84
var particle_limit := COUNT
var intensity := 0.0
var target_intensity := 0.0
var time := 0.0
var offsets: PackedVector2Array = []
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7407
	for i in range(COUNT):
		offsets.append(Vector2(rng.randf_range(-760,760),rng.randf_range(-470,470)))
func advance(delta: float,indoors: bool) -> void:
	var previous := intensity
	intensity = move_toward(intensity,0.0 if indoors else target_intensity,delta*1.5)
	if intensity<=0.0 and previous<=0.0:
		return
	time = fposmod(time+delta,1000.0)
	queue_redraw()
func _draw() -> void:
	if intensity<0.01:
		return
	for i in range(mini(particle_limit,offsets.size())):
		var at := offsets[i]
		var p := Vector2(fposmod(at.x+760.0+time*90.0,1520.0)-760.0,fposmod(at.y+470.0+time*570.0,940.0)-470.0)
		draw_line(p,p+Vector2(-4,-19),Color(0.69,0.79,0.80,0.22*intensity),1.1,true)
