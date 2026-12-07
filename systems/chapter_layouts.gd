extends RefCounted
const DATA := [
[
{"north":Rect2(145,75,425,340),"south":Rect2(670,960,455,320),"structures":[Rect2(740,70,345,265),Rect2(90,1010,360,280)],"props":[[Rect2(610,580,90,72),"car"],[Rect2(850,760,85,62),"crate"],[Rect2(340,830,120,26),"barricade"]]},
{"north":Rect2(75,90,410,365),"south":Rect2(635,955,470,310),"structures":[Rect2(680,85,405,260),Rect2(100,1035,350,245)],"props":[[Rect2(320,570,100,58),"car"],[Rect2(780,470,145,58),"wreck"],[Rect2(500,890,58,120),"barrier"]]},
{"north":Rect2(230,75,420,340),"south":Rect2(715,950,375,340),"structures":[Rect2(780,75,310,280),Rect2(90,975,390,260)],"props":[[Rect2(280,490,125,54),"wreck"],[Rect2(650,575,100,58),"car"],[Rect2(460,890,65,65),"crate"]]}
],
[
{"north":Rect2(70,90,470,330),"south":Rect2(685,970,435,340),"structures":[Rect2(675,90,430,230),Rect2(110,1010,310,270)],"props":[[Rect2(220,520,62,140),"transformer"],[Rect2(720,540,58,165),"cargo"],[Rect2(380,865,165,65),"transformer"]]},
{"north":Rect2(170,75,420,340),"south":Rect2(640,965,460,340),"structures":[Rect2(750,100,330,260),Rect2(80,1010,365,275)],"props":[[Rect2(265,540,70,178),"cargo"],[Rect2(770,570,180,56),"transformer"],[Rect2(350,880,68,130),"transformer"]]},
{"north":Rect2(85,80,485,330),"south":Rect2(700,960,400,340),"structures":[Rect2(720,90,400,250),Rect2(100,1030,390,245)],"props":[[Rect2(340,510,170,60),"transformer"],[Rect2(480,565,60,120),"cargo"],[Rect2(850,575,66,120),"transformer"]]}
],
[
{"north":Rect2(110,80,450,345),"south":Rect2(655,970,445,320),"structures":[Rect2(705,100,390,265),Rect2(110,1010,335,245)],"props":[[Rect2(290,525,138,56),"wreck"],[Rect2(560,565,62,130),"barrier"],[Rect2(345,860,126,24),"barricade"]]},
{"north":Rect2(85,85,485,365),"south":Rect2(690,975,420,335),"structures":[Rect2(735,100,380,230),Rect2(90,1035,355,260)],"props":[[Rect2(320,535,140,54),"wreck"],[Rect2(790,540,58,145),"barrier"],[Rect2(350,785,140,26),"barricade"]]},
{"north":Rect2(150,75,430,370),"south":Rect2(670,965,450,345),"structures":[Rect2(740,90,375,240),Rect2(85,1000,360,280)],"props":[[Rect2(335,585,58,110),"barrier"],[Rect2(740,470,150,58),"wreck"],[Rect2(400,880,120,54),"car"]]}
],
[
{"north":Rect2(75,85,485,360),"south":Rect2(655,970,455,330),"structures":[Rect2(720,90,385,245),Rect2(95,1000,350,280)],"props":[[Rect2(325,535,58,130),"barrier"],[Rect2(745,560,160,58),"cargo"],[Rect2(350,845,140,32),"barricade"]]},
{"north":Rect2(150,80,450,375),"south":Rect2(650,975,460,325),"structures":[Rect2(750,90,365,270),Rect2(90,1015,355,260)],"props":[[Rect2(365,555,125,50),"cargo"],[Rect2(850,495,58,145),"barrier"],[Rect2(335,880,125,28),"barricade"]]},
{"north":Rect2(80,75,500,365),"south":Rect2(700,970,420,340),"structures":[Rect2(735,80,380,255),Rect2(105,995,355,285)],"props":[[Rect2(300,530,140,55),"cargo"],[Rect2(730,570,62,138),"barrier"],[Rect2(360,850,120,56),"crate"]]}
]
]
static func sector(stage: int,index: int) -> Dictionary:
	return DATA[clampi(stage,0,3)][clampi(index,0,2)]
