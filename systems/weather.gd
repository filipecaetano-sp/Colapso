extends Node2D
const COUNT := 84
var particle_limit := COUNT
var intensity := 0.0
var target_intensity := 0.0
var time := 0.0
var wind := 0.0
var gust_target := 0.0
var gust_left := 0.0
var wind_direction := Vector2.RIGHT
var wind_drift := Vector2.ZERO
var gust_rng := RandomNumberGenerator.new()
var wind_enabled := false
var wind_offsets: PackedVector2Array = []
var offsets: PackedVector2Array = []
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7407
	gust_rng.randomize()
	for i in range(20):
		wind_offsets.append(Vector2(rng.randf_range(-760,760),rng.randf_range(-470,470)))
	for i in range(COUNT):
		offsets.append(Vector2(rng.randf_range(-760,760),rng.randf_range(-470,470)))
func advance(delta: float,indoors: bool) -> void:
	var previous := intensity
	var previous_wind := wind
	intensity = move_toward(intensity,0.0 if indoors else target_intensity,delta*1.5)
	if wind_enabled:
		gust_left -= delta
		if gust_left<=0.0:
			gust_left = gust_rng.randf_range(3.5,9.0)
			gust_target = gust_rng.randf_range(0.15,0.9)
			wind_direction = Vector2.from_angle(gust_rng.randf_range(-0.50,0.50))
		wind = move_toward(wind,0.0 if indoors else gust_target,delta*0.35)
		wind_drift += wind_direction*delta*(35.0+wind*130.0)
	if intensity<=0.0 and previous<=0.0 and wind<=0.0 and previous_wind<=0.0:
		return
	time = fposmod(time+delta,1000.0)
	queue_redraw()
func _draw() -> void:
	if wind_enabled and wind>0.02:
		for j in range(mini(wind_offsets.size(),maxi(4,floori(float(particle_limit)/4.0)))):
			var offset := wind_offsets[j]
			var drift := wind_drift
			var point := Vector2(fposmod(offset.x+drift.x+760.0,1520.0)-760.0,fposmod(offset.y+drift.y+470.0,940.0)-470.0)
			point.y += sin(time*1.8+j)*9.0
			var tint := Color(0.65,0.61,0.45,wind*0.42)
			draw_line(point,point+wind_direction*(3.0+float(j%4)),tint,1.5,true)
	if intensity<0.01:
		return
	for i in range(mini(particle_limit,offsets.size())):
		var at := offsets[i]
		var p := Vector2(fposmod(at.x+760.0+time*90.0,1520.0)-760.0,fposmod(at.y+470.0+time*570.0,940.0)-470.0)
		draw_line(p,p+Vector2(-4,-19),Color(0.69,0.79,0.80,0.22*intensity),1.1,true)
