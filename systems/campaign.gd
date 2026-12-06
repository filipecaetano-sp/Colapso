extends RefCounted
# Campaign indices are global; each map has five local phases.
const PHASES_PER_MAP := 5
const MAPS = [
	{"name":"RESIDENCIAL","short":"RESIDENCIAL","region":"SUBÚRBIO","theme":"residential","seed":20261206},
	{"name":"PRAÇA ABANDONADA","short":"PRAÇA","region":"SUBÚRBIO","theme":"square","seed":20261306},
	{"name":"SUPERMERCADO","short":"MERCADO","region":"SUBÚRBIO","theme":"market","seed":20261406},
	{"name":"AVENIDA ABANDONADA","short":"AVENIDA","region":"SUBÚRBIO","theme":"avenue","seed":20261506},
	{"name":"ESTRADA INTERDITADA","short":"ESTRADA","region":"RODOVIA","theme":"highway","seed":20261606}
]
const MAX_STAGE := PHASES_PER_MAP*5

static func map_index(stage: int) -> int:
	return floori(float(clampi(stage,1,MAX_STAGE)-1)/PHASES_PER_MAP)+1

static func phase(stage: int) -> int:
	return (clampi(stage,1,MAX_STAGE)-1)%PHASES_PER_MAP+1

static func map_spec(stage: int) -> Dictionary:
	return MAPS[map_index(stage)-1].duplicate()

static func boss_stage(stage: int) -> bool:
	return phase(stage) == PHASES_PER_MAP

static func region_end(stage: int) -> bool:
	return stage > 0 and stage <= MAX_STAGE and stage%20 == 0

static func title(stage: int) -> String:
	return "%s / %02d" % [map_spec(stage)["name"],phase(stage)]

static func difficulty(stage: int) -> Dictionary:
	var n: int = clampi(stage,1,MAX_STAGE)-1
	var duration: float = 100.0+5.0*(n-20) if n >= 20 else 75.0+5.0*n
	return {"duration":duration,"enemy_health":minf(3.4,1.0+0.10*n),"spawn_scale":maxf(0.52,1.0-0.06*n),"fast_chance":minf(0.52,0.25+0.04*n)}
