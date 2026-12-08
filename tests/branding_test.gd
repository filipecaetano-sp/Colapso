extends SceneTree
const Branding = preload("res://systems/branding.gd")
const Loader = preload("res://systems/scene_loader.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for path in [Branding.WALLPAPER,Branding.LOADING,Branding.ICON,Branding.LOGO]:
		var tex := Branding.texture(path)
		if tex==null or tex.get_width()<1000:
			push_error("FAIL original brand texture "+path)
			quit(1)
			return
	if change_scene_to_file("res://scenes/menu.tscn")!=OK:
		push_error("FAIL menu scene")
		quit(1)
		return
	await scene_changed
	await process_frame
	var previous := current_scene
	if Loader.go(self,"res://scenes/nonexistent.tscn"):
		push_error("FAIL invalid route accepted")
		quit(1)
		return
	if not Loader.go(self,"res://scenes/campaign.tscn") or Loader.go(self,"res://scenes/campaign.tscn"):
		push_error("FAIL duplicate transition guard")
		quit(1)
		return
	if previous.process_mode!=Node.PROCESS_MODE_DISABLED:
		push_error("FAIL outgoing screen not paused")
		quit(1)
		return
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<30000:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path=="res://scenes/campaign.tscn" and not root.has_node(Loader.NODE_NAME):
			print("PASS 0.89.1 original artwork and actual threaded scene transition")
			quit(0)
			return
	push_error("FAIL scene transition timeout")
	quit(1)
