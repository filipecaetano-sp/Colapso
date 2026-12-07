extends RefCounted
const NAMES := ["Baixo","Médio","Alto","Ultra"]
const SUFFIXES := ["_low","_medium","",""]
const SHADOW_BUDGET := [0,0,48,96]
const LIGHT_COUNT := [0,1,2,3]
const RAIN_COUNT := [24,42,64,84]
const DESCRIPTION := [
	"Texturas econômicas, iluminação simples e sem sombras dinâmicas.",
	"Texturas intermediárias e iluminação localizada, sem sombras dinâmicas.",
	"Texturas HD, duas luzes locais e sombras econômicas.",
	"Texturas HD completas, três luzes locais e sombras suaves."
]
static func valid(tier: int) -> int:
	return clampi(tier,0,3)
static func read(profile_path: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(profile_path+".graphics")!=OK:
		return 3
	return valid(int(cfg.get_value("video","quality",3)))
static func save(profile_path: String,tier: int) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("video","quality",valid(tier))
	return cfg.save(profile_path+".graphics")
static func asset_path(stem: String,tier: int) -> String:
	return "res://assets/art/generated/"+stem+str(SUFFIXES[valid(tier)])+".png"
