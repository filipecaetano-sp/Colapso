extends RefCounted
# Independent gameplay roles, original approved visual families.
const LIVE := ["predator","brute","runner","spitter","charger","shielded","bloater","regenerator","frostguard"]
const BOSSES := ["warden","herald","sentinel"]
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
	return requested if requested in LIVE or requested in BOSSES else "predator"

static func visual_family(role: String) -> String:
	return str(DATA.get(role,DATA["predator"])[3])

static func tint(role: String) -> Color:
	return DATA.get(role,DATA["predator"])[2]

# Preserve quotas and boss budgets while introducing mixed formations.
static func ambient_kind(stage: int,slot: int) -> String:
	if stage<=0:
		return "runner" if posmod(slot,6)==4 else "predator"
	var roster := ["predator","runner","predator","spitter","predator","brute"] if stage==1 else ["predator","runner","shielded","spitter","predator","brute","charger","regenerator"]
	return roster[posmod(slot,roster.size())]

static func reinforcement_kind(boss: String,phase: int,pending: int) -> String:
	if phase==2:
		return "runner" if pending==2 else "predator"
	if pending==1:
		return "brute"
	if boss=="herald":
		return "spitter" if pending%2==0 else "runner"
	if boss=="sentinel":
		return "charger" if pending%2==0 else "shielded"
	return "shielded" if pending%2==0 else "predator"

# Warden remains the first authored operation boss; survival rotates
# distinct families after its initial Herald encounter.
static func campaign_boss(stage: int,role: String) -> String:
	if role!="final":
		return "warden"
	if stage==2:
		return "sentinel"
	return "herald" if stage%2==1 else "warden"

static func survival_boss(wave: int) -> String:
	return ["herald","sentinel","warden"][posmod(maxi(0,floori(float(wave)/5.0)-1),3)]
