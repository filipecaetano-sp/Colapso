extends RefCounted
# Shared tuning functions; campaign remains authored and independent.
const HEALTH_CAP := 2.4
const DAMAGE_CAP := 1.65
const MIN_PRESSURE := 0.78
const MAX_PRESSURE := 1.30
static func health_scale(wave: int) -> float:
	return 1.0+(HEALTH_CAP-1.0)*(1.0-exp(-0.045*float(maxi(0,wave-1))))
static func damage_scale(wave: int) -> float:
	return 1.0+(DAMAGE_CAP-1.0)*(1.0-exp(-0.045*float(maxi(0,wave-1))))
static func wave_parts(completed: int) -> int:
	return maxi(0,floori(float(completed)/2.0))
static func composition(wave: int) -> Dictionary:
	var w := maxi(1,wave)
	return {
		"walker":maxf(28.0,65.0-2.0*(w-1)),
		"runner":maxf(15.0,27.0-0.5*(w-1)),
		"brute":minf(14.0,8.0+0.6*(w-2)) if w>=2 else 0.0,
		"spitter":minf(13.0,7.0+0.5*(w-3)) if w>=3 else 0.0,
		"bloater":minf(9.0,4.0+0.4*(w-4)) if w>=4 else 0.0,
		"charger":minf(12.0,6.0+0.45*(w-5)) if w>=5 else 0.0,
		"regenerator":minf(10.0,5.0+0.35*(w-6)) if w>=6 else 0.0,
		"shielded":minf(11.0,5.0+0.4*(w-7)) if w>=7 else 0.0,
		"frostguard":minf(9.0,4.0+0.35*(w-9)) if w>=9 else 0.0
	}
static func total_weight(weights: Dictionary) -> float:
	var total := 0.0
	for key in weights:
		total += float(weights[key])
	return total
static func choose(weights: Dictionary,roll: float) -> String:
	var remaining := clampf(roll,0.0,0.999999)*total_weight(weights)
	for key in weights:
		var weight := float(weights[key])
		if weight<=0.0:
			continue
		if remaining<weight:
			return str(key)
		remaining -= weight
	return "walker"
