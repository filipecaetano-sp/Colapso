extends SceneTree

# Run on actual generated/imported resources BEFORE expensive integration and
# Android setup. This checks the exact runtime catalog, not only Python files.
func _initialize() -> void:
	for id in LabRoomCatalog.ROOMS:
		var data := LabRoomCatalog.read_manifest(str(id))
		assert(not data.is_empty(),"Missing production manifest: "+str(id))
		var problem := LabRoomCatalog.production_contract_error(data)
		assert(problem.is_empty(),str(id)+": "+problem)
		var checked := {}
		for entry in data["chunks"]+data["objects"]:
			var path := str(entry["path"])
			if not checked.has(path):
				assert(ResourceLoader.exists(path,"Texture2D"),str(id)+": missing imported texture "+path)
				checked[path] = true
		print("PASS imported production manifest ",id," ",checked.size()," unique textures")
	print("PASS actual production catalog, numeric dimensions, all chunks and texture references")
	quit(0)
