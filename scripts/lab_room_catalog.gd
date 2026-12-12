extends RefCounted
class_name LabRoomCatalog

# Only real implemented rooms are published to the runtime catalog.
const ROOMS := {
	"reception":{"chapter":"quarantine","title":"RECEPÇÃO","manifest":"res://art/reception_large_generated/reception.json","backdrop":"res://art/generated/reception.png","schema":3,"next":["triage","pharmacy"],"waves":2,"health_reward":0,"description":"Combate e exploração","risk":"MODERADO"},
	"triage":{"chapter":"quarantine","title":"TRIAGEM","manifest":"res://art/triage_macro_generated/triage.json","backdrop":"res://art/triage_generated/triage.png","schema":1,"next":["pharmacy","security","generators"],"waves":1,"health_reward":0,"description":"Combate e exploração","risk":"MODERADO"},
	"pharmacy":{"chapter":"quarantine","title":"FARMÁCIA","manifest":"res://art/pharmacy_macro_generated/pharmacy.json","backdrop":"res://art/pharmacy_generated/pharmacy.png","schema":1,"next":["generators","ward"],"waves":1,"health_reward":25,"description":"Suprimentos médicos após limpar a área","risk":"MODERADO"},
	"security":{"chapter":"quarantine","title":"SEGURANÇA","manifest":"res://art/security_macro_generated/security.json","backdrop":"res://art/security_generated/security.png","schema":1,"next":["generators","laboratory"],"waves":2,"health_reward":0,"armor_reward":60,"description":"Duas ondas; colete e suprimentos","risk":"ALTO"},
	"generators":{"chapter":"quarantine","title":"GERADORES","manifest":"res://art/generators_macro_generated/generators.json","backdrop":"res://art/generators_generated/generators.png","schema":1,"next":["laboratory"],"waves":2,"health_reward":0,"description":"Ative o painel e defenda a energia","risk":"ALTO","console_required":true},
	"ward":{"chapter":"quarantine","title":"ENFERMARIA","manifest":"res://art/ward_large_generated/ward.json","backdrop":"res://art/ward_generated/ward.png","schema":1,"next":["laboratory"],"waves":1,"health_reward":15,"description":"Investigue os leitos e obtenha suprimentos","risk":"MODERADO"},
	"laboratory":{"chapter":"quarantine","title":"LABORATÓRIO","manifest":"res://art/laboratory_macro_generated/laboratory.json","backdrop":"res://art/laboratory_generated/laboratory.png","schema":1,"next":[],"waves":2,"health_reward":0,"description":"Recupere as evidências e sobreviva à defesa","risk":"ALTO","console_required":true}
}

static func definition(id: String) -> Dictionary:
	return ROOMS.get(id,{})

static func read_manifest(id: String,compact_fixture: bool = false) -> Dictionary:
	var spec := definition(id)
	if spec.is_empty():
		return {}
	var path := str(spec["manifest"])
	if compact_fixture:
		if id=="reception":
			path = "res://art/generated/reception.json"
		elif id!="ward":
			path = "res://art/"+id+"_generated/"+id+".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	if int(data.get("schema",0))!=int(spec["schema"]) or not data.has("size") or not data.has("spawn") or not data.has("objects"):
		return {}
	if id!="reception" and str(data.get("room_id",""))!=id:
		return {}
	if not data["size"] is Array or data["size"].size()!=2 or not data["spawn"] is Array or data["spawn"].size()!=2 or not data["objects"] is Array:
		return {}
	if float(data["size"][0])<=0.0 or float(data["size"][1])<=0.0:
		return {}
	var paths := {}
	var ids := {}
	var streamed := data.has("chunks")
	for obj in data["objects"]:
		if not obj is Dictionary:
			return {}
		for key in ["id","name","kind","path","polygon","anchor","crop_origin"]:
			if not obj.has(key):
				return {}
		if ids.has(str(obj["id"])) or (not streamed and paths.has(str(obj["path"]))):
			return {}
		ids[str(obj["id"])] = true
		paths[str(obj["path"])] = true
	if streamed:
		if not data["chunks"] is Array or data["chunks"].is_empty() or not data.get("portals",[]) is Array:
			return {}
		for chunk in data["chunks"]:
			if not chunk is Dictionary or not chunk.has("path") or not chunk.get("rect",[]) is Array or chunk["rect"].size()!=4:
				return {}
	if not compact_fixture:
		var problem := production_contract_error(data)
		if not problem.is_empty():
			push_error("Invalid production sector %s: %s" % [id,problem])
			return {}
	return data

# JSON.parse_string represents JSON numbers as floats. Never compare an
# untyped JSON array against an integer array to validate numeric geometry.
static func numeric_equals(value: Variant,expected: int) -> bool:
	return (value is int or value is float) and float(value)==float(expected)

static func production_contract_error(data: Dictionary) -> String:
	var size: Variant = data.get("size",[])
	if not size is Array or size.size()!=2 or not numeric_equals(size[0],4800) or not numeric_equals(size[1],3120):
		return "expected numeric size 4800 x 3120, received "+str(size)
	var chunks: Variant = data.get("chunks",[])
	if not chunks is Array or chunks.size()!=24:
		return "expected exactly 24 native chunks"
	var positions := {}
	var paths := {}
	for entry in chunks:
		if not entry is Dictionary:
			return "invalid chunk"
		var rect: Variant = entry.get("rect",[])
		if not rect is Array or rect.size()!=4:
			return "invalid chunk rectangle"
		if not numeric_equals(rect[2],800) or not numeric_equals(rect[3],780):
			return "invalid chunk dimensions"
		if not (rect[0] is int or rect[0] is float) or not (rect[1] is int or rect[1] is float):
			return "non-numeric chunk coordinate"
		var x := float(rect[0])
		var y := float(rect[1])
		if not is_finite(x) or not is_finite(y) or x<0.0 or y<0.0 or x>=4800.0 or y>=3120.0 or fposmod(x,800.0)!=0.0 or fposmod(y,780.0)!=0.0:
			return "chunk outside native grid"
		var pos := Vector2i(int(x),int(y))
		var path := str(entry.get("path",""))
		if positions.has(pos) or paths.has(path) or not path.begins_with("res://art/"):
			return "duplicate chunk or invalid texture path"
		positions[pos] = true
		paths[path] = true
	var portals: Variant = data.get("portals",[])
	if not portals is Array or portals.size()!=10:
		return "expected ten entrances"
	var kinds := {}
	var points := {}
	for entry in portals:
		if not entry is Dictionary:
			return "invalid entrance"
		var point: Variant = entry.get("point",[])
		if not point is Array or point.size()!=2 or not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float):
			return "invalid entrance coordinate"
		var pos := Vector2(float(point[0]),float(point[1]))
		var kind := str(entry.get("kind",""))
		if not pos.is_finite() or not Rect2(0,0,4800,3120).has_point(pos) or points.has(pos) or not kind in ["sewer","duct"]:
			return "duplicate or invalid entrance"
		points[pos] = true
		kinds[kind] = true
	if kinds.size()!=2:
		return "both entrance types required"
	var objects: Variant = data.get("objects",[])
	if not objects is Array or objects.size()<60:
		return "expected at least 60 physical objects"
	return ""

static func next_rooms(id: String) -> Array:
	return definition(id).get("next",[])

# The current implemented subset is a DAG. Terminal rooms are explicit prototype endpoints.
static func validate_graph() -> bool:
	var discovered := {}
	var active := {}
	if not _visit("reception",discovered,active):
		return false
	return discovered.size()==ROOMS.size()

static func _visit(id: String,discovered: Dictionary,active: Dictionary) -> bool:
	if active.has(id) or not ROOMS.has(id):
		return false
	if discovered.has(id):
		return true
	active[id] = true
	var unique := {}
	for destination in next_rooms(id):
		if not destination is String or unique.has(destination) or not _visit(str(destination),discovered,active):
			return false
		unique[destination] = true
	active.erase(id)
	discovered[id] = true
	return true
