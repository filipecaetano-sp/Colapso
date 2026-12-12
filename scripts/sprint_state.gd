extends RefCounted
class_name SprintState

const CAPACITY := 100.0
const DRAIN := 18.0
const RECOVERY := 15.0
const RESTART_MIN := 24.0
const RECOVERY_DELAY := 0.85
var value := CAPACITY
var exhausted := false
var active := false
var delay_left := 0.0

func advance(delta: float,requested: bool,eligible: bool) -> bool:
	var dt := maxf(delta,0.0)
	active = requested and eligible and not exhausted and value>0.0
	if active:
		value = maxf(0.0,value-DRAIN*dt)
		delay_left = RECOVERY_DELAY
		if value<=0.0:
			exhausted = true
			active = false
	else:
		var recovering := maxf(0.0,dt-delay_left)
		delay_left = maxf(0.0,delay_left-dt)
		value = minf(CAPACITY,value+RECOVERY*recovering)
		if exhausted and value>=RESTART_MIN and not requested:
			exhausted = false
	return active
