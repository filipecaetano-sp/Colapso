extends RefCounted
static func summarize(samples: PackedFloat64Array) -> Dictionary:
	if samples.is_empty():
		return {"samples":0}
	var sorted := samples.duplicate()
	sorted.sort()
	var n := sorted.size()
	var total := 0.0
	var over_120 := 0
	var over_90 := 0
	var over_60 := 0
	var over_30 := 0
	for ms in sorted:
		total += ms
		if ms>1000.0/120.0:
			over_120 += 1
		if ms>1000.0/90.0:
			over_90 += 1
		if ms>1000.0/60.0:
			over_60 += 1
		if ms>1000.0/30.0:
			over_30 += 1
	var slow_one := maxi(1,ceili(float(n)*0.01))
	var slow_tenth := maxi(1,ceili(float(n)*0.001))
	var sum_one := 0.0
	var sum_tenth := 0.0
	for i in range(n-slow_one,n):
		sum_one += sorted[i]
	for i in range(n-slow_tenth,n):
		sum_tenth += sorted[i]
	return {"samples":n,"mean_ms":total/float(n),"p50_ms":sorted[ceili(n*0.50)-1],"p95_ms":sorted[ceili(n*0.95)-1],"p99_ms":sorted[ceili(n*0.99)-1],"max_ms":sorted[n-1],"fps_mean":1000.0/maxf(total/float(n),0.001),"fps_1pct_low":1000.0/maxf(sum_one/float(slow_one),0.001),"fps_0_1pct_low":1000.0/maxf(sum_tenth/float(slow_tenth),0.001),"over_8_33_ms":over_120,"over_11_11_ms":over_90,"over_16_67_ms":over_60,"over_33_33_ms":over_30}
