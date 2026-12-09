extends RefCounted
# Independent gameplay roles, original approved visual families.
const LIVE := ["predator","brute","runner","spitter","charger","shielded","bloater","regenerator","frostguard"]
const SPECIALS := ["runner","spitter","charger","shielded","bloater","regenerator","frostguard"]
const DATA := {
	"predator":["Predador","Perseguidor móvel. Mantenha espaço para recarregar.",Color.WHITE,"predator"],
	"brute":["Primordial","Pesado de curto alcance. Evite golpes comprometidos.",Color.WHITE,"brute"],
	"runner":["Corredor","Mais rápido e frágil. Priorize antes de recarregar.",Color(1.0,0.83,0.69),"predator"],
	"spitter":["Corrosivo","Ataca à distância com projéteis. Use cobertura.",Color(0.68,1.0,0.62),"predator"],
	"charger":["Investidor","Prepara uma investida rápida. Desvie lateralmente.",Color(1.0,0.64,0.51),"brute"],
	"shielded":["Blindado","Reduz impactos frontais. Ataque pelos lados ou por trás.",Color(0.70,0.82,1.0),"brute"],
	"bloater":["Instável","Explode ao morrer. Elimine a uma distância segura.",Color(0.92,1.0,0.55),"brute"],
	"regenerator":["Regenerador","Recupera vida após ficar sem receber dano. Mantenha pressão.",Color(0.73,0.94,0.76),"predator"],
	"frostguard":["Crioprotegido","Resiste parcialmente à lentidão criogênica.",Color(0.61,0.86,1.0),"brute"]
}
static func resolve(requested: String) -> String:
	return requested if requested in LIVE or requested in ["warden","herald"] else "predator"

static func visual_family(role: String) -> String:
	return str(DATA.get(role,DATA["predator"])[3])

static func tint(role: String) -> Color:
	return DATA.get(role,DATA["predator"])[2]
