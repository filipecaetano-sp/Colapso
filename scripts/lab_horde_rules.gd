extends RefCounted
class_name LabHordeRules

const TOTAL_WAVES := 5
const ACTIVE_CAP := 8
const STRESS_CAP := 24
const CORPSE_CAP := 8
const PATH_BUDGET := 2
const INTERMISSION := 6.0
const SPAWN_WARNING := 0.85
const MIN_DISTANCE := 175.0

static func wave_size(wave: int) -> int:
	return 3+2*(clampi(wave,1,TOTAL_WAVES)-1)

static func profile(wave: int,index: int) -> String:
	if wave>=3 and index%5==4:
		return "brute"
	if wave>=4 and index%5==2:
		return "crawler"
	if wave>=3 and index%5==3:
		return "dragger"
	if wave>=2 and index%5==0:
		return "limper"
	if wave>=2 and index%3==1:
		return "runner"
	return "common"

static func spawn_interval(health: int,wave: int) -> float:
	var base := maxf(0.65,1.30-0.12*float(wave-1))
	return base*1.65 if health<=30 else base

static func health_reward(health: int) -> int:
	return mini(100,health+15)

static func reserve_reward(reserve: int) -> int:
	return mini(90,reserve+30)
