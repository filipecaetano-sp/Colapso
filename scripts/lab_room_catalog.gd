extends RefCounted
class_name LabRoomCatalog

# Only real implemented rooms are published to the runtime catalog.
const ROOMS := {
	"reception":{"chapter":"quarantine","title":"RECEPÇÃO","manifest":"res://art/generated/reception.json","backdrop":"res://art/generated/reception.png","schema":3,"next":["triage"],"waves":1},
	"triage":{"chapter":"quarantine","title":"TRIAGEM","manifest":"res://art/triage_generated/triage.json","backdrop":"res://art/triage_generated/triage.png","schema":1,"next":[],"waves":1}
}

static func definition(id: String) -> Dictionary:
	return ROOMS.get(id,{})

static func read_manifest(id: String) -> Dictionary:
	var spec := definition(id)
	if spec.is_empty():
		return {}
	var path := str(spec["manifest"])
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
	for obj in data["objects"]:
		if not obj is Dictionary:
			return {}
		for key in ["id","name","kind","path","polygon","anchor","crop_origin"]:
			if not obj.has(key):
				return {}
		if paths.has(str(obj["path"])):
			return {}
		paths[str(obj["path"])] = true
	return data

static func next_rooms(id: String) -> Array:
	return definition(id).get("next",[])
