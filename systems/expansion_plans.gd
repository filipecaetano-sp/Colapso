extends RefCounted
# Original authored ports and rail yards. Existing campaign indices remain fixed.
const PLANS := [
{"name":"TERMINAL PORTUÁRIO","floor":"industrial","start":Vector2(180,1300),"exit":Vector2(3320,2320),"sites":[1,5,9],"rooms":[
	{"name":"Administração do cais","rect":Rect2(200,160,580,360),"floor":"clinical","doors":{"N":490,"S":490,"W":340,"E":340},"props":[[Rect2(248,208,96,52),"desk"],[Rect2(636,420,96,52),"sofa"] ]},
	{"name":"Controle de carga","rect":Rect2(900,180,660,420),"floor":"industrial","doors":{"N":1230,"S":1230,"W":390,"E":390},"props":[[Rect2(948,228,96,52),"server"],[Rect2(1416,500,96,52),"rack"] ]},
	{"name":"Armazém marítimo","rect":Rect2(1790,140,740,500),"floor":"industrial","doors":{"N":2160,"S":2160,"W":390,"E":390},"props":[[Rect2(1838,188,96,52),"cargo"],[Rect2(2386,540,96,52),"pallet"] ]},
	{"name":"Oficina naval","rect":Rect2(2740,160,620,420),"floor":"industrial","doors":{"N":3050,"S":3050,"W":370,"E":370},"props":[[Rect2(2788,208,96,52),"bench"],[Rect2(3216,480,96,52),"machine"] ]},
	{"name":"Despacho de contêineres","rect":Rect2(250,840,600,350),"floor":"industrial","doors":{"N":550,"S":550,"W":1015,"E":1015},"props":[[Rect2(298,888,96,52),"rack"],[Rect2(706,1090,96,52),"cargo"] ]},
	{"name":"Central de guindastes","rect":Rect2(1130,870,660,430),"floor":"industrial","doors":{"N":1460,"S":1460,"W":1085,"E":1085},"props":[[Rect2(1178,918,96,52),"machine"],[Rect2(1646,1200,96,52),"transformer"] ]},
	{"name":"Fiscalização","rect":Rect2(2380,840,740,420),"floor":"clinical","doors":{"N":2750,"S":2750,"W":1050,"E":1050},"props":[[Rect2(2428,888,96,52),"desk"],[Rect2(2976,1160,96,52),"server"] ]},
	{"name":"Depósito de emergência","rect":Rect2(200,1800,690,520),"floor":"industrial","doors":{"N":545,"S":545,"W":2060,"E":2060},"props":[[Rect2(248,1848,96,52),"crate"],[Rect2(746,2220,96,52),"rack"] ]},
	{"name":"Pátio alfandegário","rect":Rect2(1210,1830,740,490),"floor":"industrial","doors":{"N":1580,"S":1580,"W":2075,"E":2075},"props":[[Rect2(1258,1878,96,52),"cargo"],[Rect2(1806,2220,96,52),"pallet"] ]},
	{"name":"Controle de saída","rect":Rect2(2370,1850,680,410),"floor":"clinical","doors":{"N":2710,"S":2710,"W":2055,"E":2055},"props":[[Rect2(2418,1898,96,52),"server"],[Rect2(2906,2160,96,52),"desk"] ]}
],"polygons":[Rect2(450,1420,400,250),Rect2(1990,840,310,300),Rect2(2060,1980,230,260)],"zones":[Rect2(940,680,220,150),Rect2(2780,660,220,150),Rect2(1710,1450,220,150),Rect2(930,2100,220,150),Rect2(2860,1450,220,150),Rect2(3100,1950,220,150)],"roads":[[Vector2(180,1300),Vector2(960,1300),Vector2(960,1580),Vector2(2200,1580),Vector2(2200,2360),Vector2(3320,2320)],[Vector2(940,680),Vector2(940,750),Vector2(2260,750),Vector2(2260,1350),Vector2(3320,1350)]]},
{"name":"PÁTIO FERROVIÁRIO","floor":"road","start":Vector2(3320,280),"exit":Vector2(180,2340),"sites":[2,6,9],"rooms":[
	{"name":"Bilheteria desativada","rect":Rect2(200,180,550,410),"floor":"clinical","doors":{"N":475,"S":475,"W":385,"E":385},"props":[[Rect2(248,228,96,52),"desk"],[Rect2(606,490,96,52),"sofa"] ]},
	{"name":"Sala de despacho","rect":Rect2(920,180,660,410),"floor":"clinical","doors":{"N":1250,"S":1250,"W":385,"E":385},"props":[[Rect2(968,228,96,52),"server"],[Rect2(1436,490,96,52),"desk"] ]},
	{"name":"Central de sinalização","rect":Rect2(1860,180,660,410),"floor":"industrial","doors":{"N":2190,"S":2190,"W":385,"E":385},"props":[[Rect2(1908,228,96,52),"server"],[Rect2(2376,490,96,52),"transformer"] ]},
	{"name":"Oficina de locomotivas","rect":Rect2(2740,690,640,530),"floor":"industrial","doors":{"N":3060,"S":3060,"W":955,"E":955},"props":[[Rect2(2788,738,96,52),"machine"],[Rect2(3236,1120,96,52),"bench"] ]},
	{"name":"Depósito de trilhos","rect":Rect2(250,850,650,460),"floor":"industrial","doors":{"N":575,"S":575,"W":1080,"E":1080},"props":[[Rect2(298,898,96,52),"rack"],[Rect2(756,1210,96,52),"pallet"] ]},
	{"name":"Armazém de peças","rect":Rect2(1110,870,620,420),"floor":"industrial","doors":{"N":1420,"S":1420,"W":1080,"E":1080},"props":[[Rect2(1158,918,96,52),"rack"],[Rect2(1586,1190,96,52),"crate"] ]},
	{"name":"Sala de controle remoto","rect":Rect2(2060,860,510,420),"floor":"clinical","doors":{"N":2315,"S":2315,"W":1070,"E":1070},"props":[[Rect2(2108,908,96,52),"server"],[Rect2(2426,1180,96,52),"desk"] ]},
	{"name":"Guarita sul","rect":Rect2(240,1730,570,420),"floor":"clinical","doors":{"N":525,"S":525,"W":1940,"E":1940},"props":[[Rect2(288,1778,96,52),"desk"],[Rect2(666,2050,96,52),"rack"] ]},
	{"name":"Hangar de manutenção","rect":Rect2(1130,1840,850,500),"floor":"industrial","doors":{"N":1555,"S":1555,"W":2090,"E":2090},"props":[[Rect2(1178,1888,96,52),"machine"],[Rect2(1836,2240,96,52),"bench"] ]},
	{"name":"Posto de evacuação","rect":Rect2(2420,1820,730,460),"floor":"clinical","doors":{"N":2785,"S":2785,"W":2050,"E":2050},"props":[[Rect2(2468,1868,96,52),"desk"],[Rect2(3006,2180,96,52),"bed"] ]}
],"polygons":[Rect2(1670,210,150,260),Rect2(300,1430,410,210),Rect2(2830,1420,430,260)],"zones":[Rect2(800,690,180,130),Rect2(1780,710,200,130),Rect2(2730,420,200,150),Rect2(880,1570,200,150),Rect2(2000,1550,220,150),Rect2(2150,2200,200,150)],"roads":[[Vector2(3320,280),Vector2(2650,280),Vector2(2650,1430),Vector2(2150,1430),Vector2(2150,1700),Vector2(950,1700),Vector2(950,2320),Vector2(180,2340)],[Vector2(140,700),Vector2(1760,700),Vector2(1760,1390),Vector2(2600,1390)]]}
]
const LANDSCAPE := [
	[[Rect2(120,620,120,90),"rubble"],[Rect2(1850,1500,120,80),"rubble"],[Rect2(3200,1600,120,90),"grass"],[Rect2(620,2480,160,80),"rubble"]],
	[[Rect2(100,520,90,100),"grass"],[Rect2(1880,620,100,70),"rubble"],[Rect2(3200,2360,130,80),"rubble"],[Rect2(1500,1500,120,75),"grass"]]
]
static func plan(stage: int) -> Dictionary:
	return PLANS[clampi(stage-5,0,PLANS.size()-1)]
static func landscape(stage: int) -> Array:
	return LANDSCAPE[clampi(stage-5,0,LANDSCAPE.size()-1)]
