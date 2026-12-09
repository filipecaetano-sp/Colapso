extends RefCounted
# These pockets were selected against the authored room, road and facility plans.
# Actual placement additionally validates the current navigation grid.
# Research anchors account for the 40-unit nav cells and 22-unit obstacle
# inflation; the old x=3340/1660 anchors sampled blocked room-edge cells.
const LIMIT := 2
const SIZE := Vector2(208,144)
const CANDIDATES := [
	[Vector2(2460,220),Vector2(2460,620),Vector2(220,860),Vector2(1740,860),Vector2(3340,1260),Vector2(1020,1420),Vector2(2380,1660),Vector2(2780,1660),Vector2(2140,1980),Vector2(1260,2060),Vector2(2060,2380)],
	[Vector2(1660,1340),Vector2(2940,1340),Vector2(860,1980)],
	[Vector2(540,1580),Vector2(1660,2380),Vector2(2300,2380)],
	[Vector2(3360,560),Vector2(1680,1890),Vector2(3360,580),Vector2(1680,1900)],
	[],
	[Vector2(1900,1500),Vector2(3200,950),Vector2(3200,1600),Vector2(1140,1500),Vector2(500,2460)],
	[Vector2(1250,1500),Vector2(3200,2350),Vector2(500,2450),Vector2(2330,1510),Vector2(1400,2480)]
]
const THEMES := [
	[{"name":"POSTO DE DISTRIBUIÇÃO","floor":"industrial","props":["cargo","crate"],"tint":Color("#c4b895")},{"name":"BLOQUEIO DE TRÂNSITO","floor":"road","props":["wreck","barricade"],"tint":Color("#c8a47b")},{"name":"PÁTIO DE MANUTENÇÃO","floor":"industrial","props":["bench","barrel"],"tint":Color("#a9bfb2")}],
	[{"name":"PÁTIO DE TRANSFORMADORES","floor":"industrial","props":["transformer","barrier"],"tint":Color("#d2bd84")},{"name":"OFICINA EXTERNA","floor":"industrial","props":["machine","crate"],"tint":Color("#b2c7bf")},{"name":"RESERVA DE EQUIPAMENTOS","floor":"industrial","props":["cargo","barrel"],"tint":Color("#c0ad91")}],
	[{"name":"TRIAGEM DE EMERGÊNCIA","floor":"clinical","props":["bed","crate"],"tint":Color("#a7d3c7")},{"name":"PONTO DE EVACUAÇÃO","floor":"road","props":["wreck","barrier"],"tint":Color("#c0bba2")},{"name":"SUPRIMENTOS MÉDICOS","floor":"clinical","props":["rack","crate"],"tint":Color("#b7cdd3")}],
	[{"name":"CONTROLE DE CONTAMINAÇÃO","floor":"clinical","props":["server","barrier"],"tint":Color("#90c3ca")},{"name":"DEPÓSITO DE AMOSTRAS","floor":"industrial","props":["cargo","crate"],"tint":Color("#c2b4a0")}],
	[],
	[{"name":"POSTO DE CARGA","floor":"industrial","props":["cargo","crate"],"tint":Color("#a8bac4")},{"name":"APOIO DO CAIS","floor":"industrial","props":["bench","barrel"],"tint":Color("#b2c7bf")}],
	[{"name":"POSTO DE MANUTENÇÃO","floor":"industrial","props":["machine","barrier"],"tint":Color("#c7b99b")},{"name":"DEPÓSITO DE SINALIZAÇÃO","floor":"industrial","props":["rack","crate"],"tint":Color("#b5c4ca")}]
]
static func ordered_candidates(stage: int,seed_value: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	result.assign(CANDIDATES[clampi(stage,0,CANDIDATES.size()-1)])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(result.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp := result[i]
		result[i] = result[j]
		result[j] = temp
	return result

static func theme(stage: int,index: int,seed_value: int) -> Dictionary:
	var choices: Array = THEMES[clampi(stage,0,CANDIDATES.size()-1)]
	return choices[posmod(seed_value+index,choices.size())]

static func prop_rects(bounds: Rect2) -> Array[Rect2]:
	# Keep a continuous open southern half and a central passage.
	var center := bounds.get_center()
	return [Rect2(center+Vector2(-86,-48),Vector2(72,38)),Rect2(center+Vector2(20,-48),Vector2(64,38))]
