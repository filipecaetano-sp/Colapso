extends SceneTree
const Preferences = preload("res://systems/preferences.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var old := Preferences.read()
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	if menu.settings.visible or menu.play_button.text != "JOGAR":
		push_error("FAIL menu startup")
		quit(1)
		return
	menu.options_button.pressed.emit()
	if not menu.settings.visible:
		push_error("FAIL settings visibility")
		quit(1)
		return
	menu.volume.value = 0.35
	menu.shadows.button_pressed = false
	menu._save()
	var saved := Preferences.read()
	if not is_equal_approx(float(saved["volume"]),0.35) or saved["shadows"]:
		push_error("FAIL settings persistence")
		quit(1)
		return
	menu.play_button.pressed.emit()
	await scene_changed
	if current_scene.scene_file_path != "res://scenes/runner.tscn":
		push_error("FAIL play navigation")
		quit(1)
		return
	Preferences.save(float(old["volume"]),bool(old["shadows"]))
	print("PASS menu navigation and offline preferences")
	quit(0)
