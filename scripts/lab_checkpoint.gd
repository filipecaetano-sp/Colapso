extends RefCounted
class_name LabCheckpoint

# Two rotating slots. Never truncate the last verified slot. The temporary file
# is ignored at startup; the other committed slot remains available on failure.
const SCHEMA := 1
const MAX_BYTES := 32768
var directory: String
var generation := 0
var last_error := ""
var recovered := false
var had_files := false

func _init(path: String = "user://quarantine_checkpoint") -> void:
	directory = path

static func bounded_integer(value: Variant,minimum: int,maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	var number := float(value)
	return is_finite(number) and number==floor(number) and number>=minimum and number<=maximum

static func valid_supply(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if not value.get("weapon_id") is String or not LabArsenal.PROFILES.has(value["weapon_id"]):
		return false
	if not bounded_integer(value.get("grenades"),0,LabArsenal.GRENADE_COUNT):
		return false
	var slots: Variant = value.get("inventory")
	if not slots is Dictionary or slots.size()!=LabArsenal.ORDER.size():
		return false
	for id in LabArsenal.ORDER:
		var slot: Variant = slots.get(id)
		var spec := LabArsenal.profile(id)
		if not slot is Dictionary:
			return false
		if not bounded_integer(slot.get("ammo"),0,int(spec["capacity"])) or not bounded_integer(slot.get("reserve"),0,int(spec["reserve"])):
			return false
	return true

static func valid_payload(value: Variant) -> bool:
	if not value is Dictionary or value.get("chapter_id")!="quarantine":
		return false
	var status: Variant = value.get("status")
	if not status is String or not status in ["idle","won","lost"]:
		return false
	if not bounded_integer(value.get("health"),0,100) or not bounded_integer(value.get("armor",0),0,100):
		return false
	if (int(value["health"])==0)!=(status=="lost"):
		return false
	var route: Variant = value.get("visited")
	if not route is Array or route.is_empty() or route.size()>LabRoomCatalog.ROOMS.size() or route[0]!="reception":
		return false
	var seen := {}
	for i in range(route.size()):
		var id: Variant = route[i]
		if not id is String or seen.has(id) or not LabRoomCatalog.ROOMS.has(id):
			return false
		if i>0 and not LabRoomCatalog.next_rooms(str(route[i-1])).has(id):
			return false
		seen[id] = true
	if value.get("current_id")!=route.back():
		return false
	var claimed: Variant = value.get("claimed_rewards")
	if not claimed is Array or claimed.size()>route.size():
		return false
	var rewarded := {}
	for id in claimed:
		if not id is String or not seen.has(id) or rewarded.has(id):
			return false
		rewarded[id] = true
	# Cleared rooms cannot be restored with a second unclaimed reward.
	if status=="won" and not rewarded.has(route.back()):
		return false
	if status=="idle" and rewarded.has(route.back()):
		return false
	return valid_supply(value.get("arsenal"))

# Explicit, narrow reset of this campaign's two rotating slots and temp files.
func clear_campaign() -> bool:
	last_error = ""
	for index in range(2):
		for suffix in ["",".tmp"]:
			var path := _slot(index)+str(suffix)
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
				last_error = "Não foi possível limpar o checkpoint de teste"
				return false
	generation = 0
	had_files = false
	recovered = false
	return true

func _slot(index: int) -> String:
	return directory+"/slot_%d.json" % index

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES or file.get_length()<=0:
		return {}
	var envelope: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not envelope is Dictionary or not bounded_integer(envelope.get("schema"),SCHEMA,SCHEMA):
		return {}
	if not bounded_integer(envelope.get("generation"),1,2147483646):
		return {}
	var raw: Variant = envelope.get("payload")
	var digest: Variant = envelope.get("sha256")
	if not raw is String or not digest is String:
		return {}
	# Integrity includes generation so corrupt ordering cannot select an older slot.
	var signed_text := "%d:%d:" % [SCHEMA,int(envelope["generation"])] + str(raw)
	if signed_text.sha256_text()!=digest:
		return {}
	var payload: Variant = JSON.parse_string(str(raw))
	if not valid_payload(payload):
		return {}
	return {"generation":int(envelope["generation"]),"payload":payload}

func read_latest() -> Dictionary:
	last_error = ""
	recovered = false
	had_files = FileAccess.file_exists(_slot(0)) or FileAccess.file_exists(_slot(1))
	var a := _read(_slot(0))
	var b := _read(_slot(1))
	var best: Dictionary = a if int(a.get("generation",0))>=int(b.get("generation",0)) else b
	if best.is_empty():
		generation = 0
		if had_files:
			last_error = "Checkpoint inválido — nenhuma cópia íntegra"
		return {}
	generation = int(best["generation"])
	recovered = (FileAccess.file_exists(_slot(0)) and a.is_empty()) or (FileAccess.file_exists(_slot(1)) and b.is_empty())
	return best["payload"]

func write(payload: Dictionary) -> bool:
	last_error = ""
	if not valid_payload(payload):
		last_error = "Dados de checkpoint inválidos"
		return false
	var root := ProjectSettings.globalize_path(directory)
	if DirAccess.make_dir_recursive_absolute(root)!=OK and not DirAccess.dir_exists_absolute(root):
		last_error = "Não foi possível criar a pasta de salvamento"
		return false
	var next_generation := generation+1
	var index := posmod(next_generation,2)
	var final := _slot(index)
	var temporary := final+".tmp"
	var raw := JSON.stringify(payload)
	var signed_text := "%d:%d:" % [SCHEMA,next_generation]+raw
	var envelope := JSON.stringify({"schema":SCHEMA,"generation":next_generation,"payload":raw,"sha256":signed_text.sha256_text()})
	if envelope.to_utf8_buffer().size()>MAX_BYTES:
		last_error = "Checkpoint excede o limite"
		return false
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:
		last_error = "Não foi possível gravar o checkpoint"
		return false
	file.store_string(envelope)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error!=OK or _read(temporary).is_empty():
		last_error = "Falha na verificação do checkpoint"
		return false
	# The target is the older slot, never the latest verified slot.
	if FileAccess.file_exists(final) and DirAccess.remove_absolute(ProjectSettings.globalize_path(final))!=OK:
		last_error = "Não foi possível substituir o backup antigo"
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(final))!=OK:
		last_error = "Não foi possível confirmar o checkpoint"
		return false
	var verified := _read(final)
	if int(verified.get("generation",0))!=next_generation:
		last_error = "Falha ao reler o checkpoint"
		return false
	generation = next_generation
	return true
