extends RefCounted
var wave := 1
var completed := 0
var rest := 0.0
var pressure := 1.0
var start_health := 100.0
var started_at := 0.0
func quota() -> int:
	return mini(76,10+wave*4)
func interval() -> float:
	return clampf(0.9-float(wave-1)*0.035,0.32,0.9)/pressure
func is_boss_wave() -> bool:
	return wave>=5 and wave%5==0
func boss_reward() -> int:
	return floori(float(completed)/5.0)
func choose(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	if wave>=9 and roll<0.06:
		return "frostguard"
	if wave>=6 and roll<0.12:
		return "regenerator"
	if wave>=7 and roll<0.20:
		return "shielded"
	if wave>=4 and roll<0.25:
		return "bloater"
	if wave>=5 and roll<0.33:
		return "charger"
	if wave>=3 and roll<0.42:
		return "spitter"
	if wave>=2 and roll<0.52:
		return "brute"
	return "runner" if roll<0.57 else "walker"
func next_wave(health: float,elapsed: float) -> void:
	completed += 1
	var duration := maxf(1.0,elapsed-started_at)
	var damage := maxf(0.0,start_health-health)
	# Adapt spawn cadence, never lower the wave number or count.
	if damage>35.0 or health<30.0:
		pressure = maxf(0.78,pressure-0.09)
	elif duration<float(quota())*1.8 and damage<15.0:
		pressure = minf(1.30,pressure+0.07)
	wave += 1
	start_health = minf(100.0,health+12.0)
	started_at = elapsed
	rest = 4.0
func tokens() -> int:
	return floori(float(completed)/3.0)
