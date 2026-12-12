extends SceneTree
func _initialize() -> void:
	assert(LabTestPolicy.should_reset(true,false,"user://quarantine_checkpoint",true,true,false))
	assert(not LabTestPolicy.should_reset(true,false,"user://quarantine_checkpoint",true,true,true))
	assert(not LabTestPolicy.should_reset(true,false,"user://quarantine_checkpoint",false,true,false))
	assert(not LabTestPolicy.should_reset(true,true,"user://quarantine_checkpoint",true,true,false))
	assert(not LabTestPolicy.should_reset(true,false,"user://other",true,true,false))
	assert(not LabTestPolicy.automatic_ready(false,"idle",0.0,false))
	assert(LabTestPolicy.automatic_ready(false,"idle",0.0,true))
	assert(not LabTestPolicy.automatic_ready(false,"won",0.0,true))
	assert(not LabTestPolicy.automatic_ready(true,"idle",0.0,true))
	assert(LabTestPolicy.view_size(Vector2(1280,720),false).x>1900.0)
	assert(LabTestPolicy.camera_center(Vector2(20,20),Vector2(4800,3120),Vector2(2000,1100))==Vector2(1000,550))
	assert(LabTestPolicy.camera_center(Vector2(20,20),Vector2(1600,1040),Vector2(2000,1100))==Vector2(800,520))
	# Regression of the late 0.0.35 failure: round-trip actual Godot JSON numbers.
	var macro := {"size":[4800,3120],"chunks":[],"portals":[],"objects":[]}
	for y in range(4):
		for x in range(6):
			macro["chunks"].append({"path":"res://art/floor_%d_%d.png" % [x,y],"rect":[x*800,y*780,800,780]})
	for i in range(10):
		macro["portals"].append({"point":[200+i*400,500+i*80],"kind":"sewer" if i%2==0 else "duct"})
	for i in range(60):
		macro["objects"].append({"id":i})
	var decoded: Variant = JSON.parse_string(JSON.stringify(macro))
	assert(decoded is Dictionary)
	assert(decoded["size"][0] is float)
	assert(LabRoomCatalog.production_contract_error(decoded).is_empty())
	var invalid: Dictionary = decoded.duplicate(true)
	invalid["size"] = [4800.5,3120]
	assert(not LabRoomCatalog.production_contract_error(invalid).is_empty())
	invalid = decoded.duplicate(true)
	invalid["size"] = ["4800",3120]
	assert(not LabRoomCatalog.production_contract_error(invalid).is_empty())
	invalid = decoded.duplicate(true)
	invalid["chunks"][1]["rect"] = invalid["chunks"][0]["rect"].duplicate()
	assert(not LabRoomCatalog.production_contract_error(invalid).is_empty())
	invalid = decoded.duplicate(true)
	invalid["portals"][1]["point"] = invalid["portals"][0]["point"].duplicate()
	assert(not LabRoomCatalog.production_contract_error(invalid).is_empty())
	invalid = decoded.duplicate(true)
	invalid["objects"].resize(59)
	assert(not LabRoomCatalog.production_contract_error(invalid).is_empty())
	# Exercise the exact production skin policy without rendered assets.
	var actor_spec := {"visual_revision":LabOperator.PRODUCTION_VISUAL,"skin_revision":LabOperator.PRODUCTION_SKIN,"boot_profile":LabOperator.PRODUCTION_BOOT}
	assert(LabOperator.production_manifest_error(JSON.parse_string(JSON.stringify(actor_spec))).is_empty())
	var stale := actor_spec.duplicate()
	stale["skin_revision"] = "omega_assault_v4"
	assert(not LabOperator.production_manifest_error(stale).is_empty())
	stale = actor_spec.duplicate()
	stale.erase("boot_profile")
	assert(not LabOperator.production_manifest_error(stale).is_empty())
	assert(not LabOperator.production_manifest_error(null).is_empty())
	print("PASS production operator source revision and stale skin rejection")
	print("PASS production JSON numeric geometry and malformed sector rejection")
	print("PASS test reset scope, automatic encounter readiness and camera geometry")
	quit(0)
