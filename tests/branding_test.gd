extends SceneTree
const Branding = preload("res://systems/branding.gd")
const Loader = preload("res://systems/scene_loader.gd")
const Tips = preload("res://systems/loading_tips.gd")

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
	await process_frame
	var last := ""
	for i in range(80):
		var hint := Tips.next_tip()
		if hint.is_empty() or hint==last or not Tips.TIPS.has(hint):
			push_error("FAIL loading tip pool")
			quit(1)
			return
		last = hint
	var menu = current_scene
	var button: Button = menu.primary_button
	if not button.has_meta("_colapso_motion_wired"):
		push_error("FAIL menu button motion hook")
		quit(1)
		return
	button.button_down.emit()
	if not button.has_meta("_colapso_motion_tween"):
		push_error("FAIL menu press feedback")
		quit(1)
		return
	await create_timer(0.14).timeout
	if button.scale.x >= 0.99:
		push_error("FAIL menu press animation did not reach target")
		quit(1)
		return
	button.button_up.emit()
	await create_timer(0.20).timeout
	if absf(button.scale.x - 1.0) > 0.01:
		push_error("FAIL menu button did not restore scale")
		quit(1)
		return
	print("PASS 0.96.5 menu animation hooks and non-repeating loading tips")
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
