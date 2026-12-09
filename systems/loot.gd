extends RefCounted
const Weapons = preload("res://systems/weapons.gd")
const GRADES := ["Ferro","Aço","Cobalto","Titânio","Ósmio","Irídio","Platina","Obsidiana"]
const COLORS := [Color("#8c9296"),Color("#c1c9cf"),Color("#80b0ad"),Color("#79a5e6"),Color("#a292d5"),Color("#d390c1"),Color("#e5bc6f"),Color("#ef886d")]
const SLOTS := ["helmet","vest","boots","gloves","pants"]
const MAX_BANK := 99
const MAX_SESSION := 24
const MAX_DROPS := 12
static func count(data: Dictionary) -> int:
	var result := 0
	for i in range(GRADES.size()):
		result += clampi(int(data.get("box_grade_"+str(i),0)),0,MAX_BANK)
	return result
static func drop_grade(rng: RandomNumberGenerator,sector: int,level: int) -> int:
	var roll := rng.randf()
	var grade := 0
	for threshold in [0.48,0.72,0.86,0.93,0.97,0.99,0.997]:
		if roll>=threshold:
			grade += 1
	return mini(7,grade+clampi(sector,0,2)+clampi(floori(float(level)/15.0),0,1))
static func quality(grade: int,rng: RandomNumberGenerator) -> int:
	var minimum := 1+floori(float(clampi(grade,0,7))/2.0)
	return mini(4,minimum+int(rng.randf()<0.2))
static func roll(grade: int,rng: RandomNumberGenerator) -> Dictionary:
	var tier := quality(grade,rng)
	if rng.randf()<0.52:
		var highest := mini(Weapons.DATA.size()-1,7+clampi(grade,0,7)*2)
		var index := rng.randi_range(0,highest)
		return {"type":"weapon","index":index,"tier":tier,"name":Weapons.DATA[index]["name"]}
	return {"type":"armor","slot":SLOTS[rng.randi_range(0,SLOTS.size()-1)],"tier":tier}
