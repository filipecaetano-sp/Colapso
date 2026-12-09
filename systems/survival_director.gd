extends RefCounted
const Balance = preload("res://systems/balance.gd")
const Horde = preload("res://systems/horde.gd")
const Difficulty = preload("res://systems/difficulty.gd")
const Challenges = preload("res://systems/challenges.gd")
const Daily = preload("res://systems/daily_challenge.gd")
var daily_day := -1
var challenge_id := ""
var difficulty_id := "normal"
var damage_taken := 0.0
var wave := 1
var completed := 0
var rest := 0.0
var pressure := 1.0
var start_health := 100.0
var started_at := 0.0
func quota() -> int:
	var base_quota := ceili(float(22+wave*6)*float(Daily.value(daily_day,"quota",1.0)))
	return Difficulty.quota(difficulty_id,base_quota,Horde.MAX_WAVE)
func interval() -> float:
	return clampf(0.9-float(wave-1)*0.035,0.32,0.9)/pressure*spawn_interval_factor()
func is_boss_wave() -> bool:
	return wave>=5 and wave%5==0
func boss_reward() -> int:
	return floori(float(completed)/5.0)
func choose(rng: RandomNumberGenerator) -> String:
	return Balance.choose(Balance.composition(wave),rng.randf())
func track_damage(amount: float) -> void:
	damage_taken += maxf(0.0,amount)
func health_multiplier() -> float:
	return Balance.health_scale(wave)*Difficulty.scale(difficulty_id,"health")*Difficulty.modifier_scale(difficulty_id,wave,"health")*float(Daily.value(daily_day,"health",1.0))
func damage_multiplier() -> float:
	return Balance.damage_scale(wave)*Difficulty.scale(difficulty_id,"damage")*Difficulty.modifier_scale(difficulty_id,wave,"damage")*float(Daily.value(daily_day,"damage",1.0))
func modifier() -> String:
	return Difficulty.wave_modifier(difficulty_id,wave)
func spawn_interval_factor() -> float:
	return Difficulty.scale(difficulty_id,"interval")*Difficulty.modifier_scale(difficulty_id,wave,"interval")*float(Challenges.value(challenge_id,"interval",1.0))
func next_wave(health: float,elapsed: float) -> void:
	completed += 1
	var duration := maxf(1.0,elapsed-started_at)
	var damage := maxf(damage_taken,maxf(0.0,start_health-health))
	damage_taken = 0.0
	# Adapt spawn cadence, never lower the wave number or count.
	if damage>35.0 or health<30.0:
		pressure = maxf(Balance.MIN_PRESSURE,pressure-0.09)
	elif duration<float(quota())*1.8 and damage<15.0:
		pressure = minf(Balance.MAX_PRESSURE,pressure+0.07)
	wave += 1
	start_health = minf(100.0,health+float(Challenges.value(challenge_id,"heal",12.0)))
	started_at = elapsed
	rest = float(Daily.value(daily_day,"rest",4.0))
func tokens() -> int:
	return floori(float(completed)/3.0)
