extends RefCounted
const NAMES := ["Baixo","Médio","Alto","Ultra"]
const SUFFIXES := ["_low","_medium","",""]
const SHADOW_BUDGET := [0,0,48,96]
const LIGHT_COUNT := [2,3,5,8]
const RAIN_COUNT := [24,42,64,84]
const AMBIENT_FEATURES := ["Poças e neblina leves","Reflexos simulados e neblina moderada","Fumaça, reflexos e iluminação detalhada","Efeitos completos sem redução automática"]
const DESCRIPTION := [
	"Texturas econômicas, duas fontes locais e iluminação noturna sem sombras dinâmicas.",
	"Texturas intermediárias, três fontes locais e clima moderado.",
	"Texturas HD, cinco fontes locais e sombras econômicas.",
	"Texturas HD completas, oito fontes locais, clima detalhado e sombras suaves."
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

static func diagnostic_enabled(profile_path: String) -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(profile_path+".diagnostics")==OK and bool(cfg.get_value("performance","enabled",false))

static func save_diagnostic(profile_path: String,enabled: bool) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("performance","enabled",enabled)
	return cfg.save(profile_path+".diagnostics")
