extends SceneTree
const Hud = preload("res://systems/runner/combat_hud.gd")
const Visual = preload("res://systems/runner/actor_visual.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var overlay = Hud.new()
	root.add_child(overlay)
	overlay.update_state(24.0,15.0,75.0,"SMG",0,25,0.8,1.6,7,2,1.2,false)
	if overlay.health_bar.value != 24.0 or overlay.timer_label.text != "01:00" or overlay.ammo_label.text != "RECARREGANDO" or not is_equal_approx(overlay.ammo_bar.value,50.0) or not overlay.dodge.disabled:
		fail("HUD reload or danger state")
		return
	overlay.update_state(100.0,75.0,75.0,"PISTOLA",6,12,0,1.4,8,3,0,false)
	if overlay.dodge.disabled or overlay.ammo_bar.value != 50.0 or overlay.progress_bar.value != 100.0 or overlay.timer_label.text != "00:00":
		fail("HUD ready or progress state")
		return
	overlay.update_state(0,75,75,"PISTOLA",0,12,0,1.4,8,3,0,true)
	if not overlay.dodge.disabled:
		fail("HUD ended state")
		return
	var actor := Node3D.new()
	root.add_child(actor)
	var rig: Dictionary = Visual.build(actor,false)
	Visual.animate(rig,0.15,false,5.6)
	if rig["knees"].size() != 2 or rig["elbows"].size() != 2 or absf(rig["knees"][0].rotation.x-rig["knees"][1].rotation.x) < 0.1:
		fail("articulated animation")
		return
	print("PASS HUD state transitions and articulated animation")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL presentation: "+message)
	quit(1)
