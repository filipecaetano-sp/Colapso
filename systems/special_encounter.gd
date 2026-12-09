extends Node2D
# A single local beacon; no new AI, lights, collisions or per-frame allocations.
const Challenges = preload("res://systems/challenges.gd")
const ART = preload("res://assets/art/objective_beacon.svg")
const RADIUS := 135.0
var hold_required := 0.0
var held := 0.0
var wave_limit := 0.0
var wave_left := 0.0
var display_step := -1
func configure(id: String,point: Vector2) -> void:
	position = point
	hold_required = float(Challenges.value(id,"hold",0.0))
	wave_limit = float(Challenges.value(id,"wave_seconds",0.0))
	reset_wave()
func reset_wave() -> void:
	held = 0.0
	wave_left = wave_limit
	display_step = -1
	queue_redraw()
func advance(delta: float,at: Vector2,clear: bool) -> void:
	var step := maxf(0.0,delta)
	if wave_limit>0.0:
		wave_left = maxf(0.0,wave_left-step)
	if hold_required>0.0 and held<hold_required and clear and position.distance_squared_to(at)<=RADIUS*RADIUS:
		held = minf(hold_required,held+step)
	var next := floori(held*4.0)
	if display_step!=next:
		display_step = next
		if hold_required>0.0:
			queue_redraw()
func needs_hold() -> bool:
	return hold_required>0.0 and held<hold_required
func expired() -> bool:
	return wave_limit>0.0 and wave_left<=0.0
func instruction() -> String:
	if hold_required>0.0:
		return "PERÍMETRO · %d/%ds" % [floori(held),ceili(hold_required)] if needs_hold() else "PERÍMETRO CONFIRMADO"
	if wave_limit>0.0:
		return "PRAZO DA ONDA · %ds" % ceili(wave_left)
	return ""
func _draw() -> void:
	if hold_required<=0.0:
		return
	var tint := Color("#e8b46e") if needs_hold() else Color("#91ca99")
	draw_circle(Vector2.ZERO,RADIUS,Color(tint,0.055))
	draw_arc(Vector2.ZERO,RADIUS,0.0,TAU,48,Color(tint,0.8),2.0,true)
	draw_texture_rect(ART,Rect2(Vector2(-28,-28),Vector2(56,56)),false)
	if held>0.0:
		draw_arc(Vector2.ZERO,RADIUS+5.0,-PI*0.5,-PI*0.5+TAU*held/hold_required,48,tint,4.0,true)
